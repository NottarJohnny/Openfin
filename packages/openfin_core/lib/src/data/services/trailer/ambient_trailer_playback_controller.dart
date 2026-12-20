import 'dart:async';

import '../../../domain/models/player/player_engine_state.dart';
import '../../../domain/models/player/player_engine_status.dart';
import '../../../domain/models/player/player_video_fit_mode.dart';
import '../../../domain/models/trailer/ambient_trailer_playback_state.dart';
import '../../../domain/models/trailer/ambient_trailer_playback_status.dart';
import '../../../domain/models/trailer/media_trailer_source.dart';
import '../../../domain/models/trailer/resolved_trailer_stream.dart';
import '../../../domain/requests/player/open_player_media_request.dart';
import '../../../domain/requests/player/player_playback_command_request.dart';
import '../../../domain/requests/player/set_player_engine_volume_request.dart';
import '../../../domain/requests/trailer/resolve_trailer_stream_request.dart';
import '../../../domain/results/action_result.dart';
import '../../../domain/results/object_result.dart';
import '../../../domain/services/player/openfin_player_engine.dart';
import '../../../domain/services/player/openfin_player_engine_factory.dart';
import '../../../domain/services/trailer/trailer_stream_resolver_service.dart';
import 'ambient_trailer_focus_coordinator.dart';

/// Shared pure-Dart state machine coordinating ambient background trailer
/// playback across both Catalogue (Seerr) and Library (Jellyfin) detail views.
///
/// ### Architectural Invariants
/// - **Zero `JellyfinPlaybackService` dependency**: never reports playback
///   progress, start, or stop events to Jellyfin, structurally preserving
///   parent movie/series watched status and resume positions.
/// - **Generation-guarded async transitions**: rapid Master-Detail item
///   switches increment [_generation] so stale settle timers and in-flight
///   YouTube/Jellyfin resolutions are silently discarded.
/// - **Per-item mute reset**: unmuting applies strictly to the active item;
///   switching items or resuming from background/off-screen/fullscreen always
///   resets audio to muted (`0.0`).
final class AmbientTrailerPlaybackController {
  /// Creates an [AmbientTrailerPlaybackController].
  AmbientTrailerPlaybackController({
    required TrailerStreamResolverService streamResolverService,
    required OpenfinPlayerEngineFactory playerEngineFactory,
    AmbientTrailerFocusCoordinator? focusCoordinator,
    Duration settleDelay = defaultSettleDelay,
  }) : _streamResolverService = streamResolverService,
       _playerEngineFactory = playerEngineFactory,
       _settleDelay = settleDelay {
    if (focusCoordinator != null) {
      _focusLostSubscription = focusCoordinator.focusLostStream.listen(
        (_) => unawaited(pauseForExternalFocus()),
      );
    }
  }

  /// Default settle delay (`800 ms`, within the `800 ms – 1 s` spec window)
  /// preventing spurious network/decoder work during fast Master-Detail
  /// browsing.
  static const Duration defaultSettleDelay = Duration(milliseconds: 800);

  /// Target vertical resolution cap for ambient `16:9` detail headers.
  static const int ambientMaxVideoHeight = 720;

  /// Muted software gain sent to [OpenfinPlayerEngine].
  static const double mutedEngineVolume = 0.0;

  /// Unmuted software gain sent to [OpenfinPlayerEngine].
  static const double unmutedEngineVolume = 100.0;

  final TrailerStreamResolverService _streamResolverService;
  final OpenfinPlayerEngineFactory _playerEngineFactory;
  final Duration _settleDelay;

  final StreamController<AmbientTrailerPlaybackState> _stateController =
      StreamController<AmbientTrailerPlaybackState>.broadcast();

  StreamSubscription<void>? _focusLostSubscription;
  StreamSubscription<PlayerEngineState>? _engineStateSubscription;
  Timer? _settleTimer;

  OpenfinPlayerEngine? _activeEngine;
  AmbientTrailerPlaybackState _currentState =
      AmbientTrailerPlaybackState.initial;

  MediaTrailerSource? _currentTrailer;
  bool _isTrailersCapabilityEnabled = true;
  bool _isAutoplayEnabled = true;
  bool _isReducedMotionActive = false;
  bool _isHeaderVisible = true;
  bool _isAppResumed = true;
  bool _isExternallySuspended = false;
  bool _isDisposed = false;

  // WHY: Every item change, disable event, or teardown increments this
  // monotonic counter so in-flight async stream resolutions or openMedia calls
  // from a previous item can never mutate state or leak audio into the new
  // item.
  int _generation = 0;

  /// Broadcast stream emitting updated [AmbientTrailerPlaybackState] snapshots.
  Stream<AmbientTrailerPlaybackState> get stateStream =>
      _stateController.stream;

  /// Latest synchronous [AmbientTrailerPlaybackState] snapshot.
  AmbientTrailerPlaybackState get currentState => _currentState;

  /// Currently allocated [OpenfinPlayerEngine] instance backing the ambient
  /// video surface, or `null` when idle or disposed.
  OpenfinPlayerEngine? get activeEngine => _activeEngine;

  /// Synchronizes the controller with the latest detail item, feature flags,
  /// and OS Reduced Motion accessibility state.
  Future<void> configure({
    required MediaTrailerSource? trailer,
    required bool isTrailersCapabilityEnabled,
    required bool isAutoplayEnabled,
    required bool isReducedMotionActive,
  }) async {
    if (_isDisposed) {
      return;
    }

    final String? previousTrailerKey = _currentTrailer?.uniqueKey;
    final String? nextTrailerKey = trailer?.uniqueKey;
    final bool didTrailerChange = previousTrailerKey != nextTrailerKey;

    _currentTrailer = trailer;
    _isTrailersCapabilityEnabled = isTrailersCapabilityEnabled;
    _isAutoplayEnabled = isAutoplayEnabled;
    _isReducedMotionActive = isReducedMotionActive;

    // Step 1: If playback is not permitted (no trailer, flag disabled, or OS
    // Reduced Motion enabled), immediately cancel timers, dispose the engine,
    // and revert to idle static backdrop.
    if (!_canAutoplayCurrentTrailer) {
      await _teardownPlayback(
        nextStatus: AmbientTrailerPlaybackStatus.idle,
        clearTrailerKey: true,
      );
      return;
    }

    // Step 2: When switching to a different item, clear external suspension,
    // reset mute to true, dispose the previous stream, and restart the settle
    // timer so rapid browsing never leaks previous video or audio.
    if (didTrailerChange) {
      _isExternallySuspended = false;
      await _teardownPlayback(
        nextStatus: AmbientTrailerPlaybackStatus.idle,
        clearTrailerKey: false,
      );
      _scheduleSettleAndPlay();
      return;
    }

    // Step 3: Same trailer is still active (for example user toggled
    // `detail.feature.background_trailer_autoplay` OFF -> ON live). If idle,
    // begin the settle-and-play cycle.
    if (_currentState.status == AmbientTrailerPlaybackStatus.idle &&
        _isViewportAndLifecycleActive) {
      _scheduleSettleAndPlay();
    }
  }

  /// Toggles mute/unmute for the currently playing ambient trailer.
  Future<void> toggleMute() async {
    if (_isDisposed ||
        _activeEngine == null ||
        !_currentState.shouldShowMuteToggle) {
      return;
    }

    final bool nextMuted = !_currentState.isMuted;
    final double targetVolume = nextMuted
        ? mutedEngineVolume
        : unmutedEngineVolume;
    final ActionResult volumeResult = await _activeEngine!.setVolume(
      SetPlayerEngineVolumeRequest(volume: targetVolume),
    );
    if (_isDisposed || volumeResult.isFailure) {
      return;
    }

    _emitState(_currentState.copyWith(isMuted: nextMuted));
  }

  /// Updates whether the `16:9` ambient header is currently visible inside the
  /// scrollable detail viewport.
  Future<void> setHeaderVisible(bool isVisible) async {
    if (_isDisposed || _isHeaderVisible == isVisible) {
      return;
    }
    _isHeaderVisible = isVisible;

    if (!isVisible) {
      await _pauseActiveEngine();
      return;
    }

    await _resumeMutedIfEligible();
  }

  /// Updates whether the host application is currently in the foreground
  /// (`AppLifecycleState.resumed`).
  ///
  /// When backgrounded (`isResumed == false`), fully disposes the ambient
  /// player engine so backgrounded tabs release 100% of libmpv / WebView RAM.
  Future<void> setAppResumed(bool isResumed) async {
    if (_isDisposed || _isAppResumed == isResumed) {
      return;
    }
    _isAppResumed = isResumed;

    if (!isResumed) {
      await _suspendAndDisposeActiveEngine();
      return;
    }

    await _resumeMutedIfEligible();
  }

  /// Immediately suspends ambient playback and disposes the underlying player
  /// engine when another destination, fullscreen trailer player, or main video
  /// player claims foreground focus so zero decoder/WebView RAM is retained.
  Future<void> pauseForExternalFocus() async {
    if (_isDisposed) {
      return;
    }
    _isExternallySuspended = true;
    await _suspendAndDisposeActiveEngine();
  }

  /// Releases external focus suspension (for example after returning from
  /// fullscreen trailer playback) and resumes muted if still eligible.
  Future<void> resumeAfterExternalFocus() async {
    if (_isDisposed) {
      return;
    }
    _isExternallySuspended = false;
    await _resumeMutedIfEligible();
  }

  /// Releases all timers, stream subscriptions, and any allocated native
  /// [OpenfinPlayerEngine].
  Future<void> dispose() async {
    if (_isDisposed) {
      return;
    }
    _isDisposed = true;
    _generation += 1;
    _cancelSettleTimer();
    await _focusLostSubscription?.cancel();
    _focusLostSubscription = null;
    await _disposeActiveEngine();
    await _stateController.close();
  }

  bool get _canAutoplayCurrentTrailer =>
      _currentTrailer != null &&
      _isTrailersCapabilityEnabled &&
      _isAutoplayEnabled &&
      !_isReducedMotionActive;

  bool get _isViewportAndLifecycleActive =>
      _isHeaderVisible && _isAppResumed && !_isExternallySuspended;

  void _scheduleSettleAndPlay() {
    _cancelSettleTimer();
    final MediaTrailerSource? targetTrailer = _currentTrailer;
    if (_isDisposed ||
        targetTrailer == null ||
        !_canAutoplayCurrentTrailer ||
        !_isViewportAndLifecycleActive) {
      return;
    }

    final int scheduledGeneration = _generation;
    _emitState(
      AmbientTrailerPlaybackState(
        status: AmbientTrailerPlaybackStatus.settling,
        activeTrailerKey: targetTrailer.uniqueKey,
      ),
    );

    _settleTimer = Timer(_settleDelay, () {
      unawaited(
        _resolveAndStartPlayback(
          trailer: targetTrailer,
          expectedGeneration: scheduledGeneration,
        ),
      );
    });
  }

  Future<void> _resolveAndStartPlayback({
    required MediaTrailerSource trailer,
    required int expectedGeneration,
  }) async {
    if (_isStaleOrDisposed(expectedGeneration) ||
        !_canAutoplayCurrentTrailer ||
        !_isViewportAndLifecycleActive) {
      return;
    }

    // Step 1: Enter resolving state while keeping the static 16:9 backdrop
    // visible so there is zero blank flash during stream extraction.
    _emitState(
      AmbientTrailerPlaybackState(
        status: AmbientTrailerPlaybackStatus.resolving,
        activeTrailerKey: trailer.uniqueKey,
      ),
    );

    // Step 2: Resolve direct video (+ optional external audio) stream URLs.
    final ObjectResult<ResolvedTrailerStream> streamResult =
        await _streamResolverService.resolveTrailerStream(
          ResolveTrailerStreamRequest(
            trailer: trailer,
            maxVideoHeight: ambientMaxVideoHeight,
          ),
        );

    if (_isStaleOrDisposed(expectedGeneration) ||
        !_canAutoplayCurrentTrailer ||
        !_isViewportAndLifecycleActive) {
      return;
    }

    final ResolvedTrailerStream? resolvedStream = streamResult.data;
    if (streamResult.isFailure || resolvedStream == null) {
      // WHY: Ambient header failures must degrade silently to the static
      // backdrop without showing error banners, toasts, or layout shifts.
      await _teardownPlayback(
        nextStatus: AmbientTrailerPlaybackStatus.failed,
        clearTrailerKey: false,
      );
      return;
    }

    // Step 3: Lazily allocate a fresh engine instance and subscribe to its
    // state stream so we only crossfade once playback is actually running.
    await _disposeActiveEngine();
    if (_isStaleOrDisposed(expectedGeneration)) {
      return;
    }

    final OpenfinPlayerEngine engine = _playerEngineFactory.createEngine();
    _activeEngine = engine;
    _engineStateSubscription = engine.stateStream.listen(
      (PlayerEngineState engineState) => _handleEngineState(
        engineState: engineState,
        expectedGeneration: expectedGeneration,
      ),
    );
    // Notify host widgets immediately so the underlying video/WebView surface
    // mounts (hidden at opacity 0.0) before `openMedia` begins decoding.
    _emitState(_currentState.copyWith(hasActiveEngine: true));

    // Step 4: Open stream muted, looping seamlessly, and scaled with `cover`
    // to fill the 16:9 ambient header without letterboxing.
    final ActionResult openResult = await engine.openMedia(
      OpenPlayerMediaRequest(
        streamUrl: resolvedStream.videoStreamUrl,
        httpHeaders: resolvedStream.httpHeaders,
        initialVideoFit: PlayerVideoFitMode.cover,
        initialVolume: mutedEngineVolume,
        loop: true,
        externalAudioUrl: resolvedStream.audioStreamUrl,
      ),
    );

    if (_isStaleOrDisposed(expectedGeneration)) {
      // WHY: Only dispose `_activeEngine` if it is still this generation's
      // engine. If a concurrent suspend/switch already incremented
      // `_generation` and replaced or cleared `_activeEngine`, we must never
      // dispose the newer generation's engine; if this `engine` was detached
      // before `openMedia` returned, dispose it directly to avoid leaks.
      if (identical(_activeEngine, engine)) {
        await _disposeActiveEngine();
      }
      return;
    }

    if (openResult.isFailure) {
      await _teardownPlayback(
        nextStatus: AmbientTrailerPlaybackStatus.failed,
        clearTrailerKey: false,
      );
      return;
    }

    // Guard for synchronous fake engines that already reached playing state
    // before openMedia returned.
    if (engine.currentState.status == PlayerEngineStatus.playing) {
      _handleEngineState(
        engineState: engine.currentState,
        expectedGeneration: expectedGeneration,
      );
    }
  }

  void _handleEngineState({
    required PlayerEngineState engineState,
    required int expectedGeneration,
  }) {
    if (_isStaleOrDisposed(expectedGeneration)) {
      return;
    }

    if (engineState.status == PlayerEngineStatus.error) {
      unawaited(
        _teardownPlayback(
          nextStatus: AmbientTrailerPlaybackStatus.failed,
          clearTrailerKey: false,
        ),
      );
      return;
    }

    if (engineState.status == PlayerEngineStatus.playing &&
        _isViewportAndLifecycleActive &&
        _canAutoplayCurrentTrailer) {
      _emitState(
        _currentState.copyWith(
          status: AmbientTrailerPlaybackStatus.playing,
          isVideoReady: true,
        ),
      );
    }
  }

  /// Suspends ambient playback on external focus loss or app backgrounding by
  /// incrementing [_generation] before disposing [_activeEngine], releasing
  /// 100% of native libmpv/WebView memory and invalidating any in-flight
  /// `openMedia` or stream resolution call.
  Future<void> _suspendAndDisposeActiveEngine() async {
    _generation += 1;
    _cancelSettleTimer();
    final bool hadActivePlaybackOrPendingWork =
        _activeEngine != null ||
        _currentState.hasActiveEngine ||
        _currentState.status == AmbientTrailerPlaybackStatus.playing ||
        _currentState.status == AmbientTrailerPlaybackStatus.resolving ||
        _currentState.status == AmbientTrailerPlaybackStatus.settling;
    await _disposeActiveEngine();
    if (!_isDisposed && hadActivePlaybackOrPendingWork) {
      _emitState(
        _currentState.copyWith(
          status: AmbientTrailerPlaybackStatus.paused,
          isVideoReady: false,
          isMuted: true,
          hasActiveEngine: false,
        ),
      );
    }
  }

  Future<void> _pauseActiveEngine() async {
    _cancelSettleTimer();
    final OpenfinPlayerEngine? engine = _activeEngine;
    if (engine != null) {
      await engine.pause(const PlayerPlaybackCommandRequest());
      // Reset engine volume back to muted so any future resume starts silent.
      await engine.setVolume(
        const SetPlayerEngineVolumeRequest(volume: mutedEngineVolume),
      );
      if (!_isDisposed &&
          (_currentState.status == AmbientTrailerPlaybackStatus.playing ||
              _currentState.status == AmbientTrailerPlaybackStatus.resolving)) {
        _emitState(
          _currentState.copyWith(
            status: AmbientTrailerPlaybackStatus.paused,
            isVideoReady: false,
            isMuted: true,
          ),
        );
      }
      return;
    }

    if (!_isDisposed &&
        (_currentState.status == AmbientTrailerPlaybackStatus.settling ||
            _currentState.status == AmbientTrailerPlaybackStatus.resolving)) {
      // Increment generation to discard any in-flight resolution started
      // before the pause event.
      _generation += 1;
      _emitState(
        _currentState.copyWith(
          status: AmbientTrailerPlaybackStatus.paused,
          isVideoReady: false,
          isMuted: true,
        ),
      );
    }
  }

  Future<void> _resumeMutedIfEligible() async {
    if (_isDisposed ||
        !_canAutoplayCurrentTrailer ||
        !_isViewportAndLifecycleActive) {
      return;
    }

    final OpenfinPlayerEngine? engine = _activeEngine;
    if (engine != null &&
        _currentState.status == AmbientTrailerPlaybackStatus.paused) {
      await engine.setVolume(
        const SetPlayerEngineVolumeRequest(volume: mutedEngineVolume),
      );
      final ActionResult playResult = await engine.play(
        const PlayerPlaybackCommandRequest(),
      );
      if (_isDisposed || !_isViewportAndLifecycleActive) {
        return;
      }
      if (playResult.isFailure) {
        await _teardownPlayback(
          nextStatus: AmbientTrailerPlaybackStatus.failed,
          clearTrailerKey: false,
        );
        return;
      }
      _emitState(
        _currentState.copyWith(
          status: AmbientTrailerPlaybackStatus.playing,
          isVideoReady: true,
          isMuted: true,
        ),
      );
      return;
    }

    if (_currentState.status == AmbientTrailerPlaybackStatus.idle ||
        _currentState.status == AmbientTrailerPlaybackStatus.paused) {
      _scheduleSettleAndPlay();
    }
  }

  Future<void> _teardownPlayback({
    required AmbientTrailerPlaybackStatus nextStatus,
    required bool clearTrailerKey,
  }) async {
    _generation += 1;
    _cancelSettleTimer();
    await _disposeActiveEngine();
    if (_isDisposed) {
      return;
    }
    _emitState(
      AmbientTrailerPlaybackState(
        status: nextStatus,
        activeTrailerKey: clearTrailerKey ? null : _currentTrailer?.uniqueKey,
      ),
    );
  }

  Future<void> _disposeActiveEngine() async {
    await _engineStateSubscription?.cancel();
    _engineStateSubscription = null;
    final OpenfinPlayerEngine? engine = _activeEngine;
    _activeEngine = null;
    if (engine != null) {
      // WHY: `disposeEngine()` already stops native media_kit/libmpv and
      // clears WebView playback cleanly; calling `stop()` immediately before
      // `disposeEngine()` adds a redundant native IPC roundtrip on teardown.
      await engine.disposeEngine(const PlayerPlaybackCommandRequest());
    }
  }

  void _cancelSettleTimer() {
    _settleTimer?.cancel();
    _settleTimer = null;
  }

  bool _isStaleOrDisposed(int expectedGeneration) =>
      _isDisposed || expectedGeneration != _generation;

  void _emitState(AmbientTrailerPlaybackState nextState) {
    if (_isDisposed || nextState == _currentState) {
      return;
    }
    _currentState = nextState;
    if (!_stateController.isClosed) {
      _stateController.add(nextState);
    }
  }
}

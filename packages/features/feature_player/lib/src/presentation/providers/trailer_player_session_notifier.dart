import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../domain/trailer_player_error_kind.dart';
import '../../l10n/player_time_formatter.dart';
import '../state/trailer_player_view_state.dart';
import 'external_url_launcher_service_provider.dart';
import 'player_device_control_service_provider.dart';
import 'trailer_player_engine_factory_provider.dart';
import 'trailer_stream_resolver_service_provider.dart';

/// Auto-disposed family provider managing a single fullscreen **Watch Trailer**
/// playback session keyed by [TrailerPlaybackIntent].
final trailerPlayerSessionProvider = NotifierProvider.autoDispose
    .family<
      TrailerPlayerSessionNotifier,
      TrailerPlayerViewState,
      TrailerPlaybackIntent
    >(TrailerPlayerSessionNotifier.new);

/// Orchestrates fullscreen trailer stream resolution, audio-enabled playback,
/// minimal Liquid Glass HUD auto-hide, screen wakelock, app lifecycle pause,
/// retry, and external YouTube URL fallback.
///
/// ### Architectural Invariant — Jellyfin Watch-Status Immunity
/// This notifier intentionally does **not** inject, import, or invoke
/// `JellyfinPlaybackService`. Consequently, `Sessions/Playing`,
/// `Sessions/Playing/Progress`, and `Sessions/Playing/Stopped` can never be
/// called when playing a Jellyfin Local Trailer.
final class TrailerPlayerSessionNotifier
    extends Notifier<TrailerPlayerViewState> {
  /// Creates a [TrailerPlayerSessionNotifier] bound to [intent].
  TrailerPlayerSessionNotifier(this.intent);

  /// Inactivity timeout after which the fullscreen HUD auto-hides (`5 s`).
  static const Duration hudAutoHideDelay = Duration(seconds: 5);

  /// Relative seek step in seconds for `-10s` / `+10s` controls.
  static const int seekStepSeconds = 10;

  /// Maximum vertical video resolution requested for fullscreen trailers.
  static const int fullscreenMaxVideoHeight = 1080;

  /// Full engine gain used when fullscreen trailer audio is unmuted.
  static const double unmutedEngineVolume = 100.0;

  /// Muted engine gain used when fullscreen trailer audio is muted.
  static const double mutedEngineVolume = 0.0;

  /// Throttle cadence (`300 ms`) for decoupled scrubber updates while the HUD
  /// is visible.
  static const Duration timelineProgressUpdateInterval = Duration(
    milliseconds: 300,
  );

  /// Immutable trailer intent passed to this family provider instance.
  final TrailerPlaybackIntent intent;

  final ValueNotifier<PlayerTimelineProgressData> _timelineProgressNotifier =
      ValueNotifier<PlayerTimelineProgressData>(
        PlayerTimelineProgressData.zero,
      );

  OpenfinPlayerEngine? _engine;
  PlayerDeviceControlService? _deviceControlService;
  StreamSubscription<PlayerEngineState>? _engineStateSubscription;
  Timer? _hudHideTimer;
  Duration _livePosition = Duration.zero;
  Duration _liveBufferedPosition = Duration.zero;
  DateTime? _lastTimelineProgressEmitAt;
  bool? _lastWakelockEnabled;
  bool _isClosed = false;
  bool _isNotifierDisposed = false;
  int _loadGeneration = 0;

  /// Active [OpenfinPlayerEngine] instance rendered by `TrailerPlayerPage`.
  OpenfinPlayerEngine get engine => _engine!;

  /// Decoupled timeline scrubber progress stream updated strictly while the
  /// trailer HUD is visible, avoiding full-page Riverpod rebuilds during
  /// steady playback.
  ValueListenable<PlayerTimelineProgressData> get timelineProgressListenable =>
      _timelineProgressNotifier;

  @override
  TrailerPlayerViewState build() {
    _engine = ref.read(trailerPlayerEngineFactoryProvider).createEngine();
    // Capture device control service synchronously so `_cleanupResources` can
    // still release wakelock after `ref.onDispose` without calling `ref.read`
    // on a disposed Ref.
    _deviceControlService = ref.read(playerDeviceControlServiceProvider);
    _engineStateSubscription = _engine!.stateStream.listen(_handleEngineState);

    ref.onDispose(() {
      _isNotifierDisposed = true;
      _timelineProgressNotifier.dispose();
      unawaited(_cleanupResources());
    });

    // Kick off stream resolution immediately on the next microtask so Frame 1
    // paints cleanly with the loading/backdrop state before async resolution.
    unawaited(Future<void>.microtask(_resolveAndOpenTrailer));

    return TrailerPlayerViewState(
      intent: intent,
      engineState: _engine!.currentState,
    );
  }

  /// Toggles visibility of the minimal Liquid Glass HUD when the user taps the
  /// video surface.
  void toggleHudVisibility() {
    if (_isClosed) {
      return;
    }
    final bool nextVisible = !state.isHudVisible;
    state = state.copyWith(isHudVisible: nextVisible);
    if (nextVisible) {
      _syncTimelineProgress(force: true);
      _restartHudAutoHideTimer();
    } else {
      _cancelHudAutoHideTimer();
    }
  }

  /// Toggles between playing and paused states.
  Future<void> togglePlayPause() async {
    if (_isClosed || _engine == null) {
      return;
    }
    _restartHudAutoHideTimer();
    if (state.engineState.isPlaying) {
      await _engine!.pause(const PlayerPlaybackCommandRequest());
    } else {
      await _engine!.play(const PlayerPlaybackCommandRequest());
    }
  }

  /// Seeks relative to the current playback timestamp by [deltaSeconds].
  Future<void> seekRelativeSeconds(int deltaSeconds) async {
    if (_isClosed || _engine == null) {
      return;
    }
    _restartHudAutoHideTimer();
    final Duration duration = state.engineState.duration;
    final Duration currentPosition = state.isScrubbing
        ? state.scrubPosition
        : _livePosition;
    final Duration rawTarget =
        currentPosition + Duration(seconds: deltaSeconds);
    Duration clampedTarget = rawTarget.isNegative ? Duration.zero : rawTarget;
    if (duration > Duration.zero && clampedTarget > duration) {
      clampedTarget = duration;
    }
    _livePosition = clampedTarget;
    _syncTimelineProgress(force: true);
    await _engine!.seek(SeekPlayerRequest(targetPosition: clampedTarget));
  }

  /// Begins interactive timeline scrubbing and keeps the HUD visible.
  void beginScrub() {
    if (_isClosed) {
      return;
    }
    _cancelHudAutoHideTimer();
    state = state.copyWith(isScrubbing: true, scrubPosition: _livePosition);
    _syncTimelineProgress(force: true);
  }

  /// Updates the live scrub preview position from normalized [fraction].
  void updateScrubFraction(double fraction) {
    if (_isClosed) {
      return;
    }
    final int totalMs = state.engineState.duration.inMilliseconds;
    final int targetMs = (totalMs * fraction.clamp(0.0, 1.0)).round();
    state = state.copyWith(
      isScrubbing: true,
      scrubPosition: Duration(milliseconds: targetMs),
    );
    _syncTimelineProgress(force: true);
  }

  /// Commits the final timeline scrub position and restarts HUD auto-hide.
  Future<void> endScrubFraction(double fraction) async {
    if (_isClosed || _engine == null) {
      return;
    }
    final int totalMs = state.engineState.duration.inMilliseconds;
    final Duration targetPosition = Duration(
      milliseconds: (totalMs * fraction.clamp(0.0, 1.0)).round(),
    );
    _livePosition = targetPosition;
    state = state.copyWith(isScrubbing: false, scrubPosition: targetPosition);
    _syncTimelineProgress(force: true);
    await _engine!.seek(SeekPlayerRequest(targetPosition: targetPosition));
    _restartHudAutoHideTimer();
  }

  /// Toggles fullscreen trailer audio mute without altering device volume.
  Future<void> toggleMute() async {
    if (_isClosed || _engine == null) {
      return;
    }
    _restartHudAutoHideTimer();
    final bool nextMuted = !state.isMuted;
    final ActionResult volumeResult = await _engine!.setVolume(
      SetPlayerEngineVolumeRequest(
        volume: nextMuted ? mutedEngineVolume : unmutedEngineVolume,
      ),
    );
    if (_isClosed || !ref.mounted || volumeResult.isFailure) {
      return;
    }
    state = state.copyWith(isMuted: nextMuted);
  }

  /// Re-attempts native stream resolution and playback after an error.
  Future<void> retry() async {
    if (_isClosed) {
      return;
    }
    await _resolveAndOpenTrailer();
  }

  /// Launches the trailer's external HTTPS watch URL in an external app or
  /// browser when native YouTube playback fails.
  Future<void> openExternally() async {
    if (_isClosed) {
      return;
    }
    final String? launchUrl = intent.trailer.externalLaunchUrl?.trim();
    if (launchUrl == null || launchUrl.isEmpty) {
      state = state.copyWith(externalLaunchFailed: true);
      return;
    }

    final ExternalUrlLauncherService launcherService = ref.read(
      externalUrlLauncherServiceProvider,
    );
    final ActionResult launchResult = await launcherService.launchExternalUrl(
      LaunchExternalUrlRequest(url: launchUrl),
    );
    if (_isClosed || !ref.mounted) {
      return;
    }
    state = state.copyWith(externalLaunchFailed: launchResult.isFailure);
  }

  /// Pauses fullscreen trailer playback and releases wakelock when the app
  /// moves to the background.
  Future<void> handleAppLifecycleChanged(
    AppLifecycleState lifecycleState,
  ) async {
    if (_isClosed || _engine == null) {
      return;
    }
    if (lifecycleState == AppLifecycleState.paused ||
        lifecycleState == AppLifecycleState.inactive ||
        lifecycleState == AppLifecycleState.hidden) {
      await _engine!.pause(const PlayerPlaybackCommandRequest());
      await _setWakelock(false);
    }
  }

  /// Stops playback and releases screen wakelock cleanly prior to popping the
  /// `/trailer` route.
  Future<void> closeSession() async {
    await _cleanupResources();
  }

  Future<void> _resolveAndOpenTrailer() async {
    if (_isClosed || !ref.mounted) {
      return;
    }

    // Step 1: Increment generation and reset error state while keeping the
    // HUD visible during stream extraction.
    _loadGeneration += 1;
    final int currentGeneration = _loadGeneration;
    _livePosition = Duration.zero;
    _liveBufferedPosition = Duration.zero;
    _lastTimelineProgressEmitAt = null;
    state = state.copyWith(
      isInitializing: true,
      clearErrorKind: true,
      externalLaunchFailed: false,
      isHudVisible: true,
    );
    _syncTimelineProgress(force: true);

    // Step 2: Resolve direct video (+ optional external audio) stream URLs via
    // the injected TrailerStreamResolverService.
    final TrailerStreamResolverService resolverService = ref.read(
      trailerStreamResolverServiceProvider,
    );
    final ObjectResult<ResolvedTrailerStream> streamResult =
        await resolverService.resolveTrailerStream(
          ResolveTrailerStreamRequest(
            trailer: intent.trailer,
            // Explicitly document the 1080p fullscreen target ceiling.
            // ignore: avoid_redundant_argument_values
            maxVideoHeight: fullscreenMaxVideoHeight,
          ),
        );

    if (_isClosed || !ref.mounted || currentGeneration != _loadGeneration) {
      return;
    }

    final ResolvedTrailerStream? resolvedStream = streamResult.data;
    if (streamResult.isFailure || resolvedStream == null) {
      await _setWakelock(false);
      state = state.copyWith(
        isInitializing: false,
        isHudVisible: true,
        errorKind: _mapErrorToKind(streamResult),
      );
      return;
    }

    // Step 3: Open stream with audio enabled (`initialVolume: 100.0`), no
    // looping, and standard `contain` aspect fit.
    final ActionResult openResult = await _engine!.openMedia(
      OpenPlayerMediaRequest(
        streamUrl: resolvedStream.videoStreamUrl,
        httpHeaders: resolvedStream.httpHeaders,
        initialVolume: state.isMuted ? mutedEngineVolume : unmutedEngineVolume,
        externalAudioUrl: resolvedStream.audioStreamUrl,
      ),
    );

    if (_isClosed || !ref.mounted || currentGeneration != _loadGeneration) {
      return;
    }

    if (openResult.isFailure) {
      await _setWakelock(false);
      state = state.copyWith(
        isInitializing: false,
        isHudVisible: true,
        errorKind: TrailerPlayerErrorKind.streamUnavailable,
      );
      return;
    }

    await _setWakelock(true);
    final bool stillLoading =
        _engine!.currentState.status == PlayerEngineStatus.loading;
    state = state.copyWith(isInitializing: stillLoading, clearErrorKind: true);
    _restartHudAutoHideTimer();
  }

  void _handleEngineState(PlayerEngineState engineState) {
    if (_isClosed || !ref.mounted) {
      return;
    }
    _livePosition = engineState.position;
    _liveBufferedPosition = engineState.bufferedPosition;

    if (engineState.status == PlayerEngineStatus.error) {
      unawaited(_setWakelock(false));
      final TrailerPlayerErrorKind resolvedErrorKind =
          intent.trailer.isJellyfinLocal
          ? _inferJellyfinEngineErrorKind(engineState.error)
          : (engineState.error?.code ==
                    OpenfinErrorCodes.trailerStreamRestricted
                ? TrailerPlayerErrorKind.restricted
                : TrailerPlayerErrorKind.streamUnavailable);
      state = state.copyWith(
        engineState: engineState,
        isInitializing: false,
        isHudVisible: true,
        errorKind: resolvedErrorKind,
      );
      _syncTimelineProgress(force: true);
      return;
    }

    final bool isStructuralChange = _hasStructuralEngineStateChange(
      state.engineState,
      engineState,
    );
    final bool shouldKeepAwake =
        engineState.status == PlayerEngineStatus.playing;

    if (engineState.status == PlayerEngineStatus.completed ||
        engineState.status == PlayerEngineStatus.paused) {
      unawaited(_setWakelock(false));
      _cancelHudAutoHideTimer();
      if (isStructuralChange || state.isInitializing || !state.isHudVisible) {
        state = state.copyWith(
          engineState: engineState,
          isInitializing: false,
          isHudVisible: true,
        );
      }
      _syncTimelineProgress(force: true);
      return;
    }

    if (shouldKeepAwake) {
      unawaited(_setWakelock(true));
    }

    // WHY: High-frequency `position` / `bufferedPosition` ticks are pushed
    // strictly through `_timelineProgressNotifier` so steady fullscreen
    // trailer playback triggers 0 Riverpod state mutations and 0 page rebuilds.
    final bool nextIsInitializing =
        engineState.status == PlayerEngineStatus.loading;
    if (isStructuralChange || nextIsInitializing != state.isInitializing) {
      state = state.copyWith(
        engineState: engineState,
        isInitializing: nextIsInitializing,
      );
      _syncTimelineProgress(force: true);
      return;
    }

    _syncTimelineProgress();
  }

  bool _hasStructuralEngineStateChange(
    PlayerEngineState previous,
    PlayerEngineState next,
  ) {
    return previous.status != next.status ||
        previous.duration != next.duration ||
        previous.playbackSpeed != next.playbackSpeed ||
        previous.videoFitMode != next.videoFitMode ||
        previous.videoWidth != next.videoWidth ||
        previous.videoHeight != next.videoHeight ||
        previous.hasRenderedFirstFrame != next.hasRenderedFirstFrame ||
        previous.error != next.error;
  }

  void _syncTimelineProgress({bool force = false}) {
    if (_isClosed || _isNotifierDisposed || !ref.mounted) {
      return;
    }
    if (!state.isHudVisible) {
      return;
    }
    final DateTime now = DateTime.now();
    if (!force &&
        _lastTimelineProgressEmitAt != null &&
        now.difference(_lastTimelineProgressEmitAt!) <
            timelineProgressUpdateInterval) {
      return;
    }
    _lastTimelineProgressEmitAt = now;
    final Duration duration = state.engineState.duration;
    final Duration position = state.isScrubbing
        ? state.scrubPosition
        : _livePosition;
    final double progressFraction = duration.inMilliseconds > 0
        ? (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;
    final double bufferedFraction = duration.inMilliseconds > 0
        ? (_liveBufferedPosition.inMilliseconds / duration.inMilliseconds)
              .clamp(0.0, 1.0)
        : 0.0;
    final PlayerTimelineProgressData nextData = PlayerTimelineProgressData(
      progressFraction: progressFraction,
      bufferedFraction: bufferedFraction,
      elapsedLabel: PlayerTimeFormatter.formatDuration(position),
      remainingLabel: PlayerTimeFormatter.formatRemaining(
        position: position,
        duration: duration,
      ),
    );
    if (_timelineProgressNotifier.value != nextData) {
      _timelineProgressNotifier.value = nextData;
    }
  }

  TrailerPlayerErrorKind _mapErrorToKind(
    ObjectResult<ResolvedTrailerStream> failedResult,
  ) {
    if (failedResult.status == ResultStatus.offline) {
      return TrailerPlayerErrorKind.networkUnavailable;
    }
    if (failedResult.status == ResultStatus.unauthorized) {
      return TrailerPlayerErrorKind.unauthorized;
    }
    final String? errorCode = failedResult.error?.code;
    if (errorCode == OpenfinErrorCodes.trailerStreamRestricted) {
      return TrailerPlayerErrorKind.restricted;
    }
    if (errorCode == OpenfinErrorCodes.jellyfinSessionExpired ||
        errorCode == OpenfinErrorCodes.jellyfinInsufficientPermissions) {
      return TrailerPlayerErrorKind.unauthorized;
    }
    return TrailerPlayerErrorKind.streamUnavailable;
  }

  TrailerPlayerErrorKind _inferJellyfinEngineErrorKind(OpenfinError? error) {
    final String message = error?.technicalMessage.toLowerCase() ?? '';
    if (message.contains('401') || message.contains('403')) {
      return TrailerPlayerErrorKind.unauthorized;
    }
    return TrailerPlayerErrorKind.streamUnavailable;
  }

  Future<void> _setWakelock(bool isEnabled) async {
    // WHY: Edge-trigger wakelock platform IPCs so repeated playback ticks never
    // send redundant MethodChannel calls when the desired state is unchanged.
    if (_lastWakelockEnabled == isEnabled) {
      return;
    }
    _lastWakelockEnabled = isEnabled;
    final PlayerDeviceControlService? deviceControlService =
        _deviceControlService ??
        (ref.mounted ? ref.read(playerDeviceControlServiceProvider) : null);
    if (deviceControlService == null) {
      return;
    }
    await deviceControlService.setWakelock(
      SetPlayerWakelockRequest(isEnabled: isEnabled),
    );
  }

  void _restartHudAutoHideTimer() {
    _cancelHudAutoHideTimer();
    if (_isClosed || state.errorKind != null || state.isScrubbing) {
      return;
    }
    _hudHideTimer = Timer(hudAutoHideDelay, () {
      if (_isClosed ||
          !ref.mounted ||
          state.errorKind != null ||
          state.isScrubbing ||
          !state.engineState.isPlaying) {
        return;
      }
      state = state.copyWith(isHudVisible: false);
    });
  }

  void _cancelHudAutoHideTimer() {
    _hudHideTimer?.cancel();
    _hudHideTimer = null;
  }

  Future<void> _cleanupResources() async {
    if (_isClosed) {
      return;
    }
    _isClosed = true;
    _loadGeneration += 1;
    _cancelHudAutoHideTimer();
    await _engineStateSubscription?.cancel();
    _engineStateSubscription = null;
    await _setWakelock(false);
    final OpenfinPlayerEngine? engineToDispose = _engine;
    _engine = null;
    if (engineToDispose != null) {
      // WHY: `disposeEngine` already halts media playback and releases native
      // resources; skipping a redundant preceding `stop` avoids duplicate
      // WebView/libmpv teardown IPCs on close.
      await engineToDispose.disposeEngine(const PlayerPlaybackCommandRequest());
    }
  }
}

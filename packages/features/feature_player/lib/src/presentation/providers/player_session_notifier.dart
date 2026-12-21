import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../domain/player_active_segment_resolver.dart';
import '../../domain/player_cast_artwork_url_builder.dart';
import '../../domain/player_cast_load_request_builder.dart';
import '../../domain/player_feature_flags_state.dart';
import '../../domain/player_jellyfin_session_state.dart';
import '../../domain/player_quality_preset.dart';
import '../../domain/player_quality_preset_catalog.dart';
import '../../domain/player_session_error_kind.dart';
import '../../domain/player_session_switch_snapshot.dart';
import '../../domain/player_track_continuity_resolver.dart';
import '../../domain/player_transient_notice_kind.dart';
import '../../domain/player_vpn_cast_relay_notice_mapper.dart';
import '../../domain/player_vpn_cast_relay_url_rewriter.dart';
import '../../l10n/player_time_formatter.dart';
import '../state/player_session_view_state.dart';
import 'jellyfin_playback_service_provider.dart';
import 'player_cast_service_provider.dart';
import 'player_device_control_service_provider.dart';
import 'player_engine_factory_provider.dart';
import 'player_feature_flags_provider.dart';
import 'player_jellyfin_session_provider.dart';
import 'player_subtitle_preferences_provider.dart';
import 'vpn_cast_foreground_keeper_service_provider.dart';
import 'vpn_cast_relay_service_provider.dart';

/// Auto-disposed family provider managing one active fullscreen playback
/// session keyed by its launch [MediaPlaybackIntent].
final playerSessionProvider = NotifierProvider.autoDispose
    .family<PlayerSessionNotifier, PlayerSessionViewState, MediaPlaybackIntent>(
      PlayerSessionNotifier.new,
    );

/// Core Riverpod state machine orchestrating Openfin's fullscreen video player.
///
/// ### Responsibilities & Invariants
/// 1. **Direct Play → Automatic HLS Fallback**: Always negotiates Direct Play
///    first; if opening or decoding fails before playback starts, automatically
///    re-negotiates `PlaybackInfo(forceTranscoding: true)` once (guarded by
///    `_hasAttemptedHlsFallback` to prevent infinite retry loops).
/// 2. **HLS Track-Switch Renegotiation**: Switching audio tracks or selecting
///    server-burned subtitles (`Encode`) on a transcoded HLS stream
///    re-negotiates `PlaybackInfo` at the exact current timestamp so playback
///    continues seamlessly without jumping back to `00:00`.
/// 3. **Throttled + Event-Driven Jellyfin Sync**: Reports `Start` once upon
///    playback start, periodic `timeupdate` every **30 seconds**, immediate
///    updates on pause/unpause/seek/audio/subtitle changes, and `Stopped` on
///    exit, episode transition, or fatal error. Sync failures never interrupt
///    video playback.
/// 4. **In-Session Language Continuity**: Tracks the user's selected audio and
///    subtitle ISO language codes across Auto-Play episode transitions via
///    [PlayerTrackContinuityResolver] without altering global Jellyfin account
///    preferences.
/// 5. **HUD Auto-Hide, Gestures, Skip Segments, Up Next, Wakelock & PiP**:
///    Coordinates 5-second HUD auto-hide (pausing while popovers or scrubbing
///    are active), Control Lock, accumulating `-10s`/`+10s` double-tap seek,
///    session brightness & device volume swipes, pinch-to-zoom, 10-second Up
///    Next countdown, wakelock strictly while playing, and Android PiP vs.
///    background-pause lifecycle.
final class PlayerSessionNotifier extends Notifier<PlayerSessionViewState> {
  /// Creates a [PlayerSessionNotifier] scoped to [initialIntent].
  PlayerSessionNotifier(this.initialIntent);

  /// Initial movie or TV episode playback intent passed to `/player`.
  final MediaPlaybackIntent initialIntent;

  /// Periodic Jellyfin playback progress heartbeat interval (`30 seconds`).
  static const Duration progressSyncInterval = Duration(seconds: 30);

  /// Inactivity timeout before the full HUD auto-hides (`5 seconds`).
  static const Duration hudAutoHideDelay = Duration(seconds: 5);

  /// Temporary visibility duration for the Unlock button while locked (`3s`).
  static const Duration unlockHintDuration = Duration(seconds: 3);

  /// Double-tap seek increment (`10 seconds`).
  static const int seekStepSeconds = 10;

  /// Window during which consecutive double-taps accumulate (`1100ms`).
  static const Duration seekFeedbackDuration = Duration(milliseconds: 1100);

  /// Fade-out delay for vertical brightness/volume and pinch-to-zoom overlays.
  static const Duration gestureFeedbackDuration = Duration(milliseconds: 900);

  /// Default Up Next countdown duration (`10 seconds`).
  static const int defaultUpNextCountdownSeconds = 10;

  /// Brief grace period before pausing on background when OS PiP is supported
  /// so Android 12+ Auto-PiP's async `onPipModeChanged(true)` arrives first.
  static const Duration autoPipPauseGraceDuration = Duration(milliseconds: 250);

  /// Auto-dismiss duration for non-fatal stream switch notices (`5 seconds`).
  static const Duration transientNoticeDuration = Duration(seconds: 5);

  /// Throttle cadence (`300 ms`, ~3.3 Hz) for decoupled timeline scrubber
  /// updates while the HUD is visible, unlocked, and not in PiP.
  static const Duration timelineProgressUpdateInterval = Duration(
    milliseconds: 300,
  );

  /// Trailing debounce window (`600 ms`) coalescing rapid double-tap seeks
  /// into a single Jellyfin progress POST.
  static const Duration doubleTapSeekProgressDebounceDuration = Duration(
    milliseconds: 600,
  );

  final ValueNotifier<PlayerTimelineProgressData> _timelineProgressNotifier =
      ValueNotifier<PlayerTimelineProgressData>(
        PlayerTimelineProgressData.zero,
      );

  late final OpenfinPlayerEngine _engine;
  late final PlayerDeviceControlService _deviceControls;
  late final PlayerCastService _castService;
  late final VpnCastRelayService _vpnCastRelayService;
  late final VpnCastForegroundKeeperService _vpnCastForegroundKeeperService;
  late final JellyfinPlaybackService _playbackService;
  PlayerJellyfinSessionState _cachedSession = const PlayerJellyfinSessionState(
    isConfigured: false,
  );
  late PlayerSessionViewState _latestState;
  StreamSubscription<PlayerEngineState>? _engineSubscription;
  StreamSubscription<bool>? _pipSubscription;
  StreamSubscription<CastSessionState>? _castSessionSubscription;
  StreamSubscription<List<CastDeviceDescriptor>>? _castDevicesSubscription;
  StreamSubscription<VpnCastRelaySession?>? _vpnCastRelaySubscription;
  StreamSubscription<void>? _foregroundDisconnectSubscription;

  Timer? _hudAutoHideTimer;
  Timer? _progressSyncTimer;
  Timer? _unlockHintTimer;
  Timer? _seekFeedbackTimer;
  Timer? _seekProgressDebounceTimer;
  Timer? _gestureFeedbackTimer;
  Timer? _zoomFeedbackTimer;
  Timer? _upNextCountdownTimer;
  Timer? _backgroundPauseGraceTimer;
  Timer? _transientNoticeTimer;

  Duration _livePosition = Duration.zero;
  Duration _liveBufferedPosition = Duration.zero;
  Duration? _liveCastPosition;
  DateTime? _lastTimelineProgressEmitAt;
  int _lastEvaluatedSecond = -1;
  Duration? _pendingDebouncedSeekPosition;

  bool _isDisposed = false;
  bool _hasReportedStart = false;
  bool _hasReportedStop = false;
  bool _hasAttemptedHlsFallback = false;
  bool _isFallbackInProgress = false;
  bool _hasAppliedInitialTracks = false;
  bool _isRenegotiatingStream = false;
  bool _isTransitioningEpisode = false;
  bool _isEnteringPip = false;
  bool _isIntentionalCastDisconnect = false;
  bool _isIntentionalRelayStop = false;
  bool _hasActiveForegroundKeeper = false;
  bool _isAppBackgrounded = false;
  bool _isCastHandoffInProgress = false;
  bool _hasActiveCastDiscovery = false;
  Duration? _pendingCastHandoffPosition;
  bool _pendingCastHandoffAutoPlay = true;
  final Map<int, int> _castSubtitleTrackIdsByStreamIndex = <int, int>{};
  int _loadGeneration = 0;
  int _verticalSwipeSessionId = 0;
  bool _hasSwipeDeltaInCurrentGesture = false;
  PlayerSessionSwitchSnapshot? _pendingSwitchRollbackSnapshot;

  // In-session carried-over track language preferences for Auto-Play Next.
  String? _preferredAudioLanguageCode;
  String? _preferredSubtitleLanguageCode;
  bool _explicitlyDisabledSubtitles = false;

  // Baseline brightness/volume sampled at the start of a vertical swipe gesture.
  double _gestureStartBrightness = 0.5;
  double _gestureStartVolume = 0.5;

  /// Exposes the active [OpenfinPlayerEngine] so `PlayerPage` can pass it to
  /// `playerVideoSurfaceBuilderProvider`.
  OpenfinPlayerEngine get engine => _engine;

  /// Decoupled timeline scrubber progress stream updated at a throttled
  /// cadence strictly while the HUD is visible, unlocked, and not in PiP so
  /// steady playback causes zero full-page Riverpod rebuilds.
  ValueListenable<PlayerTimelineProgressData> get timelineProgressListenable =>
      _timelineProgressNotifier;

  @override
  set state(PlayerSessionViewState value) {
    _latestState = value;
    super.state = value;
  }

  @override
  PlayerSessionViewState build() {
    _engine = ref.read(playerEngineFactoryProvider).createEngine();
    _deviceControls = ref.read(playerDeviceControlServiceProvider);
    _castService = ref.read(playerCastServiceProvider);
    _vpnCastRelayService = ref.read(vpnCastRelayServiceProvider);
    _vpnCastForegroundKeeperService = ref.read(
      vpnCastForegroundKeeperServiceProvider,
    );
    _playbackService = ref.read(jellyfinPlaybackServiceProvider);
    _cachedSession = ref.read(playerJellyfinSessionProvider);
    final PlayerFeatureFlagsState initialFlags = ref.read(
      playerFeatureFlagsProvider,
    );
    final CastSessionState initialCastState = _castService.currentSessionState;
    _latestState = PlayerSessionViewState(
      activeIntent: initialIntent,
      isAwaitingFirstFrame: !initialCastState.isConnected,
      isCastFeatureEnabled: initialFlags.isCastEnabled,
      isCastVpnRelayEnabled: initialFlags.isCastVpnRelayEnabled,
      isVpnTransportActive: initialFlags.isVpnTransportActive,
      isVpnCastRelayActive: _vpnCastRelayService.currentSession != null,
      castSessionState: initialCastState,
      discoveredCastDevices: _castService.currentDiscoveredDevices,
    );
    _engineSubscription = _engine.stateStream.listen(_handleEngineState);

    _pipSubscription = _deviceControls.isInPipModeStream.listen(
      _handlePipModeChanged,
    );
    _castSessionSubscription = _castService.sessionStateStream.listen(
      _handleCastSessionState,
    );
    _castDevicesSubscription = _castService.discoveredDevicesStream.listen(
      _handleDiscoveredCastDevices,
    );
    _vpnCastRelaySubscription = _vpnCastRelayService.sessionStream.listen(
      _handleVpnCastRelaySessionChanged,
    );
    ref.listen<PlayerFeatureFlagsState>(
      playerFeatureFlagsProvider,
      _handleFeatureFlagsChanged,
    );

    ref.onDispose(_cleanupResources);

    unawaited(_initializeSession(initialIntent));
    return _latestState;
  }

  /// Retries loading the active item from the last known playback position.
  Future<void> retryPlayback() async {
    final Duration resumePosition = _resolveEffectivePosition(state);
    final int resumeTicks =
        resumePosition.inMicroseconds *
        JellyfinMediaSegment.ticksPerMicrosecond;
    final MediaPlaybackIntent retryIntent = MediaPlaybackIntent(
      itemId: state.activeIntent.itemId,
      title: state.activeIntent.title,
      isSeries: state.activeIntent.isSeries,
      episodeId: state.activeIntent.episodeId,
      seasonNumber: state.activeIntent.seasonNumber,
      episodeNumber: state.activeIntent.episodeNumber,
      resumePositionTicks: resumeTicks > 0
          ? resumeTicks
          : state.activeIntent.resumePositionTicks,
      restartFromBeginning:
          resumeTicks <= 0 && state.activeIntent.restartFromBeginning,
      mediaSourceId:
          state.activeSource?.mediaSourceId ?? state.activeIntent.mediaSourceId,
      backdropUrl: state.activeIntent.backdropUrl,
    );
    await _loadIntent(retryIntent);
  }

  /// Toggles visibility of the full Liquid Glass HUD on single tap.
  void toggleHudVisibility() {
    if (state.isControlsLocked || state.isInPipMode) {
      return;
    }
    if (state.activePopover != null) {
      dismissPopover();
      return;
    }
    final bool nextVisible = !state.isHudVisible;
    state = state.copyWith(isHudVisible: nextVisible);
    if (nextVisible) {
      _syncTimelineProgress(force: true);
      _resetHudAutoHideTimer();
    } else {
      _hudAutoHideTimer?.cancel();
    }
  }

  /// Toggles play/pause on the active playback engine (or connected Cast
  /// receiver) and immediately reports the transition to Jellyfin.
  Future<void> togglePlayPause() async {
    if (state.isControlsLocked) {
      return;
    }
    _resetHudAutoHideTimer();
    if (state.isCasting) {
      if (state.effectiveIsPlaying) {
        _flushPendingDebouncedSeekProgress();
        _stopProgressSyncTimer();
        await _castService.pause(const CastPlaybackCommandRequest());
        if (_isDisposed) {
          return;
        }
        unawaited(
          _reportProgress(
            eventName: JellyfinPlaybackProgressEvent.pause,
            isPaused: true,
          ),
        );
      } else {
        await _castService.play(const CastPlaybackCommandRequest());
        if (_isDisposed) {
          return;
        }
        if (_hasReportedStart) {
          _startProgressSyncTimer();
        }
        unawaited(
          _reportProgress(
            eventName: JellyfinPlaybackProgressEvent.unpause,
            isPaused: false,
          ),
        );
      }
      return;
    }

    if (state.isPlaying) {
      _flushPendingDebouncedSeekProgress();
      _stopProgressSyncTimer();
      await _engine.pause(const PlayerPlaybackCommandRequest());
      if (_isDisposed) {
        return;
      }
      unawaited(
        _reportProgress(
          eventName: JellyfinPlaybackProgressEvent.pause,
          isPaused: true,
        ),
      );
    } else {
      await _engine.play(const PlayerPlaybackCommandRequest());
      if (_isDisposed) {
        return;
      }
      if (_hasReportedStart) {
        _startProgressSyncTimer();
      }
      unawaited(
        _reportProgress(
          eventName: JellyfinPlaybackProgressEvent.unpause,
          isPaused: false,
        ),
      );
    }
  }

  /// Seeks relative to the current playback position by [deltaSeconds] (for
  /// example `-10` or `+10`) and reports progress immediately.
  Future<void> seekRelativeSeconds(
    int deltaSeconds, {
    bool isDoubleTapGesture = false,
  }) async {
    if (state.isControlsLocked) {
      return;
    }
    final Duration duration = state.effectiveDuration;
    final Duration current = _resolveEffectivePosition(state);
    Duration target = current + Duration(seconds: deltaSeconds);
    if (target.isNegative) {
      target = Duration.zero;
    } else if (duration > Duration.zero && target > duration) {
      target = duration;
    }

    if (state.isCasting) {
      _liveCastPosition = target;
    } else {
      _livePosition = target;
    }
    _lastEvaluatedSecond = -1;
    _syncTimelineProgress(force: true);

    if (isDoubleTapGesture) {
      // Accumulate consecutive taps in the same direction without revealing the
      // full HUD.
      final int previousAccumulated = state.accumulatedSeekSeconds;
      final bool isSameDirection =
          (previousAccumulated > 0 && deltaSeconds > 0) ||
          (previousAccumulated < 0 && deltaSeconds < 0);
      final int nextAccumulated = isSameDirection
          ? previousAccumulated + deltaSeconds
          : deltaSeconds;
      state = state.copyWith(accumulatedSeekSeconds: nextAccumulated);
      _seekFeedbackTimer?.cancel();
      _seekFeedbackTimer = Timer(seekFeedbackDuration, () {
        if (!_isDisposed) {
          state = state.copyWith(accumulatedSeekSeconds: 0);
        }
      });
    } else {
      _resetHudAutoHideTimer();
    }

    if (state.isCasting) {
      await _castService.seek(CastSeekRequest(position: target));
    } else {
      await _engine.seek(SeekPlayerRequest(targetPosition: target));
    }
    if (_isDisposed) {
      return;
    }
    if (isDoubleTapGesture) {
      // WHY: Coalesce rapid consecutive double-tap seeks into one trailing
      // Jellyfin progress POST after 600 ms (flushed immediately on pause,
      // stop, or dispose) instead of firing an HTTP request on every tap.
      _scheduleDebouncedSeekProgressReport(target);
    } else {
      _cancelPendingDebouncedSeekProgress();
      unawaited(
        _reportProgress(
          eventName: JellyfinPlaybackProgressEvent.seek,
          overridePosition: target,
        ),
      );
    }
  }

  /// Begins timeline scrubbing and pauses HUD auto-hide.
  void beginScrub() {
    _hudAutoHideTimer?.cancel();
    state = state.copyWith(
      isScrubbing: true,
      scrubPreviewPosition: _resolveEffectivePosition(state),
    );
    _syncTimelineProgress(force: true);
  }

  /// Updates the timeline preview timestamp during active scrubbing.
  void updateScrubFraction(double normalizedFraction) {
    final Duration duration = state.effectiveDuration;
    if (duration <= Duration.zero) {
      return;
    }
    final double clamped = normalizedFraction.clamp(0.0, 1.0);
    final Duration previewPosition = Duration(
      milliseconds: (duration.inMilliseconds * clamped).round(),
    );
    state = state.copyWith(scrubPreviewPosition: previewPosition);
    _syncTimelineProgress(force: true);
  }

  /// Commits the scrubbed timestamp to the engine and reports seek progress.
  Future<void> endScrubFraction(double normalizedFraction) async {
    final Duration duration = state.effectiveDuration;
    final double clamped = normalizedFraction.clamp(0.0, 1.0);
    final Duration targetPosition = duration > Duration.zero
        ? Duration(milliseconds: (duration.inMilliseconds * clamped).round())
        : Duration.zero;
    if (state.isCasting) {
      _liveCastPosition = targetPosition;
    } else {
      _livePosition = targetPosition;
    }
    _lastEvaluatedSecond = -1;
    _cancelPendingDebouncedSeekProgress();
    state = state.copyWith(isScrubbing: false, clearScrubPreviewPosition: true);
    _syncTimelineProgress(force: true);
    _resetHudAutoHideTimer();
    if (state.isCasting) {
      await _castService.seek(CastSeekRequest(position: targetPosition));
    } else {
      await _engine.seek(SeekPlayerRequest(targetPosition: targetPosition));
    }
    if (_isDisposed) {
      return;
    }
    unawaited(
      _reportProgress(
        eventName: JellyfinPlaybackProgressEvent.seek,
        overridePosition: targetPosition,
      ),
    );
  }

  /// Opens or toggles one of the four bottom-right anchored popover menus.
  void selectPopover(PlayerHudPopoverType popoverType) {
    if (state.isControlsLocked) {
      return;
    }
    if (state.activePopover == popoverType) {
      dismissPopover();
      return;
    }
    _hudAutoHideTimer?.cancel();
    state = state.copyWith(isHudVisible: true, activePopover: popoverType);
    _syncTimelineProgress(force: true);
  }

  /// Dismisses the currently open anchored popover menu and resumes HUD
  /// auto-hide.
  void dismissPopover() {
    if (state.activePopover == null) {
      return;
    }
    state = state.copyWith(clearActivePopover: true);
    _resetHudAutoHideTimer();
  }

  /// Dismisses any active non-fatal transient HUD notice banner.
  void dismissTransientNotice() {
    _transientNoticeTimer?.cancel();
    if (state.transientNoticeKind != null) {
      state = state.copyWith(clearTransientNoticeKind: true);
    }
  }

  /// Switches the active stream quality to [preset], or restores
  /// `Auto (Original)` when [preset] is `null`.
  Future<void> selectQualityPreset(PlayerQualityPreset? preset) async {
    state = state.copyWith(clearActivePopover: true);
    _resetHudAutoHideTimer();
    if (state.selectedQualityPreset?.id == preset?.id) {
      return;
    }
    await _switchStream(
      targetMediaSourceId: state.activeSource?.mediaSourceId,
      targetQualityPreset: preset,
      isVersionSwitch: false,
    );
  }

  /// Switches playback to another physical Jellyfin `MediaSource` identified by
  /// [mediaSourceId] while preserving timestamp, play/pause state, and
  /// language preferences.
  Future<void> selectMediaSource(String mediaSourceId) async {
    state = state.copyWith(clearActivePopover: true);
    _resetHudAutoHideTimer();
    final String trimmedId = mediaSourceId.trim();
    if (trimmedId.isEmpty || state.activeSource?.mediaSourceId == trimmedId) {
      return;
    }
    await _switchStream(
      targetMediaSourceId: trimmedId,
      targetQualityPreset: state.selectedQualityPreset,
      isVersionSwitch: true,
    );
  }

  /// Switches the active audio track, seamlessly renegotiating HLS
  /// `PlaybackInfo` at the current timestamp if streaming via transcoding.
  Future<void> selectAudioTrack(int streamIndex) async {
    final JellyfinPlaybackSource? source = state.activeSource;
    if (source == null) {
      return;
    }

    final JellyfinMediaStreamTrack? selectedTrack = _findTrackByIndex(
      source.audioTracks,
      streamIndex,
    );
    _preferredAudioLanguageCode = selectedTrack?.languageCode;

    state = state.copyWith(
      activeAudioStreamIndex: streamIndex,
      clearActivePopover: true,
    );
    _resetHudAutoHideTimer();

    if (state.isCasting ||
        source.resolvedPlayMethod == JellyfinPlaybackMethod.transcode) {
      // WHY: Transcoded HLS streams and Cast receivers select audio via
      // Jellyfin PlaybackInfo renegotiation at the exact current timestamp so
      // playback continues seamlessly without jumping back to `00:00`.
      await _renegotiateHlsForTrackSwitch(
        audioStreamIndex: streamIndex,
        subtitleStreamIndex: state.activeSubtitleStreamIndex,
        eventName: JellyfinPlaybackProgressEvent.audioTrackChange,
      );
      return;
    }

    final String? engineTrackId = _resolveEngineAudioTrackId(
      source: source,
      jellyfinStreamIndex: streamIndex,
    );
    if (engineTrackId != null) {
      await _engine.setAudioTrack(
        SetPlayerAudioTrackRequest(trackId: engineTrackId),
      );
    }

    unawaited(
      _reportProgress(
        eventName: JellyfinPlaybackProgressEvent.audioTrackChange,
      ),
    );
  }

  /// Switches or disables (`streamIndex == null`) the active subtitle track.
  Future<void> selectSubtitleTrack(int? streamIndex) async {
    final JellyfinPlaybackSource? source = state.activeSource;
    if (source == null) {
      return;
    }

    if (streamIndex == null) {
      _explicitlyDisabledSubtitles = true;
      _preferredSubtitleLanguageCode = null;
      state = state.copyWith(
        clearActiveSubtitleStreamIndex: true,
        clearActivePopover: true,
      );
      _resetHudAutoHideTimer();

      if (state.isCasting) {
        await _castService.selectTracks(
          const CastSelectTracksRequest(disableSubtitles: true),
        );
        unawaited(
          _reportProgress(
            eventName: JellyfinPlaybackProgressEvent.subtitleTrackChange,
          ),
        );
        return;
      }

      if (source.resolvedPlayMethod == JellyfinPlaybackMethod.transcode) {
        await _renegotiateHlsForTrackSwitch(
          audioStreamIndex: state.activeAudioStreamIndex,
          subtitleStreamIndex: -1,
          eventName: JellyfinPlaybackProgressEvent.subtitleTrackChange,
        );
        return;
      }

      await _engine.setSubtitleTrack(const SetPlayerSubtitleTrackRequest());
      unawaited(
        _reportProgress(
          eventName: JellyfinPlaybackProgressEvent.subtitleTrackChange,
        ),
      );
      return;
    }

    final JellyfinMediaStreamTrack? selectedTrack = _findTrackByIndex(
      source.subtitleTracks,
      streamIndex,
    );
    _explicitlyDisabledSubtitles = false;
    _preferredSubtitleLanguageCode = selectedTrack?.languageCode;

    state = state.copyWith(
      activeSubtitleStreamIndex: streamIndex,
      clearActivePopover: true,
    );
    _resetHudAutoHideTimer();

    if (state.isCasting) {
      final int? castTrackId = _castSubtitleTrackIdsByStreamIndex[streamIndex];
      if (castTrackId != null) {
        await _castService.selectTracks(
          CastSelectTracksRequest(subtitleTrackId: castTrackId),
        );
        unawaited(
          _reportProgress(
            eventName: JellyfinPlaybackProgressEvent.subtitleTrackChange,
          ),
        );
      } else {
        await _renegotiateHlsForTrackSwitch(
          audioStreamIndex: state.activeAudioStreamIndex,
          subtitleStreamIndex: streamIndex,
          eventName: JellyfinPlaybackProgressEvent.subtitleTrackChange,
        );
      }
      return;
    }

    if (source.resolvedPlayMethod == JellyfinPlaybackMethod.transcode &&
        (selectedTrack?.requiresServerRenegotiation ?? false)) {
      await _renegotiateHlsForTrackSwitch(
        audioStreamIndex: state.activeAudioStreamIndex,
        subtitleStreamIndex: streamIndex,
        eventName: JellyfinPlaybackProgressEvent.subtitleTrackChange,
      );
      return;
    }

    final String? embeddedEngineTrackId = _resolveEngineSubtitleTrackId(
      source: source,
      jellyfinStreamIndex: streamIndex,
    );
    final bool preferExternalDelivery =
        selectedTrack != null &&
        selectedTrack.externalDeliveryUrl != null &&
        (selectedTrack.isExternal ||
            selectedTrack.deliveryMethod?.toLowerCase() == 'external' ||
            embeddedEngineTrackId == null);

    if (preferExternalDelivery) {
      await _engine.setSubtitleTrack(
        SetPlayerSubtitleTrackRequest(
          trackId: '${selectedTrack.index}',
          externalSubtitleUrl: selectedTrack.externalDeliveryUrl,
          externalSubtitleTitle: selectedTrack.displayTitle,
          externalSubtitleLanguageCode: selectedTrack.languageCode,
          isTextSubtitle: selectedTrack.isTextSubtitle,
        ),
      );
    } else if (embeddedEngineTrackId != null) {
      await _engine.setSubtitleTrack(
        SetPlayerSubtitleTrackRequest(
          trackId: embeddedEngineTrackId,
          isTextSubtitle: selectedTrack?.isTextSubtitle ?? true,
        ),
      );
    }

    unawaited(
      _reportProgress(
        eventName: JellyfinPlaybackProgressEvent.subtitleTrackChange,
      ),
    );
  }

  /// Updates the active video surface scaling mode (`contain`, `cover`,
  /// `stretch`).
  Future<void> setVideoFitMode(
    PlayerVideoFitMode fitMode, {
    bool isPinchGesture = false,
  }) async {
    if (state.isControlsLocked) {
      return;
    }
    await _engine.setVideoFit(SetPlayerVideoFitRequest(fitMode: fitMode));
    if (_isDisposed) {
      return;
    }
    if (isPinchGesture) {
      state = state.copyWith(
        videoFitMode: fitMode,
        zoomFeedbackFitMode: fitMode,
      );
      _zoomFeedbackTimer?.cancel();
      _zoomFeedbackTimer = Timer(gestureFeedbackDuration, () {
        if (!_isDisposed) {
          state = state.copyWith(clearZoomFeedbackFitMode: true);
        }
      });
    } else {
      _zoomFeedbackTimer?.cancel();
      state = state.copyWith(
        videoFitMode: fitMode,
        clearActivePopover: true,
        clearZoomFeedbackFitMode: true,
      );
      _resetHudAutoHideTimer();
    }
  }

  /// Updates the active playback speed (`0.5x`–`2.0x`).
  Future<void> setPlaybackSpeed(double speed) async {
    if (state.isControlsLocked) {
      return;
    }
    final ActionResult result = await _engine.setPlaybackSpeed(
      SetPlayerPlaybackSpeedRequest(speed: speed),
    );
    if (_isDisposed) {
      return;
    }
    if (result.isSuccess) {
      state = state.copyWith(playbackSpeed: speed, clearActivePopover: true);
      _resetHudAutoHideTimer();
    }
  }

  /// Toggles Control Lock on or off.
  void toggleControlsLock() {
    final bool nextLocked = !state.isControlsLocked;
    _hudAutoHideTimer?.cancel();
    _unlockHintTimer?.cancel();
    if (nextLocked) {
      _zoomFeedbackTimer?.cancel();
      state = state.copyWith(
        isControlsLocked: true,
        isHudVisible: false,
        isUnlockHintVisible: true,
        clearActivePopover: true,
        clearGestureIndicator: true,
        clearZoomFeedbackFitMode: true,
      );
      _scheduleUnlockHintHide();
    } else {
      state = state.copyWith(
        isControlsLocked: false,
        isUnlockHintVisible: false,
        isHudVisible: true,
      );
      _syncTimelineProgress(force: true);
      _resetHudAutoHideTimer();
    }
  }

  /// Briefly reveals only the Unlock button when the user taps the screen
  /// while Control Lock is active.
  void handleTapWhileLocked() {
    if (!state.isControlsLocked) {
      return;
    }
    state = state.copyWith(isUnlockHintVisible: true);
    _scheduleUnlockHintHide();
  }

  /// Begins a vertical brightness (left) or volume (right) swipe gesture.
  Future<void> beginVerticalSwipeGesture({required bool isBrightness}) async {
    if (state.isControlsLocked) {
      return;
    }
    if (state.isCasting && isBrightness) {
      return;
    }
    final int swipeSessionId = ++_verticalSwipeSessionId;
    _hasSwipeDeltaInCurrentGesture = false;
    if (isBrightness) {
      final ObjectResult<double> result = await _deviceControls
          .getCurrentBrightness();
      if (!_isDisposed &&
          swipeSessionId == _verticalSwipeSessionId &&
          !_hasSwipeDeltaInCurrentGesture) {
        _gestureStartBrightness = (result.data ?? 0.5).clamp(0.0, 1.0);
      }
    } else if (state.isCasting) {
      _gestureStartVolume = state.castSessionState.volume.clamp(0.0, 1.0);
    } else {
      final ObjectResult<double> result = await _deviceControls
          .getCurrentVolume();
      if (!_isDisposed &&
          swipeSessionId == _verticalSwipeSessionId &&
          !_hasSwipeDeltaInCurrentGesture) {
        _gestureStartVolume = (result.data ?? 0.5).clamp(0.0, 1.0);
      }
    }
  }

  /// Updates session brightness or device/remote media volume during a vertical
  /// swipe without revealing the full HUD.
  Future<void> updateVerticalSwipeGesture({
    required bool isBrightness,
    required double normalizedDelta,
    required String semanticsLabel,
  }) async {
    if (state.isControlsLocked) {
      return;
    }
    if (state.isCasting && isBrightness) {
      return;
    }
    _hasSwipeDeltaInCurrentGesture = true;
    _gestureFeedbackTimer?.cancel();

    if (isBrightness) {
      final double nextLevel = (_gestureStartBrightness + normalizedDelta)
          .clamp(0.0, 1.0);
      _gestureStartBrightness = nextLevel;
      state = state.copyWith(
        gestureIndicator: PlayerHudGestureIndicatorData(
          isBrightness: true,
          normalizedLevel: nextLevel,
          semanticsLabel: semanticsLabel,
        ),
      );
      await _deviceControls.setSessionBrightness(
        SetPlayerBrightnessRequest(brightness: nextLevel),
      );
    } else {
      final double nextLevel = (_gestureStartVolume + normalizedDelta).clamp(
        0.0,
        1.0,
      );
      _gestureStartVolume = nextLevel;
      state = state.copyWith(
        gestureIndicator: PlayerHudGestureIndicatorData(
          isBrightness: false,
          normalizedLevel: nextLevel,
          semanticsLabel: semanticsLabel,
        ),
      );
      if (state.isCasting) {
        await _castService.setVolume(CastSetVolumeRequest(volume: nextLevel));
      } else {
        await _deviceControls.setDeviceVolume(
          SetPlayerVolumeRequest(volume: nextLevel),
        );
      }
    }
  }

  /// Schedules fade-out of the vertical brightness/volume indicator after the
  /// drag completes.
  void endVerticalSwipeGesture() {
    _gestureFeedbackTimer?.cancel();
    _gestureFeedbackTimer = Timer(gestureFeedbackDuration, () {
      if (!_isDisposed) {
        state = state.copyWith(clearGestureIndicator: true);
      }
    });
  }

  /// Jumps directly to the end of the currently active skippable segment
  /// (`Intro`, `Outro`, or `Recap`).
  Future<void> skipActiveSegment() async {
    final JellyfinMediaSegment? segment = state.activeSkipSegment;
    if (segment == null) {
      return;
    }
    final Duration targetPosition = segment.endDuration;
    if (state.isCasting) {
      _liveCastPosition = targetPosition;
    } else {
      _livePosition = targetPosition;
    }
    _lastEvaluatedSecond = -1;
    _cancelPendingDebouncedSeekProgress();
    state = state.copyWith(clearActiveSkipSegment: true);
    _syncTimelineProgress(force: true);
    if (state.isCasting) {
      await _castService.seek(CastSeekRequest(position: targetPosition));
    } else {
      await _engine.seek(SeekPlayerRequest(targetPosition: targetPosition));
    }
    if (_isDisposed) {
      return;
    }
    unawaited(
      _reportProgress(
        eventName: JellyfinPlaybackProgressEvent.seek,
        overridePosition: targetPosition,
      ),
    );
  }

  /// Dismisses the Up Next card and suppresses auto-advance for the remainder
  /// of the current episode.
  void cancelUpNext() {
    _upNextCountdownTimer?.cancel();
    state = state.copyWith(isUpNextVisible: false, isUpNextCancelled: true);
    if (state.engineState?.status == PlayerEngineStatus.completed) {
      unawaited(_setWakelock(false));
      unawaited(_configureAutoPip(false));
      unawaited(_reportStoppedOnce());
    }
  }

  /// Transitions seamlessly in-place to the prefetched preceding TV episode
  /// without closing the fullscreen player, starting from `00:00`.
  Future<void> playPreviousEpisodeNow() async {
    if (state.isControlsLocked || state.isInPipMode) {
      return;
    }
    final JellyfinNextEpisodeTarget? previousEpisode = state.previousEpisode;
    if (previousEpisode == null) {
      return;
    }
    await _transitionToEpisode(previousEpisode);
  }

  /// Transitions seamlessly in-place to the prefetched next TV episode without
  /// closing the fullscreen player, starting from `00:00`.
  Future<void> playNextEpisodeNow() async {
    final JellyfinNextEpisodeTarget? nextEpisode = state.nextEpisode;
    if (nextEpisode == null) {
      return;
    }
    await _transitionToEpisode(nextEpisode);
  }

  /// Shared guarded episode transition routine for manual Previous/Next HUD
  /// navigation and automatic Up Next handoff.
  ///
  /// ### Transition Invariants
  /// - `_isTransitioningEpisode` ignores rapid duplicate taps while a
  ///   transition is already in flight.
  /// - Reports playback stopped for the departing episode at its current
  ///   position before loading the target episode.
  /// - Launches the target episode with `restartFromBeginning: true` (`00:00`)
  ///   so manual navigation and Up Next ignore stale resume timestamps while
  ///   preserving in-session audio/subtitle language preferences, playback speed,
  ///   and video fit mode.
  Future<void> _transitionToEpisode(
    JellyfinNextEpisodeTarget targetEpisode,
  ) async {
    if (_isTransitioningEpisode) {
      return;
    }
    _isTransitioningEpisode = true;
    _upNextCountdownTimer?.cancel();

    try {
      _flushPendingDebouncedSeekProgress();
      await _reportStoppedOnce();
      final MediaPlaybackIntent targetIntent = MediaPlaybackIntent(
        itemId: targetEpisode.seriesId,
        episodeId: targetEpisode.episodeId,
        title: targetEpisode.title,
        isSeries: true,
        seasonNumber: targetEpisode.seasonNumber,
        episodeNumber: targetEpisode.episodeNumber,
        restartFromBeginning: true,
        backdropUrl: state.activeIntent.backdropUrl,
      );
      await _loadIntent(targetIntent);
    } finally {
      _isTransitioningEpisode = false;
    }
  }

  /// Requests OS Picture-in-Picture mode manually (Android API 26+).
  Future<void> enterPictureInPicture() async {
    if (!state.isPipSupported || state.isCasting) {
      return;
    }
    final int width = state.engineState?.videoWidth ?? 16;
    final int height = state.engineState?.videoHeight ?? 9;
    _isEnteringPip = true;
    final ActionResult result = await _deviceControls.enterPictureInPicture(
      EnterPlayerPipRequest(
        aspectRatioNumerator: width,
        aspectRatioDenominator: height,
      ),
    );
    if (_isDisposed) {
      _isEnteringPip = false;
      return;
    }
    if (result.isSuccess) {
      _backgroundPauseGraceTimer?.cancel();
      state = state.copyWith(isHudVisible: false, clearActivePopover: true);
    } else {
      _isEnteringPip = false;
    }
  }

  /// Handles Flutter [AppLifecycleState] transitions (pausing playback and
  /// releasing wakelock when backgrounded without PiP).
  Future<void> handleAppLifecycleChanged(AppLifecycleState lifecycle) async {
    if (_isDisposed) {
      return;
    }
    if (lifecycle == AppLifecycleState.resumed) {
      _isAppBackgrounded = false;
      _backgroundPauseGraceTimer?.cancel();
      _isEnteringPip = false;
      return;
    }
    if (lifecycle == AppLifecycleState.paused ||
        lifecycle == AppLifecycleState.hidden) {
      _isAppBackgrounded = true;
      // WHY: While casting to Chromecast or AirPlay, backgrounding the mobile
      // app must keep remote playback alive and suppress local auto-PiP.
      if (state.isCasting) {
        return;
      }
      if (state.isInPipMode || _isEnteringPip || !state.isPlaying) {
        return;
      }
      if (state.isPipSupported) {
        // Defer background pause briefly when OS PiP is supported so Android
        // 12+ Auto-PiP's async `onPipModeChanged(true)` arrives first and
        // cancels the pause cleanly.
        _backgroundPauseGraceTimer?.cancel();
        _backgroundPauseGraceTimer = Timer(autoPipPauseGraceDuration, () {
          if (!_isDisposed &&
              !state.isInPipMode &&
              !_isEnteringPip &&
              state.isPlaying) {
            unawaited(_pauseForBackground());
          }
        });
        return;
      }
      await _pauseForBackground();
    }
  }

  Future<void> _pauseForBackground() async {
    _flushPendingDebouncedSeekProgress();
    _stopProgressSyncTimer();
    await _engine.pause(const PlayerPlaybackCommandRequest());
    if (_isDisposed) {
      return;
    }
    await _setWakelock(false);
    unawaited(
      _reportProgress(
        eventName: JellyfinPlaybackProgressEvent.pause,
        isPaused: true,
      ),
    );
  }

  /// Reports final playback stop to Jellyfin, disconnects any active Cast
  /// session, and releases wakelock/brightness cleanly before popping
  /// `PlayerPage`.
  Future<void> closeSession() async {
    _flushPendingDebouncedSeekProgress();
    _cancelAllTimers();
    await _reportStoppedOnce();
    if (_hasActiveCastDiscovery ||
        state.isCastPickerOpen ||
        state.isCastScanning) {
      _hasActiveCastDiscovery = false;
      await _castService.stopDiscovery(const StopCastDiscoveryRequest());
    }
    if (state.isCasting || state.isCastConnecting) {
      _isIntentionalCastDisconnect = true;
      await _castService.disconnect(const DisconnectCastSessionRequest());
    }
    await _stopVpnRelayAndForegroundKeeper(reason: 'player_session_closed');
    await _engine.stop(const PlayerPlaybackCommandRequest());
    await _setWakelock(false);
    await _configureAutoPip(false);
    await _deviceControls.restoreSystemBrightness(
      const RestorePlayerBrightnessRequest(),
    );
  }

  Future<void> _initializeSession(MediaPlaybackIntent intent) async {
    final ObjectResult<bool> pipResult = await _deviceControls.isPipSupported();
    final ObjectResult<bool> castResult = await _castService.isCastSupported(
      const CheckCastSupportRequest(),
    );
    if (_isDisposed) {
      return;
    }
    state = state.copyWith(
      isPipSupported: pipResult.data ?? false,
      isCastSupported: castResult.data ?? false,
    );
    await _loadIntent(intent);
  }

  Future<void> _loadIntent(
    MediaPlaybackIntent intent, {
    bool forceTranscoding = false,
  }) async {
    if (_isDisposed) {
      return;
    }
    final int loadGeneration = ++_loadGeneration;
    _cancelPendingDebouncedSeekProgress();
    _cancelAllTimers();
    _livePosition = Duration.zero;
    _liveBufferedPosition = Duration.zero;
    _lastTimelineProgressEmitAt = null;
    _lastEvaluatedSecond = -1;
    _hasReportedStart = false;
    _hasReportedStop = false;
    _hasAttemptedHlsFallback = forceTranscoding;
    if (!forceTranscoding) {
      _isFallbackInProgress = false;
    }
    _hasAppliedInitialTracks = false;

    // WHY: Reset every transient per-episode HUD state (segments, Up Next,
    // open popovers, gesture pills, scrubbing preview, and errors) upfront so
    // switching episodes never leaks stale overlays from the departing episode.
    // `isAwaitingFirstFrame` is armed exclusively here (initial launch,
    // Next/Previous Episode transition, retry after error, and initial Direct
    // Play -> HLS fallback) so mid-playback pause, rebuffering, or
    // quality/version switches never re-cover active video with the backdrop.
    state = state.copyWith(
      activeIntent: intent,
      isInitializing: true,
      isAwaitingFirstFrame: !state.isCasting,
      isAwaitingVideoLoad: true,
      clearPlaybackInfo: true,
      clearActiveSource: true,
      clearActiveAudioStreamIndex: true,
      clearActiveSubtitleStreamIndex: true,
      isScrubbing: false,
      clearScrubPreviewPosition: true,
      clearActivePopover: true,
      clearGestureIndicator: true,
      accumulatedSeekSeconds: 0,
      clearZoomFeedbackFitMode: true,
      mediaSegments: const <JellyfinMediaSegment>[],
      clearActiveSkipSegment: true,
      clearPreviousEpisode: true,
      clearNextEpisode: true,
      isUpNextVisible: false,
      upNextCountdownSeconds: defaultUpNextCountdownSeconds,
      isUpNextCancelled: false,
      clearError: true,
    );

    final PlayerJellyfinSessionState session = ref.read(
      playerJellyfinSessionProvider,
    );
    _cachedSession = session;
    if (!session.hasCompleteCredentials) {
      state = state.copyWith(
        isInitializing: false,
        isAwaitingFirstFrame: false,
        errorKind: PlayerSessionErrorKind.unconfiguredServer,
      );
      return;
    }

    final String targetItemId = _resolveActiveItemId(intent);
    final int startTimeTicks = intent.restartFromBeginning
        ? 0
        : intent.resumePositionTicks;
    final PlayerQualityPreset? activeQualityPreset =
        state.selectedQualityPreset;

    final ObjectResult<JellyfinPlaybackInfo> infoResult = await _playbackService
        .getPlaybackInfo(
          GetJellyfinPlaybackInfoRequest(
            serverUrl: session.serverUrl!,
            userId: session.userId!,
            deviceId: session.deviceId!,
            accessToken: session.accessToken!,
            itemId: targetItemId,
            startTimeTicks: startTimeTicks,
            mediaSourceId: intent.mediaSourceId,
            maxStreamingBitrate: activeQualityPreset?.bitrateBps,
            maxVideoHeight: activeQualityPreset?.maxHeight,
            forceTranscoding: forceTranscoding || activeQualityPreset != null,
            profileTarget: _activeProfileTarget,
          ),
        );

    if (_isDisposed || loadGeneration != _loadGeneration) {
      return;
    }

    if (infoResult.isFailure || infoResult.data?.primarySource == null) {
      if (infoResult.status == ResultStatus.unauthorized &&
          (state.isCasting || state.isCastConnecting)) {
        await _stopVpnRelayAndForegroundKeeper(reason: 'session_expired');
        _isIntentionalCastDisconnect = true;
        await _castService.disconnect(const DisconnectCastSessionRequest());
        if (_isDisposed) {
          return;
        }
      }
      state = state.copyWith(
        isInitializing: false,
        isAwaitingFirstFrame: false,
        castSessionState: infoResult.status == ResultStatus.unauthorized
            ? CastSessionState.disconnected
            : state.castSessionState,
        errorKind: _classifyErrorKind(infoResult.status),
        errorTechnicalMessage: infoResult.error?.technicalMessage,
      );
      return;
    }

    JellyfinPlaybackInfo playbackInfo = infoResult.data!;
    JellyfinPlaybackSource primarySource = _resolveSourceByIdOrPrimary(
      playbackInfo: playbackInfo,
      mediaSourceId: intent.mediaSourceId,
    );
    PlayerQualityPreset? resolvedQualityPreset = activeQualityPreset;

    // WHY: When carrying a session quality cap across an Up Next episode
    // transition, the next episode may have a lower native resolution/bitrate
    // than the previous episode. If the carried preset is no longer eligible,
    // reset to Auto (Original) and re-negotiate Direct Play cleanly.
    if (resolvedQualityPreset != null &&
        !PlayerQualityPresetCatalog.isPresetValidForSource(
          resolvedQualityPreset,
          primarySource,
        )) {
      unawaited(
        _stopPlaySessionBestEffort(
          session: session,
          itemId: targetItemId,
          mediaSourceId: primarySource.mediaSourceId,
          playSessionId: playbackInfo.playSessionId,
          positionTicks: startTimeTicks,
        ),
      );
      resolvedQualityPreset = null;
      final ObjectResult<JellyfinPlaybackInfo> autoResult =
          await _playbackService.getPlaybackInfo(
            GetJellyfinPlaybackInfoRequest(
              serverUrl: session.serverUrl!,
              userId: session.userId!,
              deviceId: session.deviceId!,
              accessToken: session.accessToken!,
              itemId: targetItemId,
              startTimeTicks: startTimeTicks,
              mediaSourceId: intent.mediaSourceId,
              forceTranscoding: forceTranscoding,
              profileTarget: _activeProfileTarget,
            ),
          );
      if (_isDisposed || loadGeneration != _loadGeneration) {
        return;
      }
      if (autoResult.isSuccess && autoResult.data?.primarySource != null) {
        playbackInfo = autoResult.data!;
        primarySource = _resolveSourceByIdOrPrimary(
          playbackInfo: playbackInfo,
          mediaSourceId: intent.mediaSourceId,
        );
      }
    }

    final int? resolvedAudioIndex =
        PlayerTrackContinuityResolver.resolveAudioStreamIndex(
          source: primarySource,
          preferredAudioLanguageCode: _preferredAudioLanguageCode,
        );
    final int? resolvedSubtitleIndex =
        PlayerTrackContinuityResolver.resolveSubtitleStreamIndex(
          source: primarySource,
          preferredSubtitleLanguageCode: _preferredSubtitleLanguageCode,
          explicitlyDisabledSubtitles: _explicitlyDisabledSubtitles,
        );

    state = state.copyWith(
      playbackInfo: playbackInfo,
      activeSource: primarySource,
      selectedQualityPreset: resolvedQualityPreset,
      clearSelectedQualityPreset: resolvedQualityPreset == null,
      activeAudioStreamIndex: resolvedAudioIndex,
      activeSubtitleStreamIndex: resolvedSubtitleIndex,
      clearActiveSubtitleStreamIndex: resolvedSubtitleIndex == null,
    );

    final Duration startPosition = Duration(
      microseconds: startTimeTicks ~/ JellyfinMediaSegment.ticksPerMicrosecond,
    );
    _livePosition = startPosition;
    _liveBufferedPosition = Duration.zero;
    _syncTimelineProgress(force: true);
    final SubtitleAppearancePreferences subtitlePreferences = ref.read(
      playerSubtitlePreferencesProvider,
    );
    final List<PlayerExternalSubtitleSource> externalSubtitles =
        <PlayerExternalSubtitleSource>[
          for (final JellyfinMediaStreamTrack track
              in primarySource.subtitleTracks)
            if (track.isExternal && track.externalDeliveryUrl != null)
              PlayerExternalSubtitleSource(
                id: '${track.index}',
                url: track.externalDeliveryUrl!,
                title: track.displayTitle,
                languageCode: track.languageCode,
                isTextSubtitle: track.isTextSubtitle,
              ),
        ];

    final ActionResult openResult = state.isCasting
        ? await _loadSourceOnCastReceiver(
            intent: intent,
            source: primarySource,
            startPosition: startPosition,
            autoPlay: true,
            activeSubtitleStreamIndex: resolvedSubtitleIndex,
          )
        : await _engine.openMedia(
            OpenPlayerMediaRequest(
              streamUrl: primarySource.resolvedStreamUrl,
              startPosition: startPosition,
              externalSubtitles: externalSubtitles,
              initialPlaybackSpeed: state.playbackSpeed,
              initialVideoFit: state.videoFitMode,
              initialSubtitleStyle: subtitlePreferences.toRenderStyle(),
            ),
          );

    if (_isDisposed || loadGeneration != _loadGeneration) {
      return;
    }

    if (openResult.isFailure) {
      if (state.isCasting) {
        if (PlayerVpnCastRelayNoticeMapper.isVpnCastRelayErrorCode(
          openResult.error?.code,
        )) {
          await _recoverFailedCastLoadToLocal(
            resumePosition: startPosition,
            autoPlay: true,
            noticeKind: PlayerVpnCastRelayNoticeMapper.mapError(
              openResult.error,
            ),
          );
          return;
        }
        state = state.copyWith(
          isInitializing: false,
          isAwaitingFirstFrame: false,
          isAwaitingVideoLoad: false,
        );
        _showTransientNotice(PlayerTransientNoticeKind.castMediaLoadFailed);
        return;
      }
      await _attemptAutomaticHlsFallbackOrFail(
        failureMessage: openResult.error?.technicalMessage,
      );
      return;
    }

    // WHY: Checking `_engine.currentState.hasRenderedFirstFrame` synchronously
    // right after `openMedia` handles fast or stubbed engines that already
    // signalled first-frame readiness before `openMedia` returned, while real
    // decoders keep `isAwaitingFirstFrame` true until their first frame paints.
    final bool hasRenderedFirstFrameSynchronously =
        state.isCasting || _engine.currentState.hasRenderedFirstFrame;
    state = state.copyWith(
      isInitializing: false,
      isAwaitingFirstFrame: hasRenderedFirstFrameSynchronously
          ? false
          : state.isAwaitingFirstFrame,
    );
    _resetHudAutoHideTimer();
    if (!state.isCasting) {
      await _applyInitialTracksToEngineIfReady();
    }

    if (_isDisposed || loadGeneration != _loadGeneration) {
      return;
    }

    // Fetch MediaSegments respecting `player.feature.skip_segments`, and fetch
    // adjacent episodes unconditionally for TV series so manual Previous/Next
    // HUD buttons work even when `player.feature.autoplay_next_episode` is OFF
    // (that flag gates only the automatic Up Next countdown).
    final PlayerFeatureFlagsState flags = ref.read(playerFeatureFlagsProvider);
    if (flags.isSkipSegmentsEnabled) {
      unawaited(
        _fetchMediaSegments(
          session: session,
          itemId: targetItemId,
          loadGeneration: loadGeneration,
        ),
      );
    }
    if (intent.isSeries) {
      unawaited(
        _fetchAdjacentEpisodes(
          session: session,
          intent: intent,
          loadGeneration: loadGeneration,
        ),
      );
    }
  }

  Future<void> _renegotiateHlsForTrackSwitch({
    required int? audioStreamIndex,
    required int? subtitleStreamIndex,
    required JellyfinPlaybackProgressEvent eventName,
  }) async {
    final PlayerJellyfinSessionState session = _cachedSession;
    if (!session.hasCompleteCredentials || _isRenegotiatingStream) {
      return;
    }
    _isRenegotiatingStream = true;
    final int loadGeneration = ++_loadGeneration;
    final Duration currentPosition = _resolveEffectivePosition(state);
    final int currentTicks =
        currentPosition.inMicroseconds *
        JellyfinMediaSegment.ticksPerMicrosecond;
    final String? previousPlaySessionId = state.playbackInfo?.playSessionId;
    final String? previousMediaSourceId = state.activeSource?.mediaSourceId;
    final String activeItemId = _resolveActiveItemId(state.activeIntent);

    try {
      final PlayerQualityPreset? activeQualityPreset =
          state.selectedQualityPreset;
      final ObjectResult<JellyfinPlaybackInfo> result = await _playbackService
          .getPlaybackInfo(
            GetJellyfinPlaybackInfoRequest(
              serverUrl: session.serverUrl!,
              userId: session.userId!,
              deviceId: session.deviceId!,
              accessToken: session.accessToken!,
              itemId: activeItemId,
              startTimeTicks: currentTicks,
              audioStreamIndex: audioStreamIndex,
              subtitleStreamIndex: subtitleStreamIndex,
              mediaSourceId: previousMediaSourceId,
              maxStreamingBitrate: activeQualityPreset?.bitrateBps,
              maxVideoHeight: activeQualityPreset?.maxHeight,
              forceTranscoding: true,
              profileTarget: _activeProfileTarget,
            ),
          );
      if (_isDisposed ||
          loadGeneration != _loadGeneration ||
          result.isFailure ||
          result.data?.primarySource == null) {
        return;
      }
      final JellyfinPlaybackInfo updatedInfo = result.data!;
      final JellyfinPlaybackSource updatedSource = updatedInfo.primarySource!;

      // Best-effort stop the previous transcoding session if Jellyfin issued a
      // new PlaySessionId so orphaned server transcodes are cleaned up.
      if (previousPlaySessionId != null &&
          previousPlaySessionId.isNotEmpty &&
          previousPlaySessionId != updatedInfo.playSessionId &&
          previousMediaSourceId != null) {
        unawaited(
          _playbackService.reportPlaybackStopped(
            ReportJellyfinPlaybackStoppedRequest(
              serverUrl: session.serverUrl!,
              userId: session.userId!,
              deviceId: session.deviceId!,
              accessToken: session.accessToken!,
              itemId: activeItemId,
              mediaSourceId: previousMediaSourceId,
              playSessionId: previousPlaySessionId,
              positionTicks: currentTicks,
            ),
          ),
        );
      }

      state = state.copyWith(
        playbackInfo: updatedInfo,
        activeSource: updatedSource,
        isAwaitingVideoLoad: true,
      );

      if (state.isCasting) {
        await _loadSourceOnCastReceiver(
          intent: state.activeIntent,
          source: updatedSource,
          startPosition: currentPosition,
          autoPlay: state.effectiveIsPlaying,
          activeSubtitleStreamIndex: subtitleStreamIndex == -1
              ? null
              : subtitleStreamIndex,
        );
      } else {
        final SubtitleAppearancePreferences subtitlePreferences = ref.read(
          playerSubtitlePreferencesProvider,
        );
        final List<PlayerExternalSubtitleSource> externalSubtitles =
            <PlayerExternalSubtitleSource>[
              for (final JellyfinMediaStreamTrack track
                  in updatedSource.subtitleTracks)
                if (track.isExternal && track.externalDeliveryUrl != null)
                  PlayerExternalSubtitleSource(
                    id: '${track.index}',
                    url: track.externalDeliveryUrl!,
                    title: track.displayTitle,
                    languageCode: track.languageCode,
                    isTextSubtitle: track.isTextSubtitle,
                  ),
            ];
        await _engine.openMedia(
          OpenPlayerMediaRequest(
            streamUrl: updatedSource.resolvedStreamUrl,
            startPosition: currentPosition,
            externalSubtitles: externalSubtitles,
            initialPlaybackSpeed: state.playbackSpeed,
            initialVideoFit: state.videoFitMode,
            initialSubtitleStyle: subtitlePreferences.toRenderStyle(),
          ),
        );
      }
      if (_isDisposed || loadGeneration != _loadGeneration) {
        return;
      }
      unawaited(
        _reportProgress(
          eventName: eventName,
          overridePosition: currentPosition,
        ),
      );
    } finally {
      _isRenegotiatingStream = false;
    }
  }

  /// Unified, generation-guarded stream switcher handling both dynamic
  /// transcoding quality selection and physical `MediaSource` version swaps.
  ///
  /// ### WHY Every Step Matters
  /// 1. **Monotonic generation counter**: Rapidly tapping multiple quality
  ///    presets or versions increments `_loadGeneration` so superseded async
  ///    `PlaybackInfo` / `openMedia` responses are discarded cleanly (and any
  ///    superseded server `PlaySessionId` is stopped best-effort).
  /// 2. **Sticky working rollback snapshot**: `_pendingSwitchRollbackSnapshot`
  ///    captures the last known *working* stream before the first switch in a
  ///    rapid sequence so rollback always restores a verified stream, timestamp,
  ///    and play/pause state.
  /// 3. **Explicit previous-session stop**: Reporting `Sessions/Playing/Stopped`
  ///    before negotiating the replacement stream prevents Jellyfin from
  ///    orphaning active FFmpeg transcode jobs when `PlaySessionId` rotates.
  /// 4. **Duration clamping & preset validation**: Switching to a shorter cut
  ///    clamps `targetPosition` to the new source's `runTimeTicks`; switching to
  ///    a lower-tier version resets an ineligible quality preset to
  ///    `Auto (Original)` and notifies the user.
  /// 5. **Resilient rollback**: HTTP `403`, `5xx`, offline timeouts, or engine
  ///    open failures stop any newly issued session, roll back to the snapshot,
  ///    and show a localized transient notice (whereas HTTP `401` escalates to
  ///    `PlayerSessionErrorKind.sessionExpired`).
  Future<void> _switchStream({
    required String? targetMediaSourceId,
    required PlayerQualityPreset? targetQualityPreset,
    required bool isVersionSwitch,
  }) async {
    final PlayerJellyfinSessionState session = _cachedSession;
    final JellyfinPlaybackInfo? currentPlaybackInfo = state.playbackInfo;
    final JellyfinPlaybackSource? currentSource = state.activeSource;
    if (!session.hasCompleteCredentials ||
        currentPlaybackInfo == null ||
        currentSource == null) {
      return;
    }

    final int switchGeneration = ++_loadGeneration;
    _flushPendingDebouncedSeekProgress();
    final PlayerSessionSwitchSnapshot snapshot =
        _pendingSwitchRollbackSnapshot ??
        PlayerSessionSwitchSnapshot(
          position: _resolveEffectivePosition(state),
          wasPlaying: state.isPlaying,
          playbackInfo: currentPlaybackInfo,
          activeSource: currentSource,
          selectedQualityPreset: state.selectedQualityPreset,
          activeAudioStreamIndex: state.activeAudioStreamIndex,
          activeSubtitleStreamIndex: state.activeSubtitleStreamIndex,
          preferredAudioLanguageCode: _preferredAudioLanguageCode,
          preferredSubtitleLanguageCode: _preferredSubtitleLanguageCode,
          explicitlyDisabledSubtitles: _explicitlyDisabledSubtitles,
        );
    _pendingSwitchRollbackSnapshot = snapshot;

    state = state.copyWith(
      isSwitchingStream: true,
      isAwaitingVideoLoad: true,
      clearTransientNoticeKind: true,
      clearError: true,
    );

    final String activeItemId = _resolveActiveItemId(state.activeIntent);
    final Duration targetPosition = _clampPositionForTargetSource(
      position: snapshot.position,
      playbackInfo: currentPlaybackInfo,
      targetMediaSourceId: targetMediaSourceId,
    );
    final int targetTicks = _toJellyfinTicks(targetPosition);

    // Stop the previous server session best-effort before negotiating the
    // replacement stream so Jellyfin cleans up active FFmpeg transcodes.
    await _stopPlaySessionBestEffort(
      session: session,
      itemId: activeItemId,
      mediaSourceId: currentSource.mediaSourceId,
      playSessionId: currentPlaybackInfo.playSessionId,
      positionTicks: _toJellyfinTicks(snapshot.position),
    );
    if (_isDisposed || switchGeneration != _loadGeneration) {
      return;
    }

    final ObjectResult<JellyfinPlaybackInfo> infoResult = await _playbackService
        .getPlaybackInfo(
          GetJellyfinPlaybackInfoRequest(
            serverUrl: session.serverUrl!,
            userId: session.userId!,
            deviceId: session.deviceId!,
            accessToken: session.accessToken!,
            itemId: activeItemId,
            startTimeTicks: targetTicks,
            audioStreamIndex: isVersionSwitch
                ? null
                : snapshot.activeAudioStreamIndex,
            subtitleStreamIndex: isVersionSwitch
                ? null
                : (snapshot.activeSubtitleStreamIndex ?? -1),
            mediaSourceId: targetMediaSourceId,
            maxStreamingBitrate: targetQualityPreset?.bitrateBps,
            maxVideoHeight: targetQualityPreset?.maxHeight,
            forceTranscoding: targetQualityPreset != null,
            profileTarget: _activeProfileTarget,
          ),
        );

    if (_isDisposed) {
      return;
    }
    if (switchGeneration != _loadGeneration) {
      final JellyfinPlaybackInfo? supersededInfo = infoResult.data;
      final JellyfinPlaybackSource? supersededSource =
          supersededInfo?.primarySource;
      if (supersededInfo != null && supersededSource != null) {
        unawaited(
          _stopPlaySessionBestEffort(
            session: session,
            itemId: activeItemId,
            mediaSourceId: supersededSource.mediaSourceId,
            playSessionId: supersededInfo.playSessionId,
            positionTicks: targetTicks,
          ),
        );
      }
      return;
    }

    if (infoResult.isFailure || infoResult.data?.primarySource == null) {
      final bool isForbidden =
          infoResult.error?.code ==
          OpenfinErrorCodes.jellyfinInsufficientPermissions;
      if (!isForbidden && infoResult.status == ResultStatus.unauthorized) {
        _pendingSwitchRollbackSnapshot = null;
        if (state.isCasting || state.isCastConnecting) {
          await _stopVpnRelayAndForegroundKeeper(reason: 'session_expired');
          _isIntentionalCastDisconnect = true;
          await _castService.disconnect(const DisconnectCastSessionRequest());
          if (_isDisposed) {
            return;
          }
        }
        state = state.copyWith(
          isSwitchingStream: false,
          castSessionState: CastSessionState.disconnected,
          errorKind: PlayerSessionErrorKind.sessionExpired,
          errorTechnicalMessage: infoResult.error?.technicalMessage,
        );
        return;
      }
      final PlayerTransientNoticeKind noticeKind = isForbidden
          ? PlayerTransientNoticeKind.transcodingNotPermittedRolledBack
          : (isVersionSwitch
                ? PlayerTransientNoticeKind.versionSwitchFailedRolledBack
                : PlayerTransientNoticeKind.qualitySwitchFailedRolledBack);
      await _rollbackToSnapshot(
        snapshot: snapshot,
        noticeKind: noticeKind,
        switchGeneration: switchGeneration,
      );
      return;
    }

    JellyfinPlaybackInfo updatedInfo = infoResult.data!;
    JellyfinPlaybackSource updatedSource = _resolveSourceByIdOrPrimary(
      playbackInfo: updatedInfo,
      mediaSourceId: targetMediaSourceId,
    );
    PlayerQualityPreset? effectivePreset = targetQualityPreset;
    bool didResetQualityToAuto = false;

    if (isVersionSwitch &&
        effectivePreset != null &&
        !PlayerQualityPresetCatalog.isPresetValidForSource(
          effectivePreset,
          updatedSource,
        )) {
      await _stopPlaySessionBestEffort(
        session: session,
        itemId: activeItemId,
        mediaSourceId: updatedSource.mediaSourceId,
        playSessionId: updatedInfo.playSessionId,
        positionTicks: targetTicks,
      );
      if (_isDisposed || switchGeneration != _loadGeneration) {
        return;
      }
      final ObjectResult<JellyfinPlaybackInfo> autoInfoResult =
          await _playbackService.getPlaybackInfo(
            GetJellyfinPlaybackInfoRequest(
              serverUrl: session.serverUrl!,
              userId: session.userId!,
              deviceId: session.deviceId!,
              accessToken: session.accessToken!,
              itemId: activeItemId,
              startTimeTicks: targetTicks,
              mediaSourceId: targetMediaSourceId,
              profileTarget: _activeProfileTarget,
            ),
          );
      if (_isDisposed || switchGeneration != _loadGeneration) {
        return;
      }
      if (autoInfoResult.isFailure ||
          autoInfoResult.data?.primarySource == null) {
        final bool isAutoForbidden =
            autoInfoResult.error?.code ==
            OpenfinErrorCodes.jellyfinInsufficientPermissions;
        if (!isAutoForbidden &&
            autoInfoResult.status == ResultStatus.unauthorized) {
          _pendingSwitchRollbackSnapshot = null;
          state = state.copyWith(
            isSwitchingStream: false,
            errorKind: PlayerSessionErrorKind.sessionExpired,
            errorTechnicalMessage: autoInfoResult.error?.technicalMessage,
          );
          return;
        }
        await _rollbackToSnapshot(
          snapshot: snapshot,
          noticeKind: PlayerTransientNoticeKind.versionSwitchFailedRolledBack,
          switchGeneration: switchGeneration,
        );
        return;
      }
      updatedInfo = autoInfoResult.data!;
      updatedSource = _resolveSourceByIdOrPrimary(
        playbackInfo: updatedInfo,
        mediaSourceId: targetMediaSourceId,
      );
      effectivePreset = null;
      didResetQualityToAuto = true;
    }

    final Duration clampedOpenPosition = _clampPositionToDurationTicks(
      position: targetPosition,
      runTimeTicks: updatedSource.runTimeTicks,
    );

    final int? resolvedAudioIndex =
        PlayerTrackContinuityResolver.resolveAudioStreamIndex(
          source: updatedSource,
          preferredAudioLanguageCode: snapshot.preferredAudioLanguageCode,
        );
    final int? resolvedSubtitleIndex =
        PlayerTrackContinuityResolver.resolveSubtitleStreamIndex(
          source: updatedSource,
          preferredSubtitleLanguageCode: snapshot.preferredSubtitleLanguageCode,
          explicitlyDisabledSubtitles: snapshot.explicitlyDisabledSubtitles,
        );

    final ActionResult openResult = state.isCasting
        ? await _loadSourceOnCastReceiver(
            intent: state.activeIntent,
            source: updatedSource,
            startPosition: clampedOpenPosition,
            autoPlay: snapshot.wasPlaying,
            activeSubtitleStreamIndex: resolvedSubtitleIndex,
          )
        : await _openSourceInEngine(
            source: updatedSource,
            startPosition: clampedOpenPosition,
            autoPlay: snapshot.wasPlaying,
          );

    if (_isDisposed) {
      return;
    }
    if (switchGeneration != _loadGeneration) {
      unawaited(
        _stopPlaySessionBestEffort(
          session: session,
          itemId: activeItemId,
          mediaSourceId: updatedSource.mediaSourceId,
          playSessionId: updatedInfo.playSessionId,
          positionTicks: _toJellyfinTicks(clampedOpenPosition),
        ),
      );
      return;
    }

    if (openResult.isFailure) {
      await _stopPlaySessionBestEffort(
        session: session,
        itemId: activeItemId,
        mediaSourceId: updatedSource.mediaSourceId,
        playSessionId: updatedInfo.playSessionId,
        positionTicks: _toJellyfinTicks(clampedOpenPosition),
      );
      await _rollbackToSnapshot(
        snapshot: snapshot,
        noticeKind: isVersionSwitch
            ? PlayerTransientNoticeKind.versionSwitchFailedRolledBack
            : PlayerTransientNoticeKind.qualitySwitchFailedRolledBack,
        switchGeneration: switchGeneration,
      );
      return;
    }

    _pendingSwitchRollbackSnapshot = null;
    _hasAppliedInitialTracks = false;
    _hasReportedStart = false;
    _hasReportedStop = false;
    _hasAttemptedHlsFallback = effectivePreset != null;

    state = state.copyWith(
      playbackInfo: updatedInfo,
      activeSource: updatedSource,
      selectedQualityPreset: effectivePreset,
      clearSelectedQualityPreset: effectivePreset == null,
      activeAudioStreamIndex: resolvedAudioIndex,
      activeSubtitleStreamIndex: resolvedSubtitleIndex,
      clearActiveSubtitleStreamIndex: resolvedSubtitleIndex == null,
      isSwitchingStream: false,
      clearError: true,
    );

    if (!state.isCasting) {
      await _applyInitialTracksToEngineIfReady();
    }
    if (_isDisposed || switchGeneration != _loadGeneration) {
      return;
    }

    if (didResetQualityToAuto) {
      _showTransientNotice(
        PlayerTransientNoticeKind.qualityResetToAutoForVersion,
      );
    }

    if (!snapshot.wasPlaying) {
      _hasReportedStart = true;
      unawaited(_reportPlaybackStart());
    }
  }

  Future<void> _rollbackToSnapshot({
    required PlayerSessionSwitchSnapshot snapshot,
    required PlayerTransientNoticeKind noticeKind,
    required int switchGeneration,
  }) async {
    final ActionResult rollbackOpen = state.isCasting
        ? await _loadSourceOnCastReceiver(
            intent: state.activeIntent,
            source: snapshot.activeSource,
            startPosition: snapshot.position,
            autoPlay: snapshot.wasPlaying,
            activeSubtitleStreamIndex: snapshot.activeSubtitleStreamIndex,
          )
        : await _openSourceInEngine(
            source: snapshot.activeSource,
            startPosition: snapshot.position,
            autoPlay: snapshot.wasPlaying,
          );
    if (_isDisposed || switchGeneration != _loadGeneration) {
      return;
    }

    _pendingSwitchRollbackSnapshot = null;
    _preferredAudioLanguageCode = snapshot.preferredAudioLanguageCode;
    _preferredSubtitleLanguageCode = snapshot.preferredSubtitleLanguageCode;
    _explicitlyDisabledSubtitles = snapshot.explicitlyDisabledSubtitles;

    if (rollbackOpen.isFailure) {
      state = state.copyWith(
        isSwitchingStream: false,
        errorKind: PlayerSessionErrorKind.playbackFailed,
        errorTechnicalMessage: rollbackOpen.error?.technicalMessage,
      );
      return;
    }

    _hasAppliedInitialTracks = false;
    state = state.copyWith(
      playbackInfo: snapshot.playbackInfo,
      activeSource: snapshot.activeSource,
      selectedQualityPreset: snapshot.selectedQualityPreset,
      clearSelectedQualityPreset: snapshot.selectedQualityPreset == null,
      activeAudioStreamIndex: snapshot.activeAudioStreamIndex,
      activeSubtitleStreamIndex: snapshot.activeSubtitleStreamIndex,
      clearActiveSubtitleStreamIndex:
          snapshot.activeSubtitleStreamIndex == null,
      isSwitchingStream: false,
      clearError: true,
    );
    if (!state.isCasting) {
      await _applyInitialTracksToEngineIfReady();
    }
    if (!_isDisposed && switchGeneration == _loadGeneration) {
      _showTransientNotice(noticeKind);
    }
  }

  Future<ActionResult> _openSourceInEngine({
    required JellyfinPlaybackSource source,
    required Duration startPosition,
    required bool autoPlay,
  }) {
    final SubtitleAppearancePreferences subtitlePreferences = ref.read(
      playerSubtitlePreferencesProvider,
    );
    final List<PlayerExternalSubtitleSource> externalSubtitles =
        <PlayerExternalSubtitleSource>[
          for (final JellyfinMediaStreamTrack track in source.subtitleTracks)
            if (track.isExternal && track.externalDeliveryUrl != null)
              PlayerExternalSubtitleSource(
                id: '${track.index}',
                url: track.externalDeliveryUrl!,
                title: track.displayTitle,
                languageCode: track.languageCode,
                isTextSubtitle: track.isTextSubtitle,
              ),
        ];
    return _engine.openMedia(
      OpenPlayerMediaRequest(
        streamUrl: source.resolvedStreamUrl,
        startPosition: startPosition,
        externalSubtitles: externalSubtitles,
        initialPlaybackSpeed: state.playbackSpeed,
        initialVideoFit: state.videoFitMode,
        initialSubtitleStyle: subtitlePreferences.toRenderStyle(),
        autoPlay: autoPlay,
      ),
    );
  }

  Future<void> _stopPlaySessionBestEffort({
    required PlayerJellyfinSessionState session,
    required String itemId,
    required String mediaSourceId,
    required String playSessionId,
    required int positionTicks,
  }) async {
    if (!session.hasCompleteCredentials || playSessionId.trim().isEmpty) {
      return;
    }
    try {
      await _playbackService.reportPlaybackStopped(
        ReportJellyfinPlaybackStoppedRequest(
          serverUrl: session.serverUrl!,
          userId: session.userId!,
          deviceId: session.deviceId!,
          accessToken: session.accessToken!,
          itemId: itemId,
          mediaSourceId: mediaSourceId,
          playSessionId: playSessionId,
          positionTicks: positionTicks,
        ),
      );
    } on Object {
      // Non-fatal: failing to stop a previous session must never block a
      // quality or version switch.
    }
  }

  void _showTransientNotice(PlayerTransientNoticeKind noticeKind) {
    _transientNoticeTimer?.cancel();
    state = state.copyWith(transientNoticeKind: noticeKind);
    _transientNoticeTimer = Timer(transientNoticeDuration, () {
      if (!_isDisposed) {
        state = state.copyWith(clearTransientNoticeKind: true);
      }
    });
  }

  JellyfinPlaybackSource _resolveSourceByIdOrPrimary({
    required JellyfinPlaybackInfo playbackInfo,
    required String? mediaSourceId,
  }) {
    final String? trimmedId = mediaSourceId?.trim();
    if (trimmedId != null && trimmedId.isNotEmpty) {
      for (final JellyfinPlaybackSource candidate in playbackInfo.sources) {
        if (candidate.mediaSourceId == trimmedId) {
          return candidate;
        }
      }
    }
    return playbackInfo.primarySource!;
  }

  Duration _clampPositionForTargetSource({
    required Duration position,
    required JellyfinPlaybackInfo playbackInfo,
    required String? targetMediaSourceId,
  }) {
    if (targetMediaSourceId == null) {
      return position;
    }
    for (final JellyfinPlaybackSource candidate in playbackInfo.sources) {
      if (candidate.mediaSourceId == targetMediaSourceId) {
        return _clampPositionToDurationTicks(
          position: position,
          runTimeTicks: candidate.runTimeTicks,
        );
      }
    }
    return position;
  }

  Duration _clampPositionToDurationTicks({
    required Duration position,
    required int? runTimeTicks,
  }) {
    if (position.isNegative) {
      return Duration.zero;
    }
    if (runTimeTicks == null || runTimeTicks <= 0) {
      return position;
    }
    final Duration maxDuration = Duration(
      microseconds: runTimeTicks ~/ JellyfinMediaSegment.ticksPerMicrosecond,
    );
    if (position > maxDuration) {
      return maxDuration;
    }
    return position;
  }

  Future<void> _attemptAutomaticHlsFallbackOrFail({
    String? failureMessage,
  }) async {
    if (_isDisposed || _isFallbackInProgress) {
      return;
    }
    final JellyfinPlaybackSource? activeSource = state.activeSource;
    final bool canFallbackToHls =
        !_hasAttemptedHlsFallback &&
        activeSource != null &&
        activeSource.resolvedPlayMethod != JellyfinPlaybackMethod.transcode;

    if (canFallbackToHls) {
      _isFallbackInProgress = true;
      _hasAttemptedHlsFallback = true;
      try {
        await _loadIntent(state.activeIntent, forceTranscoding: true);
      } finally {
        _isFallbackInProgress = false;
      }
      return;
    }

    await _setWakelock(false);
    await _configureAutoPip(false);
    await _reportStoppedOnce();
    if (!_isDisposed) {
      state = state.copyWith(
        isInitializing: false,
        isAwaitingFirstFrame: false,
        errorKind: PlayerSessionErrorKind.playbackFailed,
        errorTechnicalMessage: failureMessage,
      );
    }
  }

  void _handleEngineState(PlayerEngineState engineState) {
    if (_isDisposed) {
      return;
    }

    // Always capture the freshest position and buffered range off-state so
    // seeks, progress sync, cast handoff, and timeline rendering stay accurate
    // even when Riverpod `state` is intentionally not mutated on steady ticks.
    _livePosition = engineState.position;
    _liveBufferedPosition = engineState.bufferedPosition;

    final bool isStructuralChange = _hasStructuralEngineStateChange(
      state.engineState,
      engineState,
    );

    // While actively casting, local engine emissions must not overwrite remote
    // playback telemetry, skip segments, or Up Next triggers.
    if (state.isCasting) {
      if (isStructuralChange || state.isAwaitingFirstFrame) {
        state = state.copyWith(
          engineState: engineState,
          isAwaitingFirstFrame: false,
        );
      }
      return;
    }

    final bool wasPlaying = state.isPlaying;
    final bool isNowPlaying = engineState.isPlaying;
    final PlayerFeatureFlagsState flags = ref.read(playerFeatureFlagsProvider);

    final Duration effectiveDuration = engineState.duration > Duration.zero
        ? engineState.duration
        : state.effectiveDuration;

    // WHY: Quantize Skip Segment and Up Next checks to 1-second boundaries (or
    // structural state transitions) instead of scanning segment lists at
    // 15–30+ Hz on every sub-second `position` emission.
    final int currentSecond = engineState.position.inSeconds;
    final bool shouldEvaluateTimedOverlays =
        isStructuralChange || currentSecond != _lastEvaluatedSecond;

    final JellyfinMediaSegment? activeSkipSegment;
    final bool shouldShowUpNext;
    if (shouldEvaluateTimedOverlays) {
      _lastEvaluatedSecond = currentSecond;
      activeSkipSegment =
          PlayerActiveSegmentResolver.resolveActiveSkippableSegment(
            segments: state.mediaSegments,
            position: engineState.position,
            isSkipSegmentsEnabled: flags.isSkipSegmentsEnabled,
          );
      shouldShowUpNext = PlayerActiveSegmentResolver.shouldTriggerUpNext(
        segments: state.mediaSegments,
        position: engineState.position,
        duration: effectiveDuration,
        isCompleted: engineState.status == PlayerEngineStatus.completed,
        isAutoplayNextEnabled: flags.isAutoplayNextEnabled,
        hasNextEpisode: state.nextEpisode != null,
        isUpNextCancelled: state.isUpNextCancelled,
      );
    } else {
      activeSkipSegment = state.activeSkipSegment;
      shouldShowUpNext = false;
    }

    final bool isLocalStreamReady =
        engineState.isPlaying ||
        (engineState.duration > Duration.zero &&
            !engineState.isBuffering &&
            engineState.status != PlayerEngineStatus.loading) ||
        engineState.status == PlayerEngineStatus.error ||
        engineState.status == PlayerEngineStatus.completed;

    final bool wasAwaitingFirstFrame = state.isAwaitingFirstFrame;
    final bool isFirstFrameResolved =
        engineState.hasRenderedFirstFrame ||
        engineState.status == PlayerEngineStatus.error ||
        engineState.status == PlayerEngineStatus.completed;
    final bool nextAwaitingFirstFrame = isFirstFrameResolved
        ? false
        : state.isAwaitingFirstFrame;
    final bool nextIsInitializing =
        engineState.status == PlayerEngineStatus.loading &&
        state.isInitializing;
    final bool nextAwaitingVideoLoad = isLocalStreamReady
        ? false
        : state.isAwaitingVideoLoad;
    final bool didSkipSegmentChange =
        activeSkipSegment != state.activeSkipSegment;

    // WHY: Only mutate Riverpod `state` when structural playback state,
    // readiness, or timed overlay visibility actually changed. Pure
    // `position` / `bufferedPosition` ticks update `_livePosition` and
    // `_timelineProgressNotifier` exclusively so `PlayerPage` triggers 0
    // rebuilds/sec during steady playback.
    final bool shouldMutateState =
        isStructuralChange ||
        nextIsInitializing != state.isInitializing ||
        nextAwaitingFirstFrame != state.isAwaitingFirstFrame ||
        nextAwaitingVideoLoad != state.isAwaitingVideoLoad ||
        didSkipSegmentChange;

    if (shouldMutateState) {
      state = state.copyWith(
        engineState: engineState,
        isInitializing: nextIsInitializing,
        isAwaitingFirstFrame: nextAwaitingFirstFrame,
        isAwaitingVideoLoad: nextAwaitingVideoLoad,
        activeSkipSegment: activeSkipSegment,
        clearActiveSkipSegment: activeSkipSegment == null,
      );
    }

    // Push timeline scrubber updates only when the HUD is visible, unlocked,
    // and not in PiP (throttled on steady ticks, flushed on structural changes).
    _syncTimelineProgress(force: isStructuralChange);

    // WHY: Restart the 5-second HUD auto-hide countdown when the launch
    // backdrop dismisses (`true -> false`) so the HUD stays legible for its
    // full initial window after video playback becomes visible.
    if (wasAwaitingFirstFrame && !nextAwaitingFirstFrame) {
      _resetHudAutoHideTimer();
    }

    if (engineState.status == PlayerEngineStatus.error) {
      _stopProgressSyncTimer();
      unawaited(
        _attemptAutomaticHlsFallbackOrFail(
          failureMessage: engineState.error?.technicalMessage,
        ),
      );
      return;
    }

    if (isNowPlaying && !_hasReportedStart) {
      _hasReportedStart = true;
      unawaited(_reportPlaybackStart());
      _startProgressSyncTimer();
    }

    if (!_hasAppliedInitialTracks &&
        (engineState.audioTracks.isNotEmpty ||
            engineState.subtitleTracks.isNotEmpty)) {
      unawaited(_applyInitialTracksToEngineIfReady());
    }

    if (wasPlaying != isNowPlaying) {
      unawaited(_setWakelock(isNowPlaying));
      unawaited(_configureAutoPip(isNowPlaying));
      if (isNowPlaying) {
        if (_hasReportedStart) {
          _startProgressSyncTimer();
        }
      } else {
        // WHY: Pause the 30-second periodic Jellyfin heartbeat while playback
        // is paused so idle paused sessions do not fire background timers.
        _stopProgressSyncTimer();
      }
    }

    if (shouldShowUpNext && !state.isUpNextVisible) {
      _startUpNextCountdown();
    }

    if (engineState.status == PlayerEngineStatus.completed &&
        !shouldShowUpNext) {
      _stopProgressSyncTimer();
      unawaited(_setWakelock(false));
      unawaited(_configureAutoPip(false));
      unawaited(_reportStoppedOnce());
    }
  }

  void _handlePipModeChanged(bool isInPip) {
    if (_isDisposed) {
      return;
    }
    _isEnteringPip = false;
    if (isInPip) {
      _backgroundPauseGraceTimer?.cancel();
    }
    state = state.copyWith(
      isInPipMode: isInPip,
      isHudVisible: isInPip ? false : state.isHudVisible,
      clearActivePopover: isInPip,
    );
    if (!isInPip) {
      _syncTimelineProgress(force: true);
    }
  }

  Future<void> _fetchMediaSegments({
    required PlayerJellyfinSessionState session,
    required String itemId,
    required int loadGeneration,
  }) async {
    final CollectionResult<JellyfinMediaSegment> result = await _playbackService
        .getMediaSegments(
          GetJellyfinMediaSegmentsRequest(
            serverUrl: session.serverUrl!,
            userId: session.userId!,
            deviceId: session.deviceId!,
            accessToken: session.accessToken!,
            itemId: itemId,
          ),
        );
    if (!_isDisposed && loadGeneration == _loadGeneration && result.isSuccess) {
      _lastEvaluatedSecond = -1;
      final PlayerFeatureFlagsState flags = ref.read(
        playerFeatureFlagsProvider,
      );
      final JellyfinMediaSegment? activeSkipSegment =
          PlayerActiveSegmentResolver.resolveActiveSkippableSegment(
            segments: result.items,
            position: _resolveEffectivePosition(state),
            isSkipSegmentsEnabled: flags.isSkipSegmentsEnabled,
          );
      state = state.copyWith(
        mediaSegments: result.items,
        activeSkipSegment: activeSkipSegment,
        clearActiveSkipSegment: activeSkipSegment == null,
      );
    }
  }

  Future<void> _fetchAdjacentEpisodes({
    required PlayerJellyfinSessionState session,
    required MediaPlaybackIntent intent,
    required int loadGeneration,
  }) async {
    final ObjectResult<JellyfinAdjacentEpisodes> result = await _playbackService
        .getAdjacentEpisodes(
          GetJellyfinAdjacentEpisodesRequest(
            serverUrl: session.serverUrl!,
            userId: session.userId!,
            deviceId: session.deviceId!,
            accessToken: session.accessToken!,
            seriesId: intent.itemId,
            currentEpisodeId: _resolveActiveItemId(intent),
            currentSeasonNumber: intent.seasonNumber,
            currentEpisodeNumber: intent.episodeNumber,
          ),
        );
    if (!_isDisposed &&
        loadGeneration == _loadGeneration &&
        result.isSuccess &&
        result.data != null) {
      _lastEvaluatedSecond = -1;
      final JellyfinAdjacentEpisodes adjacent = result.data!;
      state = state.copyWith(
        previousEpisode: adjacent.previousEpisode,
        clearPreviousEpisode: adjacent.previousEpisode == null,
        nextEpisode: adjacent.nextEpisode,
        clearNextEpisode: adjacent.nextEpisode == null,
      );
    }
  }

  Future<void> _reportPlaybackStart() async {
    if (_isDisposed) {
      return;
    }
    final PlayerJellyfinSessionState session = _cachedSession;
    final JellyfinPlaybackInfo? playbackInfo = state.playbackInfo;
    final JellyfinPlaybackSource? activeSource = state.activeSource;
    if (!session.hasCompleteCredentials ||
        playbackInfo == null ||
        activeSource == null) {
      return;
    }
    await _playbackService.reportPlaybackStart(
      ReportJellyfinPlaybackStartRequest(
        serverUrl: session.serverUrl!,
        userId: session.userId!,
        deviceId: session.deviceId!,
        accessToken: session.accessToken!,
        itemId: _resolveActiveItemId(state.activeIntent),
        mediaSourceId: activeSource.mediaSourceId,
        playSessionId: playbackInfo.playSessionId,
        positionTicks: _toJellyfinTicks(_resolveEffectivePosition(state)),
        playMethod: activeSource.resolvedPlayMethod,
        audioStreamIndex: state.activeAudioStreamIndex,
        subtitleStreamIndex: state.activeSubtitleStreamIndex ?? -1,
        isPaused: !state.isPlaying,
      ),
    );
  }

  Future<void> _reportProgress({
    required JellyfinPlaybackProgressEvent eventName,
    bool? isPaused,
    Duration? overridePosition,
  }) async {
    if (_isDisposed) {
      return;
    }
    final PlayerJellyfinSessionState session = _cachedSession;
    final JellyfinPlaybackInfo? playbackInfo = state.playbackInfo;
    final JellyfinPlaybackSource? activeSource = state.activeSource;
    if (!session.hasCompleteCredentials ||
        playbackInfo == null ||
        activeSource == null) {
      return;
    }
    await _playbackService.reportPlaybackProgress(
      ReportJellyfinPlaybackProgressRequest(
        serverUrl: session.serverUrl!,
        userId: session.userId!,
        deviceId: session.deviceId!,
        accessToken: session.accessToken!,
        itemId: _resolveActiveItemId(state.activeIntent),
        mediaSourceId: activeSource.mediaSourceId,
        playSessionId: playbackInfo.playSessionId,
        positionTicks: _toJellyfinTicks(
          overridePosition ?? _resolveEffectivePosition(state),
        ),
        playMethod: activeSource.resolvedPlayMethod,
        eventName: eventName,
        audioStreamIndex: state.activeAudioStreamIndex,
        subtitleStreamIndex: state.activeSubtitleStreamIndex ?? -1,
        isPaused: isPaused ?? !state.isPlaying,
      ),
    );
  }

  Future<void> _reportStoppedOnce() async {
    if (_hasReportedStop || !_hasReportedStart) {
      return;
    }
    _hasReportedStop = true;
    final PlayerJellyfinSessionState session = _isDisposed
        ? _cachedSession
        : ref.read(playerJellyfinSessionProvider);
    final PlayerSessionViewState snapshot = _isDisposed ? _latestState : state;
    final JellyfinPlaybackInfo? playbackInfo = snapshot.playbackInfo;
    final JellyfinPlaybackSource? activeSource = snapshot.activeSource;
    if (!session.hasCompleteCredentials ||
        playbackInfo == null ||
        activeSource == null) {
      return;
    }
    await _playbackService.reportPlaybackStopped(
      ReportJellyfinPlaybackStoppedRequest(
        serverUrl: session.serverUrl!,
        userId: session.userId!,
        deviceId: session.deviceId!,
        accessToken: session.accessToken!,
        itemId: _resolveActiveItemId(snapshot.activeIntent),
        mediaSourceId: activeSource.mediaSourceId,
        playSessionId: playbackInfo.playSessionId,
        positionTicks: _toJellyfinTicks(_resolveEffectivePosition(snapshot)),
      ),
    );
  }

  void _startProgressSyncTimer() {
    _progressSyncTimer?.cancel();
    _progressSyncTimer = Timer.periodic(progressSyncInterval, (_) {
      if (!_isDisposed && state.isPlaying) {
        unawaited(
          _reportProgress(eventName: JellyfinPlaybackProgressEvent.timeUpdate),
        );
      }
    });
  }

  void _stopProgressSyncTimer() {
    _progressSyncTimer?.cancel();
    _progressSyncTimer = null;
  }

  Duration _resolveEffectivePosition(PlayerSessionViewState snapshot) {
    if (snapshot.scrubPreviewPosition != null) {
      return snapshot.scrubPreviewPosition!;
    }
    if (snapshot.isCasting) {
      return _liveCastPosition ?? snapshot.castSessionState.position;
    }
    return _livePosition;
  }

  bool _hasStructuralEngineStateChange(
    PlayerEngineState? previous,
    PlayerEngineState next,
  ) {
    if (previous == null) {
      return true;
    }
    if (previous.status != next.status ||
        previous.duration != next.duration ||
        previous.playbackSpeed != next.playbackSpeed ||
        previous.videoFitMode != next.videoFitMode ||
        previous.videoWidth != next.videoWidth ||
        previous.videoHeight != next.videoHeight ||
        previous.activeAudioTrackId != next.activeAudioTrackId ||
        previous.activeSubtitleTrackId != next.activeSubtitleTrackId ||
        previous.isActiveSubtitleText != next.isActiveSubtitleText ||
        previous.hasRenderedFirstFrame != next.hasRenderedFirstFrame ||
        previous.error != next.error ||
        previous.audioTracks.length != next.audioTracks.length ||
        previous.subtitleTracks.length != next.subtitleTracks.length) {
      return true;
    }
    for (int index = 0; index < next.audioTracks.length; index += 1) {
      if (previous.audioTracks[index] != next.audioTracks[index]) {
        return true;
      }
    }
    for (int index = 0; index < next.subtitleTracks.length; index += 1) {
      if (previous.subtitleTracks[index] != next.subtitleTracks[index]) {
        return true;
      }
    }
    return false;
  }

  void _syncTimelineProgress({bool force = false}) {
    if (_isDisposed) {
      return;
    }
    // WHY: When the HUD is auto-hidden, controls are locked, or PiP is active,
    // no timeline scrubber is mounted — emit 0 timeline notifications.
    final bool isTimelineVisible =
        state.isHudVisible && !state.isControlsLocked && !state.isInPipMode;
    if (!isTimelineVisible) {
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
    final Duration position = _resolveEffectivePosition(state);
    final Duration duration = state.effectiveDuration;
    final Duration buffered = state.isCasting
        ? (_liveCastPosition ?? state.castSessionState.position)
        : _liveBufferedPosition;
    final double progressFraction = duration.inMilliseconds > 0
        ? (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;
    final double bufferedFraction = duration.inMilliseconds > 0
        ? (buffered.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0)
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

  void _scheduleDebouncedSeekProgressReport(Duration targetPosition) {
    _pendingDebouncedSeekPosition = targetPosition;
    _seekProgressDebounceTimer?.cancel();
    _seekProgressDebounceTimer = Timer(
      doubleTapSeekProgressDebounceDuration,
      () {
        _seekProgressDebounceTimer = null;
        final Duration? pendingPosition = _pendingDebouncedSeekPosition;
        _pendingDebouncedSeekPosition = null;
        if (!_isDisposed && pendingPosition != null) {
          unawaited(
            _reportProgress(
              eventName: JellyfinPlaybackProgressEvent.seek,
              overridePosition: pendingPosition,
            ),
          );
        }
      },
    );
  }

  void _cancelPendingDebouncedSeekProgress() {
    _seekProgressDebounceTimer?.cancel();
    _seekProgressDebounceTimer = null;
    _pendingDebouncedSeekPosition = null;
  }

  void _flushPendingDebouncedSeekProgress() {
    _seekProgressDebounceTimer?.cancel();
    _seekProgressDebounceTimer = null;
    final Duration? pendingPosition = _pendingDebouncedSeekPosition;
    _pendingDebouncedSeekPosition = null;
    if (!_isDisposed && pendingPosition != null) {
      unawaited(
        _reportProgress(
          eventName: JellyfinPlaybackProgressEvent.seek,
          overridePosition: pendingPosition,
        ),
      );
    }
  }

  void _startUpNextCountdown() {
    _upNextCountdownTimer?.cancel();
    state = state.copyWith(
      isUpNextVisible: true,
      upNextCountdownSeconds: defaultUpNextCountdownSeconds,
    );
    _upNextCountdownTimer = Timer.periodic(const Duration(seconds: 1), (
      Timer timer,
    ) {
      if (_isDisposed || !state.isUpNextVisible || state.isUpNextCancelled) {
        timer.cancel();
        return;
      }
      final int nextRemaining = state.upNextCountdownSeconds - 1;
      if (nextRemaining <= 0) {
        timer.cancel();
        unawaited(playNextEpisodeNow());
      } else {
        state = state.copyWith(upNextCountdownSeconds: nextRemaining);
      }
    });
  }

  void _resetHudAutoHideTimer() {
    _hudAutoHideTimer?.cancel();
    if (state.isControlsLocked ||
        state.isScrubbing ||
        state.activePopover != null ||
        state.isCastPickerOpen) {
      return;
    }
    _hudAutoHideTimer = Timer(hudAutoHideDelay, () {
      if (!_isDisposed &&
          !state.isScrubbing &&
          state.activePopover == null &&
          !state.isCastPickerOpen &&
          !state.isControlsLocked) {
        state = state.copyWith(isHudVisible: false);
      }
    });
  }

  void _scheduleUnlockHintHide() {
    _unlockHintTimer?.cancel();
    _unlockHintTimer = Timer(unlockHintDuration, () {
      if (!_isDisposed && state.isControlsLocked) {
        state = state.copyWith(isUnlockHintVisible: false);
      }
    });
  }

  Future<void> _setWakelock(bool isEnabled) async {
    await _deviceControls.setWakelock(
      SetPlayerWakelockRequest(isEnabled: isEnabled),
    );
  }

  Future<void> _configureAutoPip(bool isEnabled) async {
    final PlayerSessionViewState snapshot = _isDisposed ? _latestState : state;
    if (!snapshot.isPipSupported) {
      return;
    }
    final int width = snapshot.engineState?.videoWidth ?? 16;
    final int height = snapshot.engineState?.videoHeight ?? 9;
    await _deviceControls.configureAutoPictureInPicture(
      ConfigurePlayerAutoPipRequest(
        isEnabled: isEnabled,
        aspectRatioNumerator: width,
        aspectRatioDenominator: height,
      ),
    );
  }

  void _cancelAllTimers() {
    _hudAutoHideTimer?.cancel();
    _stopProgressSyncTimer();
    _unlockHintTimer?.cancel();
    _seekFeedbackTimer?.cancel();
    _seekProgressDebounceTimer?.cancel();
    _seekProgressDebounceTimer = null;
    _gestureFeedbackTimer?.cancel();
    _zoomFeedbackTimer?.cancel();
    _upNextCountdownTimer?.cancel();
    _backgroundPauseGraceTimer?.cancel();
    _transientNoticeTimer?.cancel();
  }

  void _cleanupResources() {
    _flushPendingDebouncedSeekProgress();
    _isDisposed = true;
    _cancelAllTimers();
    unawaited(_engineSubscription?.cancel());
    unawaited(_pipSubscription?.cancel());
    unawaited(_castSessionSubscription?.cancel());
    unawaited(_castDevicesSubscription?.cancel());
    unawaited(_vpnCastRelaySubscription?.cancel());
    unawaited(_foregroundDisconnectSubscription?.cancel());
    _foregroundDisconnectSubscription = null;
    if (_latestState.isVpnCastRelayActive ||
        _vpnCastRelayService.currentSession != null) {
      _isIntentionalRelayStop = true;
      unawaited(
        _vpnCastRelayService.stopRelay(
          const StopVpnCastRelayRequest(reason: 'player_disposed'),
        ),
      );
    }
    if (_hasActiveForegroundKeeper) {
      _hasActiveForegroundKeeper = false;
      unawaited(
        _vpnCastForegroundKeeperService.stopForegroundRelay(
          const StopVpnCastForegroundRequest(reason: 'player_disposed'),
        ),
      );
    }
    // WHY: Only invoke native Cast `stopDiscovery` when discovery was actually
    // started so closing a local playback session never wakes up the lazy Cast
    // platform channel unnecessarily.
    if (_hasActiveCastDiscovery ||
        _latestState.isCastPickerOpen ||
        _latestState.isCastScanning) {
      _hasActiveCastDiscovery = false;
      unawaited(_castService.stopDiscovery(const StopCastDiscoveryRequest()));
    }
    unawaited(_setWakelock(false));
    unawaited(_configureAutoPip(false));
    unawaited(
      _deviceControls.restoreSystemBrightness(
        const RestorePlayerBrightnessRequest(),
      ),
    );
    unawaited(_reportStoppedOnce());
    unawaited(_engine.disposeEngine(const PlayerPlaybackCommandRequest()));
    _timelineProgressNotifier.dispose();
  }

  String _resolveActiveItemId(MediaPlaybackIntent intent) {
    final String? episodeId = intent.episodeId?.trim();
    if (intent.isSeries && episodeId != null && episodeId.isNotEmpty) {
      return episodeId;
    }
    return intent.itemId;
  }

  int _toJellyfinTicks(Duration position) {
    if (position.isNegative) {
      return 0;
    }
    return position.inMicroseconds * JellyfinMediaSegment.ticksPerMicrosecond;
  }

  PlayerSessionErrorKind _classifyErrorKind(ResultStatus status) {
    if (status == ResultStatus.unauthorized) {
      return PlayerSessionErrorKind.sessionExpired;
    }
    if (status == ResultStatus.offline) {
      return PlayerSessionErrorKind.networkUnavailable;
    }
    return PlayerSessionErrorKind.playbackFailed;
  }

  JellyfinMediaStreamTrack? _findTrackByIndex(
    List<JellyfinMediaStreamTrack> tracks,
    int streamIndex,
  ) {
    for (final JellyfinMediaStreamTrack track in tracks) {
      if (track.index == streamIndex) {
        return track;
      }
    }
    return null;
  }

  String? _resolveEngineAudioTrackId({
    required JellyfinPlaybackSource source,
    required int jellyfinStreamIndex,
  }) {
    final List<PlayerEngineTrack> engineTracks =
        (state.engineState?.audioTracks ?? const <PlayerEngineTrack>[])
            .where((PlayerEngineTrack track) => !track.isExternal)
            .toList();
    if (engineTracks.isEmpty) {
      return null;
    }
    final List<JellyfinMediaStreamTrack> embeddedAudio = source.audioTracks
        .where((track) => !track.isExternal)
        .toList();
    final int positionInJellyfinList = embeddedAudio.indexWhere(
      (track) => track.index == jellyfinStreamIndex,
    );
    if (positionInJellyfinList >= 0 &&
        positionInJellyfinList < engineTracks.length) {
      return engineTracks[positionInJellyfinList].id;
    }
    final JellyfinMediaStreamTrack? targetTrack = _findTrackByIndex(
      source.audioTracks,
      jellyfinStreamIndex,
    );
    final String? targetLang = targetTrack?.languageCode?.trim().toLowerCase();
    if (targetLang != null && targetLang.isNotEmpty) {
      for (final PlayerEngineTrack candidate in engineTracks) {
        if (candidate.languageCode?.trim().toLowerCase() == targetLang) {
          return candidate.id;
        }
      }
    }
    return null;
  }

  String? _resolveEngineSubtitleTrackId({
    required JellyfinPlaybackSource source,
    required int jellyfinStreamIndex,
  }) {
    final List<PlayerEngineTrack> engineTracks =
        (state.engineState?.subtitleTracks ?? const <PlayerEngineTrack>[])
            .where((PlayerEngineTrack track) => !track.isExternal)
            .toList();
    if (engineTracks.isEmpty) {
      return null;
    }
    final List<JellyfinMediaStreamTrack> embeddedSubtitles = source
        .subtitleTracks
        .where((track) => !track.isExternal)
        .toList();
    final int positionInEmbedded = embeddedSubtitles.indexWhere(
      (track) => track.index == jellyfinStreamIndex,
    );
    if (positionInEmbedded >= 0 && positionInEmbedded < engineTracks.length) {
      return engineTracks[positionInEmbedded].id;
    }
    final JellyfinMediaStreamTrack? targetTrack = _findTrackByIndex(
      embeddedSubtitles,
      jellyfinStreamIndex,
    );
    final String? targetLang = targetTrack?.languageCode?.trim().toLowerCase();
    if (targetLang != null && targetLang.isNotEmpty) {
      for (final PlayerEngineTrack candidate in engineTracks) {
        if (candidate.languageCode?.trim().toLowerCase() == targetLang) {
          return candidate.id;
        }
      }
    }
    return null;
  }

  /// Dispatches the resolved/carried-over initial audio and subtitle tracks to
  /// [_engine] once per loaded media intent so language continuity across
  /// episodes and external/disabled subtitle selections take effect on the
  /// playback engine rather than remaining UI-only state.
  Future<void> _applyInitialTracksToEngineIfReady() async {
    if (_hasAppliedInitialTracks || _isDisposed) {
      return;
    }
    final JellyfinPlaybackSource? source = state.activeSource;
    if (source == null) {
      return;
    }

    final PlayerEngineState? engineState = state.engineState;
    final bool hasEngineTracks =
        (engineState?.audioTracks.isNotEmpty ?? false) ||
        (engineState?.subtitleTracks.isNotEmpty ?? false);
    final bool isTranscode =
        source.resolvedPlayMethod == JellyfinPlaybackMethod.transcode;

    // Wait until the engine has reported its discovered container tracks before
    // dispatching embedded track selections; firing early with an empty track
    // list would risk sending invalid Jellyfin stream indices to `libmpv`.
    if (!isTranscode && !hasEngineTracks) {
      return;
    }

    _hasAppliedInitialTracks = true;

    final int? targetAudioIndex = state.activeAudioStreamIndex;
    if (!isTranscode && targetAudioIndex != null) {
      final String? engineAudioId = _resolveEngineAudioTrackId(
        source: source,
        jellyfinStreamIndex: targetAudioIndex,
      );
      if (engineAudioId != null) {
        await _engine.setAudioTrack(
          SetPlayerAudioTrackRequest(trackId: engineAudioId),
        );
      }
    }

    if (_isDisposed) {
      return;
    }

    final int? targetSubtitleIndex = state.activeSubtitleStreamIndex;
    if (_explicitlyDisabledSubtitles || targetSubtitleIndex == null) {
      if (_explicitlyDisabledSubtitles) {
        await _engine.setSubtitleTrack(const SetPlayerSubtitleTrackRequest());
      }
      return;
    }

    final JellyfinMediaStreamTrack? subtitleTrack = _findTrackByIndex(
      source.subtitleTracks,
      targetSubtitleIndex,
    );
    final String? embeddedSubtitleId = _resolveEngineSubtitleTrackId(
      source: source,
      jellyfinStreamIndex: targetSubtitleIndex,
    );
    final bool preferExternalDelivery =
        subtitleTrack != null &&
        subtitleTrack.externalDeliveryUrl != null &&
        (subtitleTrack.isExternal ||
            subtitleTrack.deliveryMethod?.toLowerCase() == 'external' ||
            embeddedSubtitleId == null);

    if (preferExternalDelivery) {
      await _engine.setSubtitleTrack(
        SetPlayerSubtitleTrackRequest(
          trackId: '${subtitleTrack.index}',
          externalSubtitleUrl: subtitleTrack.externalDeliveryUrl,
          externalSubtitleTitle: subtitleTrack.displayTitle,
          externalSubtitleLanguageCode: subtitleTrack.languageCode,
          isTextSubtitle: subtitleTrack.isTextSubtitle,
        ),
      );
      return;
    }

    if (!isTranscode && embeddedSubtitleId != null) {
      await _engine.setSubtitleTrack(
        SetPlayerSubtitleTrackRequest(
          trackId: embeddedSubtitleId,
          isTextSubtitle: subtitleTrack?.isTextSubtitle ?? true,
        ),
      );
    }
  }

  /// Opens the Liquid Glass Cast device picker sheet and starts local network
  /// receiver discovery.
  Future<void> openCastPicker() async {
    if (state.isControlsLocked ||
        state.isInPipMode ||
        !state.isCastButtonVisible) {
      return;
    }
    if (state.isVpnTransportActive) {
      // WHY: When `player.feature.cast_vpn_relay` is disabled in VPN mode,
      // never open local discovery or transmit `127.0.0.1`/private URLs.
      if (!state.isCastVpnRelayEnabled) {
        state = state.copyWith(isHudVisible: true, clearActivePopover: true);
        _resetHudAutoHideTimer();
        _showTransientNotice(
          PlayerTransientNoticeKind.castUnavailableInVpnMode,
        );
        return;
      }
      final ObjectResult<bool> relaySupportResult = await _vpnCastRelayService
          .isRelaySupported(const CheckVpnCastRelaySupportRequest());
      if (_isDisposed) {
        return;
      }
      if (!(relaySupportResult.data ?? false)) {
        state = state.copyWith(isHudVisible: true, clearActivePopover: true);
        _resetHudAutoHideTimer();
        _showTransientNotice(PlayerTransientNoticeKind.castVpnRelayUnavailable);
        return;
      }
    }
    _hudAutoHideTimer?.cancel();
    _hasActiveCastDiscovery = true;
    state = state.copyWith(
      isHudVisible: true,
      clearActivePopover: true,
      isCastPickerOpen: true,
      isCastScanning: true,
      clearCastErrorKind: true,
    );
    final ActionResult discoveryResult = await _castService.startDiscovery(
      const StartCastDiscoveryRequest(),
    );
    if (_isDisposed) {
      return;
    }
    if (discoveryResult.isFailure) {
      _hasActiveCastDiscovery = false;
      final bool isPermissionDenied =
          discoveryResult.error?.code ==
          OpenfinErrorCodes.playerCastPermissionDenied;
      state = state.copyWith(
        isCastScanning: false,
        castErrorKind: isPermissionDenied
            ? PlayerTransientNoticeKind.castPermissionDenied
            : null,
      );
      if (isPermissionDenied) {
        _showTransientNotice(PlayerTransientNoticeKind.castPermissionDenied);
      }
    }
  }

  /// Closes the Cast device picker sheet and stops active device scanning.
  Future<void> closeCastPicker() async {
    if (!state.isCastPickerOpen && !state.isCastScanning) {
      return;
    }
    _hasActiveCastDiscovery = false;
    state = state.copyWith(isCastPickerOpen: false, isCastScanning: false);
    await _castService.stopDiscovery(const StopCastDiscoveryRequest());
    if (!_isDisposed) {
      _resetHudAutoHideTimer();
    }
  }

  /// Restarts local network discovery for Cast receiver devices.
  Future<void> rescanCastDevices() async {
    if (_isDisposed ||
        !state.isCastButtonVisible ||
        (state.isVpnTransportActive && !state.isCastVpnRelayEnabled)) {
      return;
    }
    _hasActiveCastDiscovery = true;
    state = state.copyWith(isCastScanning: true, clearCastErrorKind: true);
    await _castService.stopDiscovery(const StopCastDiscoveryRequest());
    if (_isDisposed) {
      return;
    }
    final ActionResult result = await _castService.startDiscovery(
      const StartCastDiscoveryRequest(),
    );
    if (_isDisposed) {
      return;
    }
    if (result.isFailure) {
      _hasActiveCastDiscovery = false;
      final bool isPermissionDenied =
          result.error?.code == OpenfinErrorCodes.playerCastPermissionDenied;
      state = state.copyWith(
        isCastScanning: false,
        castErrorKind: isPermissionDenied
            ? PlayerTransientNoticeKind.castPermissionDenied
            : null,
      );
      if (isPermissionDenied) {
        _showTransientNotice(PlayerTransientNoticeKind.castPermissionDenied);
      }
    }
  }

  /// Presents the native iOS AirPlay route picker (`AVRoutePickerView`).
  Future<void> openAirPlayRoutePicker() async {
    if (_isDisposed || !state.isCastButtonVisible) {
      return;
    }
    if (state.isVpnTransportActive) {
      if (!state.isCastVpnRelayEnabled) {
        _showTransientNotice(
          PlayerTransientNoticeKind.castUnavailableInVpnMode,
        );
        return;
      }
      final ObjectResult<bool> relaySupportResult = await _vpnCastRelayService
          .isRelaySupported(const CheckVpnCastRelaySupportRequest());
      if (_isDisposed) {
        return;
      }
      if (!(relaySupportResult.data ?? false)) {
        _showTransientNotice(PlayerTransientNoticeKind.castVpnRelayUnavailable);
        return;
      }
    }
    _pendingCastHandoffPosition = _resolveEffectivePosition(state);
    _pendingCastHandoffAutoPlay = state.effectiveIsPlaying;
    await _castService.openAirPlayRoutePicker(
      const OpenAirPlayRoutePickerRequest(),
    );
  }

  /// Connects to the discovered Cast receiver identified by [deviceId] and
  /// hands off active playback at the exact current timestamp `T`.
  Future<void> connectCastDevice(String deviceId) async {
    final String trimmedId = deviceId.trim();
    if (_isDisposed || trimmedId.isEmpty || !state.isCastButtonVisible) {
      return;
    }
    if (state.isVpnTransportActive) {
      if (!state.isCastVpnRelayEnabled) {
        await closeCastPicker();
        _showTransientNotice(
          PlayerTransientNoticeKind.castUnavailableInVpnMode,
        );
        return;
      }
      final ObjectResult<bool> relaySupportResult = await _vpnCastRelayService
          .isRelaySupported(const CheckVpnCastRelaySupportRequest());
      if (_isDisposed) {
        return;
      }
      if (!(relaySupportResult.data ?? false)) {
        await closeCastPicker();
        _showTransientNotice(PlayerTransientNoticeKind.castVpnRelayUnavailable);
        return;
      }
    }
    _pendingCastHandoffPosition = _resolveEffectivePosition(state);
    _pendingCastHandoffAutoPlay = state.effectiveIsPlaying;
    _isIntentionalCastDisconnect = false;

    final ActionResult connectResult = await _castService.connectDevice(
      ConnectCastDeviceRequest(deviceId: trimmedId),
    );
    if (_isDisposed) {
      return;
    }
    if (connectResult.isFailure) {
      _pendingCastHandoffPosition = null;
      _showTransientNotice(PlayerTransientNoticeKind.castConnectionFailed);
      return;
    }

    // If the Cast service already transitioned synchronously to `connected`,
    // initiate handoff immediately; otherwise `_handleCastSessionState` will
    // trigger handoff as soon as the native session reports `connected`.
    final CastSessionState latestCast = _castService.currentSessionState;
    if (latestCast.isConnected && !_isCastHandoffInProgress) {
      final Duration handoffPosition =
          _pendingCastHandoffPosition ?? _resolveEffectivePosition(state);
      final bool handoffAutoPlay = _pendingCastHandoffAutoPlay;
      _pendingCastHandoffPosition = null;
      await _handoffLocalToCast(
        targetPosition: handoffPosition,
        autoPlay: handoffAutoPlay,
        protocol:
            latestCast.connectedDevice?.protocol ?? CastProtocolType.googleCast,
      );
    }
  }

  /// Disconnects from the active Cast receiver and resumes local playback at
  /// the exact remote timestamp `T_remote`.
  Future<void> disconnectCastSession({
    bool isFeatureDisabled = false,
    PlayerTransientNoticeKind? overrideNoticeKind,
    bool? overrideAutoPlay,
  }) async {
    if (_isDisposed) {
      return;
    }
    final Duration remotePosition = _resolveEffectivePosition(state);
    final bool wasPlaying = state.effectiveIsPlaying;
    _isIntentionalCastDisconnect = true;
    _hasActiveCastDiscovery = false;
    state = state.copyWith(isCastPickerOpen: false, isCastScanning: false);
    await _stopVpnRelayAndForegroundKeeper(reason: 'cast_disconnected');
    await _castService.stopDiscovery(const StopCastDiscoveryRequest());
    await _castService.disconnect(const DisconnectCastSessionRequest());
    if (_isDisposed) {
      return;
    }
    await _handoffCastToLocal(
      resumePosition: remotePosition,
      autoPlay: overrideAutoPlay ?? wasPlaying,
      noticeKind:
          overrideNoticeKind ??
          (isFeatureDisabled
              ? PlayerTransientNoticeKind.castDisabledResumedLocally
              : null),
    );
  }

  /// Updates the remote Cast receiver volume (`0.0`–`1.0`).
  Future<void> setCastVolume(double volume) async {
    if (_isDisposed || !state.isCasting) {
      return;
    }
    final double clamped = volume.clamp(0.0, 1.0);
    await _castService.setVolume(CastSetVolumeRequest(volume: clamped));
  }

  /// Resolves the Jellyfin `DeviceProfile` target matching the active playback
  /// path (`libmpv` locally, `googleCast` or `airPlay` while casting).
  JellyfinPlaybackProfileTarget get _activeProfileTarget {
    if (!state.isCasting) {
      return JellyfinPlaybackProfileTarget.libmpv;
    }
    final CastProtocolType protocol =
        state.castSessionState.connectedDevice?.protocol ??
        CastProtocolType.googleCast;
    return protocol == CastProtocolType.airPlay
        ? JellyfinPlaybackProfileTarget.airPlay
        : JellyfinPlaybackProfileTarget.googleCast;
  }

  Future<void> _handoffLocalToCast({
    required Duration targetPosition,
    required bool autoPlay,
    required CastProtocolType protocol,
  }) async {
    if (_isDisposed || _isCastHandoffInProgress) {
      return;
    }
    _isCastHandoffInProgress = true;
    final int handoffGeneration = ++_loadGeneration;
    try {
      // Pause local engine and suppress Auto-PiP immediately so audio never
      // doubles while the receiver loads the Cast-profile Jellyfin stream.
      await _engine.pause(const PlayerPlaybackCommandRequest());
      await _configureAutoPip(false);
      await _setWakelock(false);
      if (_isDisposed || handoffGeneration != _loadGeneration) {
        return;
      }

      _hasActiveCastDiscovery = false;
      state = state.copyWith(
        isCastPickerOpen: false,
        isCastScanning: false,
        isAwaitingVideoLoad: true,
        clearActivePopover: true,
      );
      await _castService.stopDiscovery(const StopCastDiscoveryRequest());

      final PlayerJellyfinSessionState session = ref.read(
        playerJellyfinSessionProvider,
      );
      _cachedSession = session;
      if (!session.hasCompleteCredentials) {
        return;
      }

      final String activeItemId = _resolveActiveItemId(state.activeIntent);
      final int startTicks = _toJellyfinTicks(targetPosition);
      final JellyfinPlaybackProfileTarget targetProfile =
          protocol == CastProtocolType.airPlay
          ? JellyfinPlaybackProfileTarget.airPlay
          : JellyfinPlaybackProfileTarget.googleCast;

      final ObjectResult<JellyfinPlaybackInfo> infoResult =
          await _playbackService.getPlaybackInfo(
            GetJellyfinPlaybackInfoRequest(
              serverUrl: session.serverUrl!,
              userId: session.userId!,
              deviceId: session.deviceId!,
              accessToken: session.accessToken!,
              itemId: activeItemId,
              startTimeTicks: startTicks,
              audioStreamIndex: state.activeAudioStreamIndex,
              subtitleStreamIndex: state.activeSubtitleStreamIndex ?? -1,
              mediaSourceId: state.activeSource?.mediaSourceId,
              maxStreamingBitrate: state.selectedQualityPreset?.bitrateBps,
              maxVideoHeight: state.selectedQualityPreset?.maxHeight,
              forceTranscoding: state.selectedQualityPreset != null,
              profileTarget: targetProfile,
            ),
          );

      if (_isDisposed || handoffGeneration != _loadGeneration) {
        return;
      }

      if (infoResult.isFailure || infoResult.data?.primarySource == null) {
        final bool isForbidden =
            infoResult.error?.code ==
            OpenfinErrorCodes.jellyfinInsufficientPermissions;
        if (!isForbidden && infoResult.status == ResultStatus.unauthorized) {
          await _stopVpnRelayAndForegroundKeeper(reason: 'session_expired');
          _isIntentionalCastDisconnect = true;
          await _castService.disconnect(const DisconnectCastSessionRequest());
          if (_isDisposed) {
            return;
          }
          state = state.copyWith(
            isAwaitingVideoLoad: false,
            castSessionState: CastSessionState.disconnected,
            errorKind: PlayerSessionErrorKind.sessionExpired,
            errorTechnicalMessage: infoResult.error?.technicalMessage,
          );
          return;
        }
        await _recoverFailedCastLoadToLocal(
          resumePosition: targetPosition,
          autoPlay: autoPlay,
          noticeKind: isForbidden
              ? PlayerTransientNoticeKind.transcodingNotPermittedRolledBack
              : PlayerTransientNoticeKind.castMediaLoadFailed,
        );
        return;
      }

      final JellyfinPlaybackInfo castInfo = infoResult.data!;
      final JellyfinPlaybackSource castSource = _resolveSourceByIdOrPrimary(
        playbackInfo: castInfo,
        mediaSourceId: state.activeSource?.mediaSourceId,
      );

      final ActionResult loadResult = await _loadSourceOnCastReceiver(
        intent: state.activeIntent,
        source: castSource,
        startPosition: targetPosition,
        autoPlay: autoPlay,
        activeSubtitleStreamIndex: state.activeSubtitleStreamIndex,
      );

      if (_isDisposed || handoffGeneration != _loadGeneration) {
        return;
      }

      if (loadResult.isFailure) {
        final PlayerTransientNoticeKind failureNotice =
            PlayerVpnCastRelayNoticeMapper.isVpnCastRelayErrorCode(
              loadResult.error?.code,
            )
            ? PlayerVpnCastRelayNoticeMapper.mapError(loadResult.error)
            : PlayerTransientNoticeKind.castMediaLoadFailed;
        await _recoverFailedCastLoadToLocal(
          resumePosition: targetPosition,
          autoPlay: autoPlay,
          noticeKind: failureNotice,
        );
        return;
      }

      _hasReportedStart = true;
      _hasReportedStop = false;
      _liveCastPosition = targetPosition;
      state = state.copyWith(playbackInfo: castInfo, activeSource: castSource);
      if (autoPlay) {
        _startProgressSyncTimer();
      } else {
        _stopProgressSyncTimer();
      }
      _syncTimelineProgress(force: true);
      unawaited(_reportPlaybackStart());
    } finally {
      _isCastHandoffInProgress = false;
    }
  }

  Future<void> _recoverFailedCastLoadToLocal({
    required Duration resumePosition,
    required bool autoPlay,
    PlayerTransientNoticeKind noticeKind =
        PlayerTransientNoticeKind.castMediaLoadFailed,
  }) async {
    await _stopVpnRelayAndForegroundKeeper(reason: 'cast_load_failed');
    _isIntentionalCastDisconnect = true;
    await _castService.disconnect(const DisconnectCastSessionRequest());
    if (_isDisposed) {
      return;
    }
    await _handoffCastToLocal(
      resumePosition: resumePosition,
      autoPlay: autoPlay,
      noticeKind: noticeKind,
    );
  }

  Future<void> _handoffCastToLocal({
    required Duration resumePosition,
    required bool autoPlay,
    PlayerTransientNoticeKind? noticeKind,
  }) async {
    if (_isDisposed) {
      return;
    }
    _castSubtitleTrackIdsByStreamIndex.clear();
    _liveCastPosition = null;
    _livePosition = resumePosition;
    final JellyfinPlaybackSource? existingSource = state.activeSource;
    final PlayerJellyfinSessionState session = _cachedSession;

    state = state.copyWith(
      castSessionState: CastSessionState.disconnected,
      isAwaitingVideoLoad: true,
      clearActivePopover: true,
    );

    if (session.hasCompleteCredentials) {
      final int resumeTicks = _toJellyfinTicks(resumePosition);
      final ObjectResult<JellyfinPlaybackInfo> localInfoResult =
          await _playbackService.getPlaybackInfo(
            GetJellyfinPlaybackInfoRequest(
              serverUrl: session.serverUrl!,
              userId: session.userId!,
              deviceId: session.deviceId!,
              accessToken: session.accessToken!,
              itemId: _resolveActiveItemId(state.activeIntent),
              startTimeTicks: resumeTicks,
              audioStreamIndex: state.activeAudioStreamIndex,
              subtitleStreamIndex: state.activeSubtitleStreamIndex ?? -1,
              mediaSourceId: existingSource?.mediaSourceId,
              maxStreamingBitrate: state.selectedQualityPreset?.bitrateBps,
              maxVideoHeight: state.selectedQualityPreset?.maxHeight,
              forceTranscoding: state.selectedQualityPreset != null,
            ),
          );
      if (_isDisposed) {
        return;
      }
      if (localInfoResult.isSuccess &&
          localInfoResult.data?.primarySource != null) {
        final JellyfinPlaybackInfo localInfo = localInfoResult.data!;
        final JellyfinPlaybackSource localSource = _resolveSourceByIdOrPrimary(
          playbackInfo: localInfo,
          mediaSourceId: existingSource?.mediaSourceId,
        );
        state = state.copyWith(
          playbackInfo: localInfo,
          activeSource: localSource,
        );
        await _openSourceInEngine(
          source: localSource,
          startPosition: resumePosition,
          autoPlay: autoPlay,
        );
      } else if (existingSource != null) {
        await _openSourceInEngine(
          source: existingSource,
          startPosition: resumePosition,
          autoPlay: autoPlay,
        );
      }
    } else if (existingSource != null) {
      await _openSourceInEngine(
        source: existingSource,
        startPosition: resumePosition,
        autoPlay: autoPlay,
      );
    }

    if (_isDisposed) {
      return;
    }
    _isIntentionalCastDisconnect = false;
    _resetHudAutoHideTimer();
    if (noticeKind != null) {
      _showTransientNotice(noticeKind);
    }
  }

  Future<ActionResult> _loadSourceOnCastReceiver({
    required MediaPlaybackIntent intent,
    required JellyfinPlaybackSource source,
    required Duration startPosition,
    required bool autoPlay,
    int? activeSubtitleStreamIndex,
  }) async {
    final String? artworkUrl = PlayerCastArtworkUrlBuilder.buildArtworkUrl(
      serverUrl: _cachedSession.serverUrl,
      intent: intent,
      accessToken: _cachedSession.accessToken,
    );
    final LoadCastMediaRequest rawLoadRequest =
        PlayerCastLoadRequestBuilder.build(
          intent: intent,
          source: source,
          startPosition: startPosition,
          autoPlay: autoPlay,
          artworkUrl: artworkUrl,
          activeSubtitleStreamIndex: activeSubtitleStreamIndex,
        );

    LoadCastMediaRequest effectiveLoadRequest = rawLoadRequest;

    if (state.isVpnTransportActive) {
      // WHY (ADR-0015): In WireGuard VPN mode, Jellyfin stream/subtitle/artwork
      // URLs point to device-local `127.0.0.1:<port>/t/<token>/jellyfin/...`
      // which external Chromecast/AirPlay receivers cannot reach. We extract
      // strictly the active item's paths, start (or atomically swap) the
      // embedded Go LAN Cast relay, start Android's foreground keep-alive, and
      // rewrite load URLs onto `http://<lan-ip>:<port>/c/<64-hex>/...`.
      final VpnCastRelayAllowlist allowlist =
          PlayerVpnCastRelayUrlRewriter.extractAllowlist(rawLoadRequest);
      if (allowlist.isEmpty) {
        return const ActionResult.failure(
          actionType: ResultActionType.command,
          error: OpenfinError(
            code: OpenfinErrorCodes.playerCastVpnRelayStartFailed,
            localizationKey:
                OpenfinErrorLocalizationKeys.playerCastVpnRelayStartFailed,
            technicalMessage:
                'Failed to extract active-media allowlist from VPN loopback '
                'Cast URLs.',
          ),
        );
      }

      VpnCastRelaySession? activeRelaySession =
          _vpnCastRelayService.currentSession;
      bool startedRelayForThisLoad = false;

      if (activeRelaySession != null) {
        // Atomic mid-cast allowlist swap (episode change, quality/version
        // switch, or transcoded audio/subtitle renegotiation) immediately
        // revoking access to the previous media item's paths.
        final ObjectResult<VpnCastRelaySession> swapResult =
            await _vpnCastRelayService.updateAllowlist(
              UpdateVpnCastRelayAllowlistRequest(allowlist: allowlist),
            );
        if (_isDisposed) {
          return const ActionResult.success(
            actionType: ResultActionType.command,
          );
        }
        if (swapResult.isFailure || swapResult.data == null) {
          return ActionResult.failure(
            actionType: ResultActionType.command,
            status: swapResult.status,
            error:
                swapResult.error ??
                const OpenfinError(
                  code: OpenfinErrorCodes.playerCastVpnRelayStartFailed,
                  localizationKey: OpenfinErrorLocalizationKeys
                      .playerCastVpnRelayStartFailed,
                  technicalMessage:
                      'Failed to atomically swap VPN LAN Cast relay allowlist.',
                ),
          );
        }
        activeRelaySession = swapResult.data!;
      } else {
        final String? upstreamOrigin = _cachedSession.vpnUpstreamOrigin?.trim();
        if (upstreamOrigin == null || upstreamOrigin.isEmpty) {
          return const ActionResult.failure(
            actionType: ResultActionType.command,
            error: OpenfinError(
              code: OpenfinErrorCodes.playerCastVpnRelayStartFailed,
              localizationKey:
                  OpenfinErrorLocalizationKeys.playerCastVpnRelayStartFailed,
              technicalMessage:
                  'Cannot start VPN LAN Cast relay without canonical Jellyfin '
                  'vpnUpstreamOrigin.',
            ),
          );
        }

        final CastDeviceDescriptor? connectedDevice =
            state.castSessionState.connectedDevice ??
            _castService.currentSessionState.connectedDevice;
        final ObjectResult<VpnCastRelaySession> startResult =
            await _vpnCastRelayService.startRelay(
              StartVpnCastRelayRequest(
                upstreamOrigin: upstreamOrigin,
                allowlist: allowlist,
                pinnedReceiverIpv4: connectedDevice?.ipAddress,
              ),
            );
        if (_isDisposed) {
          await _stopVpnRelayAndForegroundKeeper(reason: 'disposed_on_start');
          return const ActionResult.success(
            actionType: ResultActionType.command,
          );
        }
        if (startResult.isFailure || startResult.data == null) {
          return ActionResult.failure(
            actionType: ResultActionType.command,
            status: startResult.status,
            error:
                startResult.error ??
                const OpenfinError(
                  code: OpenfinErrorCodes.playerCastVpnRelayStartFailed,
                  localizationKey: OpenfinErrorLocalizationKeys
                      .playerCastVpnRelayStartFailed,
                  technicalMessage: 'Failed to start VPN LAN Cast relay.',
                ),
          );
        }
        activeRelaySession = startResult.data!;
        startedRelayForThisLoad = true;
        state = state.copyWith(isVpnCastRelayActive: true);

        final ActionResult foregroundResult =
            await _vpnCastForegroundKeeperService.startForegroundRelay(
              StartVpnCastForegroundRequest(
                deviceName: connectedDevice?.name ?? '',
                mediaTitle: rawLoadRequest.title,
              ),
            );
        if (_isDisposed) {
          await _stopVpnRelayAndForegroundKeeper(
            reason: 'disposed_on_foreground_start',
          );
          return const ActionResult.success(
            actionType: ResultActionType.command,
          );
        }
        if (foregroundResult.isFailure) {
          await _stopVpnRelayAndForegroundKeeper(
            reason: 'foreground_service_start_failed',
          );
          return foregroundResult;
        }
        _hasActiveForegroundKeeper = true;

        // WHY (ADR-0014): Attach the notification disconnect listener lazily
        // strictly while VPN Cast relaying is active so idle sessions maintain
        // zero EventChannel subscriptions.
        _foregroundDisconnectSubscription ??= _vpnCastForegroundKeeperService
            .notificationDisconnectRequests
            .listen((_) {
              unawaited(_handleNotificationDisconnectRequested());
            });
      }

      final LoadCastMediaRequest? rewrittenRequest =
          PlayerVpnCastRelayUrlRewriter.rewriteLoadRequest(
            request: rawLoadRequest,
            relayBaseUrl: activeRelaySession.relayBaseUrl,
          );
      if (rewrittenRequest == null) {
        if (startedRelayForThisLoad) {
          await _stopVpnRelayAndForegroundKeeper(reason: 'url_rewrite_failed');
        }
        return const ActionResult.failure(
          actionType: ResultActionType.command,
          error: OpenfinError(
            code: OpenfinErrorCodes.playerCastVpnRelayStartFailed,
            localizationKey:
                OpenfinErrorLocalizationKeys.playerCastVpnRelayStartFailed,
            technicalMessage:
                'Failed to rewrite loopback Cast URLs onto active LAN relay.',
          ),
        );
      }
      effectiveLoadRequest = rewrittenRequest;
    }

    _castSubtitleTrackIdsByStreamIndex
      ..clear()
      ..addEntries(
        effectiveLoadRequest.subtitleTracks.map(
          (CastSubtitleTrackDescriptor track) =>
              MapEntry<int, int>(track.streamIndex, track.trackId),
        ),
      );
    return _castService.loadMedia(effectiveLoadRequest);
  }

  Future<void> _stopVpnRelayAndForegroundKeeper({String? reason}) async {
    final StreamSubscription<void>? disconnectSub =
        _foregroundDisconnectSubscription;
    _foregroundDisconnectSubscription = null;
    if (disconnectSub != null) {
      await disconnectSub.cancel();
    }

    final bool shouldStopRelay =
        _vpnCastRelayService.currentSession != null ||
        (_isDisposed
            ? _latestState.isVpnCastRelayActive
            : state.isVpnCastRelayActive);

    if (shouldStopRelay) {
      _isIntentionalRelayStop = true;
      if (!_isDisposed && state.isVpnCastRelayActive) {
        state = state.copyWith(isVpnCastRelayActive: false);
      }
      await _vpnCastRelayService.stopRelay(
        StopVpnCastRelayRequest(reason: reason),
      );
    }

    // WHY: Always stop the Android Foreground Service and release WifiLock /
    // partial WakeLock whenever `_hasActiveForegroundKeeper` is `true`, even if
    // the underlying Go relay already tore itself down (e.g. tunnel or Wi-Fi
    // drop) before `disconnectCastSession` ran.
    if (_hasActiveForegroundKeeper) {
      _hasActiveForegroundKeeper = false;
      await _vpnCastForegroundKeeperService.stopForegroundRelay(
        StopVpnCastForegroundRequest(reason: reason),
      );
    }
  }

  Future<void> _handleNotificationDisconnectRequested() async {
    if (_isDisposed) {
      return;
    }
    // WHY: When the user taps **Disconnect** on the Android persistent
    // notification while Openfin is backgrounded or screen-locked, local
    // playback must restore at `T_remote` in a **paused** state (`autoPlay:
    // false`) so audio never blasts unexpectedly from the phone speaker.
    final bool shouldAutoPlay = !_isAppBackgrounded && state.effectiveIsPlaying;
    await disconnectCastSession(overrideAutoPlay: shouldAutoPlay);
  }

  void _handleVpnCastRelaySessionChanged(VpnCastRelaySession? session) {
    if (_isDisposed) {
      return;
    }
    if (session != null) {
      _isIntentionalRelayStop = false;
      if (!state.isVpnCastRelayActive) {
        state = state.copyWith(isVpnCastRelayActive: true);
      }
      return;
    }

    if (state.isVpnCastRelayActive) {
      state = state.copyWith(isVpnCastRelayActive: false);
    }
    if (_isIntentionalRelayStop || _isIntentionalCastDisconnect) {
      _isIntentionalRelayStop = false;
      return;
    }
    if (state.isCasting || state.isCastConnecting) {
      unawaited(
        disconnectCastSession(
          overrideNoticeKind: PlayerTransientNoticeKind.castVpnRelayStartFailed,
          overrideAutoPlay: !_isAppBackgrounded && state.effectiveIsPlaying,
        ),
      );
    }
  }

  void _handleCastSessionState(CastSessionState nextCastState) {
    if (_isDisposed) {
      return;
    }
    final CastSessionState previousCastState = state.castSessionState;
    final Duration previousPosition = _resolveEffectivePosition(state);
    final bool wasConnected = previousCastState.isConnected;
    final bool isNowConnected = nextCastState.isConnected;
    if (isNowConnected) {
      _liveCastPosition = nextCastState.position;
    }

    final bool isCastStructuralChange =
        previousCastState.isConnected != nextCastState.isConnected ||
        previousCastState.isConnecting != nextCastState.isConnecting ||
        previousCastState.playbackStatus != nextCastState.playbackStatus ||
        previousCastState.duration != nextCastState.duration ||
        previousCastState.volume != nextCastState.volume ||
        previousCastState.connectedDevice != nextCastState.connectedDevice;

    final PlayerFeatureFlagsState flags = ref.read(playerFeatureFlagsProvider);
    final JellyfinMediaSegment? activeSkipSegment = isNowConnected
        ? PlayerActiveSegmentResolver.resolveActiveSkippableSegment(
            segments: state.mediaSegments,
            position: nextCastState.position,
            isSkipSegmentsEnabled: flags.isSkipSegmentsEnabled,
          )
        : state.activeSkipSegment;

    final bool isRemoteReady =
        isNowConnected &&
        (nextCastState.isPlaying ||
            (nextCastState.duration > Duration.zero &&
                !nextCastState.isBuffering &&
                nextCastState.playbackStatus != CastPlaybackStatus.idle) ||
            nextCastState.playbackStatus == CastPlaybackStatus.error ||
            nextCastState.playbackStatus == CastPlaybackStatus.completed);

    state = state.copyWith(
      castSessionState: nextCastState,
      isAwaitingFirstFrame: isNowConnected ? false : state.isAwaitingFirstFrame,
      isAwaitingVideoLoad: isRemoteReady ? false : state.isAwaitingVideoLoad,
      activeSkipSegment: activeSkipSegment,
      clearActiveSkipSegment: isNowConnected && activeSkipSegment == null,
    );
    _syncTimelineProgress(force: isCastStructuralChange);

    if (isNowConnected &&
        previousCastState.isPlaying != nextCastState.isPlaying) {
      if (nextCastState.isPlaying) {
        if (_hasReportedStart) {
          _startProgressSyncTimer();
        }
      } else {
        _stopProgressSyncTimer();
      }
    }

    if (!wasConnected && isNowConnected && !_isCastHandoffInProgress) {
      if (state.isVpnTransportActive && !state.isCastVpnRelayEnabled) {
        _isIntentionalCastDisconnect = true;
        unawaited(
          _castService.disconnect(const DisconnectCastSessionRequest()),
        );
        state = state.copyWith(castSessionState: CastSessionState.disconnected);
        _showTransientNotice(
          PlayerTransientNoticeKind.castUnavailableInVpnMode,
        );
        return;
      }
      // WHY: Capture `previousPosition` before `state.castSessionState`
      // transitions to connected so external AirPlay connections initiated from
      // iOS Control Center (where `_pendingCastHandoffPosition == null`)
      // preserve the local engine's exact playback position instead of reading
      // `nextCastState.position` (`Duration.zero`), and seamlessly start the
      // LAN Cast relay when in VPN mode with `player.feature.cast_vpn_relay`.
      final Duration handoffPosition =
          _pendingCastHandoffPosition ?? previousPosition;
      final bool handoffAutoPlay = _pendingCastHandoffAutoPlay;
      _pendingCastHandoffPosition = null;
      unawaited(
        _handoffLocalToCast(
          targetPosition: handoffPosition,
          autoPlay: handoffAutoPlay,
          protocol:
              nextCastState.connectedDevice?.protocol ??
              CastProtocolType.googleCast,
        ),
      );
      return;
    }

    if (wasConnected && !isNowConnected) {
      unawaited(_stopVpnRelayAndForegroundKeeper(reason: 'cast_session_ended'));
      if (!_isIntentionalCastDisconnect) {
        final Duration lastRemotePosition = previousCastState.position;
        final bool wasPlaying = previousCastState.isPlaying;
        // WHY: Never auto-resume audible local playback when Openfin is
        // backgrounded or screen-locked, regardless of whether the disconnect
        // came from the Android notification or an unexpected receiver drop.
        final bool shouldAutoPlay = !_isAppBackgrounded && wasPlaying;
        unawaited(
          _handoffCastToLocal(
            resumePosition: lastRemotePosition,
            autoPlay: shouldAutoPlay,
            noticeKind: nextCastState.wasDisconnectedFromNotification
                ? null
                : PlayerTransientNoticeKind.castDisconnectedResumedLocally,
          ),
        );
      } else {
        _isIntentionalCastDisconnect = false;
      }
      return;
    }

    if (isNowConnected) {
      final Duration effectiveDuration = nextCastState.duration > Duration.zero
          ? nextCastState.duration
          : state.effectiveDuration;
      final bool shouldShowUpNext =
          PlayerActiveSegmentResolver.shouldTriggerUpNext(
            segments: state.mediaSegments,
            position: nextCastState.position,
            duration: effectiveDuration,
            isCompleted:
                nextCastState.playbackStatus == CastPlaybackStatus.completed,
            isAutoplayNextEnabled: flags.isAutoplayNextEnabled,
            hasNextEpisode: state.nextEpisode != null,
            isUpNextCancelled: state.isUpNextCancelled,
          );
      if (shouldShowUpNext && !state.isUpNextVisible) {
        _startUpNextCountdown();
      }
      if (nextCastState.playbackStatus == CastPlaybackStatus.completed &&
          !shouldShowUpNext) {
        unawaited(_reportStoppedOnce());
      }
    }
  }

  void _handleDiscoveredCastDevices(List<CastDeviceDescriptor> devices) {
    if (_isDisposed) {
      return;
    }
    state = state.copyWith(discoveredCastDevices: devices);
  }

  void _handleFeatureFlagsChanged(
    PlayerFeatureFlagsState? previous,
    PlayerFeatureFlagsState next,
  ) {
    if (_isDisposed) {
      return;
    }
    final bool castFlagChanged =
        previous?.isCastEnabled != next.isCastEnabled ||
        state.isCastFeatureEnabled != next.isCastEnabled;
    final bool castVpnRelayFlagChanged =
        previous?.isCastVpnRelayEnabled != next.isCastVpnRelayEnabled ||
        state.isCastVpnRelayEnabled != next.isCastVpnRelayEnabled;
    final bool vpnTransportChanged =
        previous?.isVpnTransportActive != next.isVpnTransportActive ||
        state.isVpnTransportActive != next.isVpnTransportActive;
    if (!castFlagChanged && !castVpnRelayFlagChanged && !vpnTransportChanged) {
      return;
    }

    final bool didSwitchTransportDirection =
        previous != null &&
        previous.isVpnTransportActive != next.isVpnTransportActive;

    _cachedSession = ref.read(playerJellyfinSessionProvider);
    state = state.copyWith(
      isCastFeatureEnabled: next.isCastEnabled,
      isCastVpnRelayEnabled: next.isCastVpnRelayEnabled,
      isVpnTransportActive: next.isVpnTransportActive,
    );

    // WHY: Bidirectional transport switches (`VPN -> Web` or `Web -> VPN`)
    // invalidate either the active LAN relay tunnel path or direct HTTPS
    // routing. Disconnect Cast cleanly, tear down any active LAN relay &
    // Android Foreground Service/locks, and resume local playback at `T_remote`.
    if (didSwitchTransportDirection) {
      if (state.isCasting || state.isCastConnecting) {
        unawaited(
          disconnectCastSession(
            overrideNoticeKind:
                PlayerTransientNoticeKind.castDisconnectedForTransportSwitch,
          ),
        );
        return;
      }
      if (next.isVpnTransportActive &&
          !next.isCastVpnRelayEnabled &&
          (state.isCastPickerOpen || state.isCastScanning)) {
        unawaited(closeCastPicker());
        _showTransientNotice(
          PlayerTransientNoticeKind.castUnavailableInVpnMode,
        );
        return;
      }
    }

    if (!next.isCastEnabled) {
      if (state.isCasting || state.isCastConnecting) {
        unawaited(disconnectCastSession(isFeatureDisabled: true));
      } else if (state.isCastPickerOpen || state.isCastScanning) {
        unawaited(closeCastPicker());
      }
      return;
    }

    if (next.isVpnTransportActive && !next.isCastVpnRelayEnabled) {
      if (state.isCasting || state.isCastConnecting) {
        unawaited(
          disconnectCastSession(
            overrideNoticeKind:
                PlayerTransientNoticeKind.castVpnRelayDisabledResumedLocally,
          ),
        );
      } else if (state.isCastPickerOpen || state.isCastScanning) {
        unawaited(closeCastPicker());
        _showTransientNotice(
          PlayerTransientNoticeKind.castUnavailableInVpnMode,
        );
      }
    }
  }
}

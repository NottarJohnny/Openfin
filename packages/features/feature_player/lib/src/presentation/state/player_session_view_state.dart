import 'package:meta/meta.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../domain/player_quality_preset.dart';
import '../../domain/player_session_error_kind.dart';
import '../../domain/player_transient_notice_kind.dart';

/// Immutable UI and playback state managed by `PlayerSessionNotifier` for an
/// active fullscreen video playback session.
@immutable
final class PlayerSessionViewState {
  /// Creates an immutable [PlayerSessionViewState].
  PlayerSessionViewState({
    required this.activeIntent,
    this.isInitializing = true,
    this.isAwaitingFirstFrame = true,
    this.isAwaitingVideoLoad = false,
    this.engineState,
    this.playbackInfo,
    this.activeSource,
    this.selectedQualityPreset,
    this.isSwitchingStream = false,
    this.transientNoticeKind,
    this.activeAudioStreamIndex,
    this.activeSubtitleStreamIndex,
    this.videoFitMode = PlayerVideoFitMode.contain,
    this.playbackSpeed = 1.0,
    this.isHudVisible = true,
    this.isScrubbing = false,
    this.scrubPreviewPosition,
    this.isControlsLocked = false,
    this.isUnlockHintVisible = false,
    this.isPipSupported = false,
    this.isInPipMode = false,
    this.activePopover,
    this.gestureIndicator,
    this.accumulatedSeekSeconds = 0,
    this.zoomFeedbackFitMode,
    Iterable<JellyfinMediaSegment> mediaSegments =
        const <JellyfinMediaSegment>[],
    this.activeSkipSegment,
    this.previousEpisode,
    this.nextEpisode,
    this.isUpNextVisible = false,
    this.upNextCountdownSeconds = 10,
    this.isUpNextCancelled = false,
    this.isCastFeatureEnabled = true,
    this.isCastVpnRelayEnabled = true,
    this.isCastSupported = false,
    this.isVpnTransportActive = false,
    this.isVpnCastRelayActive = false,
    this.castSessionState = CastSessionState.disconnected,
    Iterable<CastDeviceDescriptor> discoveredCastDevices =
        const <CastDeviceDescriptor>[],
    this.isCastPickerOpen = false,
    this.isCastScanning = false,
    this.castErrorKind,
    this.errorKind,
    this.errorTechnicalMessage,
  }) : mediaSegments = List<JellyfinMediaSegment>.unmodifiable(mediaSegments),
       discoveredCastDevices = List<CastDeviceDescriptor>.unmodifiable(
         discoveredCastDevices,
       );

  /// Active movie or TV episode playback intent.
  final MediaPlaybackIntent activeIntent;

  /// Whether initial `PlaybackInfo` negotiation or stream opening is underway.
  final bool isInitializing;

  /// Whether the player is waiting for the first video frame of the currently
  /// launched movie or TV episode to render before dismissing the fullscreen
  /// launch backdrop.
  ///
  /// Set to `true` only on initial playback launch, Next/Previous Episode
  /// transitions, retry after a fatal error, and initial Direct Play -> HLS
  /// fallback. Never re-enabled on mid-playback pause, rebuffering, or
  /// quality/version switches.
  final bool isAwaitingFirstFrame;

  /// Whether the player has issued a stream open/switch/cast load and is
  /// waiting for the active stream to become ready (eliminates dead-gap
  /// spinner flicker while HUD hides or locks).
  final bool isAwaitingVideoLoad;

  /// Latest state snapshot emitted by `OpenfinPlayerEngine`.
  final PlayerEngineState? engineState;

  /// Negotiated Jellyfin `PlaybackInfo` payload for the active item.
  final JellyfinPlaybackInfo? playbackInfo;

  /// Currently active [JellyfinPlaybackSource] being streamed.
  final JellyfinPlaybackSource? activeSource;

  /// Currently selected manual transcoding quality preset, or `null` when
  /// streaming in `Auto (Original)` mode.
  final PlayerQualityPreset? selectedQualityPreset;

  /// Whether a dynamic quality or physical version switch is currently in
  /// flight.
  final bool isSwitchingStream;

  /// Optional non-fatal transient HUD notice kind (for example quality/version
  /// rollback or automatic reset to Auto).
  final PlayerTransientNoticeKind? transientNoticeKind;

  /// Currently selected Jellyfin audio stream index, if any.
  final int? activeAudioStreamIndex;

  /// Currently selected Jellyfin subtitle stream index (`null` = Off).
  final int? activeSubtitleStreamIndex;

  /// Active video surface scaling mode (`contain`, `cover`, `stretch`).
  final PlayerVideoFitMode videoFitMode;

  /// Active playback speed multiplier (`0.5`–`2.0`).
  final double playbackSpeed;

  /// Whether the full Liquid Glass HUD is currently visible.
  final bool isHudVisible;

  /// Whether the user is actively dragging the timeline scrubber.
  final bool isScrubbing;

  /// Preview timestamp shown on the scrubber while [isScrubbing] is `true`.
  final Duration? scrubPreviewPosition;

  /// Whether Control Lock is currently active.
  final bool isControlsLocked;

  /// Whether the temporary Unlock button is visible while locked.
  final bool isUnlockHintVisible;

  /// Whether Picture-in-Picture is supported on the current host OS.
  final bool isPipSupported;

  /// Whether the host window is currently in Picture-in-Picture mode.
  final bool isInPipMode;

  /// Currently open anchored bottom-right popover, or `null`.
  final PlayerHudPopoverType? activePopover;

  /// Transient vertical brightness/volume swipe gesture indicator payload.
  final PlayerHudGestureIndicatorData? gestureIndicator;

  /// Signed accumulated double-tap seek seconds (`-20`, `+30`, or `0` when
  /// inactive).
  final int accumulatedSeekSeconds;

  /// Transient fit mode displayed in the pinch-to-zoom feedback pill, or `null`.
  final PlayerVideoFitMode? zoomFeedbackFitMode;

  /// Unmodifiable list of Jellyfin `MediaSegments` loaded for this item.
  final List<JellyfinMediaSegment> mediaSegments;

  /// Currently active skippable segment (`Intro`, `Outro`, or `Recap`), if any.
  final JellyfinMediaSegment? activeSkipSegment;

  /// Prefetched preceding eligible TV episode for manual Previous Episode
  /// HUD navigation, if any.
  final JellyfinNextEpisodeTarget? previousEpisode;

  /// Prefetched next eligible TV episode for Next Episode HUD navigation and
  /// Up Next continuity, if any.
  final JellyfinNextEpisodeTarget? nextEpisode;

  /// Whether the Up Next countdown card is currently displayed.
  final bool isUpNextVisible;

  /// Remaining seconds before automatic transition to [nextEpisode].
  final int upNextCountdownSeconds;

  /// Whether the user explicitly cancelled Up Next for this episode.
  final bool isUpNextCancelled;

  /// Effective runtime state of `player.feature.cast`.
  final bool isCastFeatureEnabled;

  /// Effective runtime state of `player.feature.cast_vpn_relay`.
  final bool isCastVpnRelayEnabled;

  /// Whether the host platform supports Chromecast or AirPlay casting.
  final bool isCastSupported;

  /// Whether Openfin's active transport mode is `VPN (WireGuard)`.
  final bool isVpnTransportActive;

  /// Whether an embedded session-scoped LAN Cast relay is currently active for
  /// a WireGuard VPN Cast session.
  final bool isVpnCastRelayActive;

  /// Latest remote Cast session snapshot from `PlayerCastService`.
  final CastSessionState castSessionState;

  /// Unmodifiable list of discovered Cast receiver devices.
  final List<CastDeviceDescriptor> discoveredCastDevices;

  /// Whether the Cast device picker modal sheet is currently open.
  final bool isCastPickerOpen;

  /// Whether local network Cast device discovery is actively scanning.
  final bool isCastScanning;

  /// Optional categorized Cast error notice kind.
  final PlayerTransientNoticeKind? castErrorKind;

  /// Categorized fatal error kind, or `null` when healthy.
  final PlayerSessionErrorKind? errorKind;

  /// Optional technical diagnostic message for [errorKind].
  final String? errorTechnicalMessage;

  /// Whether an active Cast receiver is currently connected.
  bool get isCasting => castSessionState.isConnected;

  /// Whether a Cast receiver connection is currently establishing.
  bool get isCastConnecting => castSessionState.isConnecting;

  /// Whether the top-right Cast button should be visible in the HUD.
  bool get isCastButtonVisible => isCastFeatureEnabled && isCastSupported;

  /// Effective playback position (prefers [scrubPreviewPosition] while
  /// scrubbing, otherwise routes between Cast receiver and local engine).
  Duration get effectivePosition =>
      scrubPreviewPosition ??
      (isCasting
          ? castSessionState.position
          : (engineState?.position ?? Duration.zero));

  /// Effective media duration (routes between Cast receiver, local engine, and
  /// `activeSource.runTimeTicks`).
  Duration get effectiveDuration {
    if (isCasting && castSessionState.duration > Duration.zero) {
      return castSessionState.duration;
    }
    final Duration engineDuration = engineState?.duration ?? Duration.zero;
    if (engineDuration > Duration.zero) {
      return engineDuration;
    }
    final int? runTimeTicks = activeSource?.runTimeTicks;
    if (runTimeTicks != null && runTimeTicks > 0) {
      return Duration(
        microseconds: runTimeTicks ~/ JellyfinMediaSegment.ticksPerMicrosecond,
      );
    }
    return Duration.zero;
  }

  /// Effective buffered playback position reported by the active playback path.
  Duration get effectiveBufferedPosition => isCasting
      ? castSessionState.position
      : (engineState?.bufferedPosition ?? Duration.zero);

  /// Returns `true` when video playback is actively playing locally or on the
  /// connected Cast receiver.
  bool get effectiveIsPlaying => isCasting
      ? castSessionState.isPlaying
      : (engineState?.isPlaying ?? false);

  /// Alias for [effectiveIsPlaying] preserving backward compatibility.
  bool get isPlaying => effectiveIsPlaying;

  /// Returns `true` when the player is initializing, switching streams,
  /// awaiting initial video load, or buffering locally/remotely.
  bool get effectiveIsBuffering =>
      isInitializing ||
      isSwitchingStream ||
      isAwaitingVideoLoad ||
      (isCasting
          ? castSessionState.isBuffering
          : (engineState?.isBuffering ?? false));

  /// Alias for [effectiveIsBuffering] preserving backward compatibility.
  bool get isBuffering => effectiveIsBuffering;

  /// Whether the fullscreen horizontal launch backdrop overlay should cover
  /// the player viewport.
  ///
  /// Remains `true` continuously across initial `PlaybackInfo` negotiation and
  /// initial decoder buffering until the first video frame is ready, while
  /// yielding immediately to fatal error overlays, active Cast playback, and
  /// Picture-in-Picture windows.
  bool get isLaunchBackdropVisible =>
      (isInitializing || isAwaitingFirstFrame) &&
      errorKind == null &&
      !isCasting &&
      !isInPipMode;

  /// Returns a copy of this state with selectively overridden fields.
  PlayerSessionViewState copyWith({
    MediaPlaybackIntent? activeIntent,
    bool? isInitializing,
    bool? isAwaitingFirstFrame,
    bool? isAwaitingVideoLoad,
    PlayerEngineState? engineState,
    JellyfinPlaybackInfo? playbackInfo,
    bool clearPlaybackInfo = false,
    JellyfinPlaybackSource? activeSource,
    bool clearActiveSource = false,
    PlayerQualityPreset? selectedQualityPreset,
    bool clearSelectedQualityPreset = false,
    bool? isSwitchingStream,
    PlayerTransientNoticeKind? transientNoticeKind,
    bool clearTransientNoticeKind = false,
    int? activeAudioStreamIndex,
    bool clearActiveAudioStreamIndex = false,
    int? activeSubtitleStreamIndex,
    bool clearActiveSubtitleStreamIndex = false,
    PlayerVideoFitMode? videoFitMode,
    double? playbackSpeed,
    bool? isHudVisible,
    bool? isScrubbing,
    Duration? scrubPreviewPosition,
    bool clearScrubPreviewPosition = false,
    bool? isControlsLocked,
    bool? isUnlockHintVisible,
    bool? isPipSupported,
    bool? isInPipMode,
    PlayerHudPopoverType? activePopover,
    bool clearActivePopover = false,
    PlayerHudGestureIndicatorData? gestureIndicator,
    bool clearGestureIndicator = false,
    int? accumulatedSeekSeconds,
    PlayerVideoFitMode? zoomFeedbackFitMode,
    bool clearZoomFeedbackFitMode = false,
    Iterable<JellyfinMediaSegment>? mediaSegments,
    JellyfinMediaSegment? activeSkipSegment,
    bool clearActiveSkipSegment = false,
    JellyfinNextEpisodeTarget? previousEpisode,
    bool clearPreviousEpisode = false,
    JellyfinNextEpisodeTarget? nextEpisode,
    bool clearNextEpisode = false,
    bool? isUpNextVisible,
    int? upNextCountdownSeconds,
    bool? isUpNextCancelled,
    bool? isCastFeatureEnabled,
    bool? isCastVpnRelayEnabled,
    bool? isCastSupported,
    bool? isVpnTransportActive,
    bool? isVpnCastRelayActive,
    CastSessionState? castSessionState,
    Iterable<CastDeviceDescriptor>? discoveredCastDevices,
    bool? isCastPickerOpen,
    bool? isCastScanning,
    PlayerTransientNoticeKind? castErrorKind,
    bool clearCastErrorKind = false,
    PlayerSessionErrorKind? errorKind,
    bool clearError = false,
    String? errorTechnicalMessage,
  }) {
    return PlayerSessionViewState(
      activeIntent: activeIntent ?? this.activeIntent,
      isInitializing: isInitializing ?? this.isInitializing,
      isAwaitingFirstFrame: isAwaitingFirstFrame ?? this.isAwaitingFirstFrame,
      isAwaitingVideoLoad: isAwaitingVideoLoad ?? this.isAwaitingVideoLoad,
      engineState: engineState ?? this.engineState,
      playbackInfo: clearPlaybackInfo
          ? null
          : (playbackInfo ?? this.playbackInfo),
      activeSource: clearActiveSource
          ? null
          : (activeSource ?? this.activeSource),
      selectedQualityPreset: clearSelectedQualityPreset
          ? null
          : (selectedQualityPreset ?? this.selectedQualityPreset),
      isSwitchingStream: isSwitchingStream ?? this.isSwitchingStream,
      transientNoticeKind: clearTransientNoticeKind
          ? null
          : (transientNoticeKind ?? this.transientNoticeKind),
      activeAudioStreamIndex: clearActiveAudioStreamIndex
          ? null
          : (activeAudioStreamIndex ?? this.activeAudioStreamIndex),
      activeSubtitleStreamIndex: clearActiveSubtitleStreamIndex
          ? null
          : (activeSubtitleStreamIndex ?? this.activeSubtitleStreamIndex),
      videoFitMode: videoFitMode ?? this.videoFitMode,
      playbackSpeed: playbackSpeed ?? this.playbackSpeed,
      isHudVisible: isHudVisible ?? this.isHudVisible,
      isScrubbing: isScrubbing ?? this.isScrubbing,
      scrubPreviewPosition: clearScrubPreviewPosition
          ? null
          : (scrubPreviewPosition ?? this.scrubPreviewPosition),
      isControlsLocked: isControlsLocked ?? this.isControlsLocked,
      isUnlockHintVisible: isUnlockHintVisible ?? this.isUnlockHintVisible,
      isPipSupported: isPipSupported ?? this.isPipSupported,
      isInPipMode: isInPipMode ?? this.isInPipMode,
      activePopover: clearActivePopover
          ? null
          : (activePopover ?? this.activePopover),
      gestureIndicator: clearGestureIndicator
          ? null
          : (gestureIndicator ?? this.gestureIndicator),
      accumulatedSeekSeconds:
          accumulatedSeekSeconds ?? this.accumulatedSeekSeconds,
      zoomFeedbackFitMode: clearZoomFeedbackFitMode
          ? null
          : (zoomFeedbackFitMode ?? this.zoomFeedbackFitMode),
      mediaSegments: mediaSegments ?? this.mediaSegments,
      activeSkipSegment: clearActiveSkipSegment
          ? null
          : (activeSkipSegment ?? this.activeSkipSegment),
      previousEpisode: clearPreviousEpisode
          ? null
          : (previousEpisode ?? this.previousEpisode),
      nextEpisode: clearNextEpisode ? null : (nextEpisode ?? this.nextEpisode),
      isUpNextVisible: isUpNextVisible ?? this.isUpNextVisible,
      upNextCountdownSeconds:
          upNextCountdownSeconds ?? this.upNextCountdownSeconds,
      isUpNextCancelled: isUpNextCancelled ?? this.isUpNextCancelled,
      isCastFeatureEnabled: isCastFeatureEnabled ?? this.isCastFeatureEnabled,
      isCastVpnRelayEnabled:
          isCastVpnRelayEnabled ?? this.isCastVpnRelayEnabled,
      isCastSupported: isCastSupported ?? this.isCastSupported,
      isVpnTransportActive: isVpnTransportActive ?? this.isVpnTransportActive,
      isVpnCastRelayActive: isVpnCastRelayActive ?? this.isVpnCastRelayActive,
      castSessionState: castSessionState ?? this.castSessionState,
      discoveredCastDevices:
          discoveredCastDevices ?? this.discoveredCastDevices,
      isCastPickerOpen: isCastPickerOpen ?? this.isCastPickerOpen,
      isCastScanning: isCastScanning ?? this.isCastScanning,
      castErrorKind: clearCastErrorKind
          ? null
          : (castErrorKind ?? this.castErrorKind),
      errorKind: clearError ? null : (errorKind ?? this.errorKind),
      errorTechnicalMessage: clearError
          ? null
          : (errorTechnicalMessage ?? this.errorTechnicalMessage),
    );
  }
}

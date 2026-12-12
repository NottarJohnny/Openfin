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
    this.errorKind,
    this.errorTechnicalMessage,
  }) : mediaSegments = List<JellyfinMediaSegment>.unmodifiable(mediaSegments);

  /// Active movie or TV episode playback intent.
  final MediaPlaybackIntent activeIntent;

  /// Whether initial `PlaybackInfo` negotiation or stream opening is underway.
  final bool isInitializing;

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

  /// Categorized fatal error kind, or `null` when healthy.
  final PlayerSessionErrorKind? errorKind;

  /// Optional technical diagnostic message for [errorKind].
  final String? errorTechnicalMessage;

  /// Effective playback position (prefers [scrubPreviewPosition] while
  /// scrubbing).
  Duration get effectivePosition =>
      scrubPreviewPosition ?? engineState?.position ?? Duration.zero;

  /// Effective media duration (falls back to `activeSource.runTimeTicks` before
  /// the engine reports duration).
  Duration get effectiveDuration {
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

  /// Effective buffered playback position reported by the engine.
  Duration get effectiveBufferedPosition =>
      engineState?.bufferedPosition ?? Duration.zero;

  /// Returns `true` when video playback is actively playing.
  bool get isPlaying => engineState?.isPlaying ?? false;

  /// Returns `true` when the player is initializing, switching streams, or
  /// buffering.
  bool get isBuffering =>
      isInitializing ||
      isSwitchingStream ||
      (engineState?.isBuffering ?? false);

  /// Returns a copy of this state with selectively overridden fields.
  PlayerSessionViewState copyWith({
    MediaPlaybackIntent? activeIntent,
    bool? isInitializing,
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
    PlayerSessionErrorKind? errorKind,
    bool clearError = false,
    String? errorTechnicalMessage,
  }) {
    return PlayerSessionViewState(
      activeIntent: activeIntent ?? this.activeIntent,
      isInitializing: isInitializing ?? this.isInitializing,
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
      errorKind: clearError ? null : (errorKind ?? this.errorKind),
      errorTechnicalMessage: clearError
          ? null
          : (errorTechnicalMessage ?? this.errorTechnicalMessage),
    );
  }
}

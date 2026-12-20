import 'package:flutter/foundation.dart';

import 'player_hud_cast_data.dart';
import 'player_hud_feedback_pill_data.dart';
import 'player_hud_gesture_indicator_data.dart';
import 'player_hud_popover_option_data.dart';
import 'player_hud_popover_type.dart';
import 'player_hud_up_next_data.dart';
import 'player_timeline_progress_data.dart';

/// Pure-UI headless contract consumed by all injectable video player HUD
/// variants registered under `ComponentSlotIds.videoPlayerHud` (such as the
/// default `LiquidGlassPlayerHudWidget`).
///
/// Strictly domain-agnostic: carries only formatted display strings, numeric
/// progress ratios, localized tooltips, and callbacks so HUD variants remain
/// 100% decoupled from `openfin_core` and `feature_player`.
@immutable
final class PlayerHudContract {
  /// Creates an immutable [PlayerHudContract].
  const PlayerHudContract({
    required this.title,
    required this.isHudVisible,
    required this.isPlaying,
    required this.isBuffering,
    required this.isControlsLocked,
    required this.isUnlockHintVisible,
    required this.isPipSupported,
    required this.progressFraction,
    required this.bufferedFraction,
    required this.elapsedLabel,
    required this.remainingLabel,
    required this.backTooltip,
    required this.playTooltip,
    required this.pauseTooltip,
    required this.rewindTooltip,
    required this.forwardTooltip,
    required this.lockTooltip,
    required this.unlockTooltip,
    required this.pipTooltip,
    required this.qualityTooltip,
    required this.audioTooltip,
    required this.subtitlesTooltip,
    required this.moreTooltip,
    required this.controlsLockedMessage,
    required this.onBack,
    required this.onTogglePlayPause,
    required this.onRewind10,
    required this.onForward10,
    required this.onToggleLock,
    required this.onTapLockedScreen,
    required this.onScrubStart,
    required this.onScrubUpdate,
    required this.onScrubEnd,
    required this.onSelectPopover,
    required this.onDismissPopover,
    this.onEnterPip,
    this.activePopover,
    this.activePopoverTitle,
    this.activePopoverOptions = const <PlayerHudPopoverOptionData>[],
    this.gestureIndicator,
    this.feedbackPill,
    this.skipSegmentLabel,
    this.onSkipSegment,
    this.upNext,
    this.showEpisodeNavigation = false,
    this.previousEpisodeTooltip,
    this.nextEpisodeTooltip,
    this.onPreviousEpisode,
    this.onNextEpisode,
    this.transientNoticeMessage,
    this.transientNoticeDismissTooltip,
    this.onDismissTransientNotice,
    this.castData,
    this.subtitleBadgeLabel,
    this.isMinimalTrailerMode = false,
    this.isMuted = false,
    this.muteTooltip,
    this.unmuteTooltip,
    this.onToggleMute,
    this.timelineProgressListenable,
  });

  /// Formatted media title (`SxxExx — Episode Title` for TV episodes or movie
  /// title).
  final String title;

  /// Whether the full HUD chrome (top bar, center controls, bottom bar) is
  /// currently visible. When `false`, zero HUD blur layers are mounted.
  final bool isHudVisible;

  /// Whether video playback is currently active.
  final bool isPlaying;

  /// Whether the stream is currently buffering.
  final bool isBuffering;

  /// Whether Control Lock is engaged.
  final bool isControlsLocked;

  /// Whether the temporary Unlock button is visible while [isControlsLocked]
  /// is `true`.
  final bool isUnlockHintVisible;

  /// Whether the PiP round icon button should be shown in the Top Bar.
  final bool isPipSupported;

  /// Normalized playback progress (`0.0`–`1.0`).
  final double progressFraction;

  /// Normalized buffered range (`0.0`–`1.0`).
  final double bufferedFraction;

  /// Formatted elapsed timestamp (for example `12:34` or `1:02:15`).
  final String elapsedLabel;

  /// Formatted remaining timestamp (for example `-45:12`).
  final String remainingLabel;

  /// Localized tooltip for the Back/Close round button.
  final String backTooltip;

  /// Localized tooltip for the Play round button.
  final String playTooltip;

  /// Localized tooltip for the Pause round button.
  final String pauseTooltip;

  /// Localized tooltip for the `-10s` round button.
  final String rewindTooltip;

  /// Localized tooltip for the `+10s` round button.
  final String forwardTooltip;

  /// Localized tooltip for the Lock Controls round button.
  final String lockTooltip;

  /// Localized tooltip for the Unlock Controls round button.
  final String unlockTooltip;

  /// Localized tooltip for the Picture-in-Picture round button.
  final String pipTooltip;

  /// Localized tooltip for the Quality round button.
  final String qualityTooltip;

  /// Localized tooltip for the Audio tracks round button.
  final String audioTooltip;

  /// Localized tooltip for the Subtitles round button.
  final String subtitlesTooltip;

  /// Localized tooltip for the More (`⋮`) round button.
  final String moreTooltip;

  /// Localized message shown alongside the temporary Unlock button.
  final String controlsLockedMessage;

  /// Invoked when the user taps Back/Close.
  final VoidCallback onBack;

  /// Invoked when the user taps Play/Pause.
  final VoidCallback onTogglePlayPause;

  /// Invoked when the user taps `-10s`.
  final VoidCallback onRewind10;

  /// Invoked when the user taps `+10s`.
  final VoidCallback onForward10;

  /// Invoked when the user toggles Control Lock on or off.
  final VoidCallback onToggleLock;

  /// Invoked when the user taps anywhere while Control Lock is active.
  final VoidCallback onTapLockedScreen;

  /// Optional callback invoked when the user taps the PiP round button.
  final VoidCallback? onEnterPip;

  /// Invoked when the user begins dragging the timeline scrubber.
  final VoidCallback onScrubStart;

  /// Invoked continuously with the normalized target ratio (`0.0`–`1.0`) while
  /// dragging the timeline scrubber.
  final ValueChanged<double> onScrubUpdate;

  /// Invoked with the final normalized ratio (`0.0`–`1.0`) when releasing the
  /// timeline scrubber.
  final ValueChanged<double> onScrubEnd;

  /// Invoked when the user taps one of the bottom-right cluster buttons.
  final ValueChanged<PlayerHudPopoverType> onSelectPopover;

  /// Invoked when the user dismisses the active popover menu.
  final VoidCallback onDismissPopover;

  /// Currently open anchored popover type, or `null` when closed.
  final PlayerHudPopoverType? activePopover;

  /// Localized header title displayed inside the active popover menu.
  final String? activePopoverTitle;

  /// Selectable options rendered inside the active popover menu.
  final List<PlayerHudPopoverOptionData> activePopoverOptions;

  /// Optional vertical brightness/volume gesture indicator payload.
  final PlayerHudGestureIndicatorData? gestureIndicator;

  /// Optional transient seek/zoom feedback pill payload.
  final PlayerHudFeedbackPillData? feedbackPill;

  /// Optional localized skip segment pill label (`Skip Intro`, `Skip Outro`,
  /// `Skip Recap`).
  final String? skipSegmentLabel;

  /// Optional callback invoked when the user taps the skip segment pill.
  final VoidCallback? onSkipSegment;

  /// Optional Up Next card payload displayed during Outro / final 15 seconds.
  final PlayerHudUpNextData? upNext;

  /// Whether Previous/Next episode navigation buttons should be rendered in
  /// the bottom action row (`true` for TV series episodes, `false` for movies).
  final bool showEpisodeNavigation;

  /// Localized tooltip and accessibility label for the Previous Episode button.
  final String? previousEpisodeTooltip;

  /// Localized tooltip and accessibility label for the Next Episode button.
  final String? nextEpisodeTooltip;

  /// Callback invoked when the user taps Previous Episode, or `null` when
  /// disabled (for example on `S01E01` or a Special).
  final VoidCallback? onPreviousEpisode;

  /// Callback invoked when the user taps Next Episode, or `null` when
  /// disabled (for example on the final episode or a Special).
  final VoidCallback? onNextEpisode;

  /// Optional localized transient notice banner message displayed at top-center
  /// (for example quality/version rollback feedback).
  final String? transientNoticeMessage;

  /// Optional localized tooltip for dismissing [transientNoticeMessage].
  final String? transientNoticeDismissTooltip;

  /// Optional callback invoked when the user dismisses
  /// [transientNoticeMessage].
  final VoidCallback? onDismissTransientNotice;

  /// Optional top-right Cast button state and action callback.
  final PlayerHudCastData? castData;

  /// Optional compact badge label rendered beside [title] in the Top Bar
  /// (for example localized `Trailer` / `Bande-annonce`).
  final String? subtitleBadgeLabel;

  /// When `true`, renders the minimal trailer HUD layout (hiding Control Lock,
  /// PiP, Cast, and Quality/Audio/Subtitles/More popovers while exposing a
  /// compact Mute/Unmute round toggle in the Bottom Bar).
  final bool isMinimalTrailerMode;

  /// Whether fullscreen trailer audio is currently muted (used when
  /// [isMinimalTrailerMode] is `true`).
  final bool isMuted;

  /// Localized tooltip for muting fullscreen trailer audio.
  final String? muteTooltip;

  /// Localized tooltip for unmuting fullscreen trailer audio.
  final String? unmuteTooltip;

  /// Callback invoked when the user taps the fullscreen Mute/Unmute toggle.
  final VoidCallback? onToggleMute;

  /// Optional decoupled timeline progress stream driving
  /// `PlayerTimelineScrubberWidget` via `ValueListenableBuilder` without
  /// rebuilding the enclosing player page on every playback tick.
  ///
  /// When `null`, HUD variants fall back cleanly to [progressFraction],
  /// [bufferedFraction], [elapsedLabel], and [remainingLabel].
  final ValueListenable<PlayerTimelineProgressData>? timelineProgressListenable;
}

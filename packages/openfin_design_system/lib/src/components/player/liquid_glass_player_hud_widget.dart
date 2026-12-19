import 'package:material_ui/material_ui.dart';

import '../../tokens/openfin_spacing.dart';
import 'player_anchored_popover_menu_widget.dart';
import 'player_bottom_bar_widget.dart';
import 'player_buffering_indicator_widget.dart';
import 'player_center_controls_widget.dart';
import 'player_feedback_pill_widget.dart';
import 'player_gesture_level_indicator_widget.dart';
import 'player_hud_contract.dart';
import 'player_hud_feedback_pill_data.dart';
import 'player_hud_gesture_indicator_data.dart';
import 'player_hud_popover_type.dart';
import 'player_hud_up_next_data.dart';
import 'player_locked_overlay_widget.dart';
import 'player_skip_segment_pill_widget.dart';
import 'player_top_bar_widget.dart';
import 'player_transient_notice_widget.dart';
import 'player_up_next_card_widget.dart';

/// Default injectable fullscreen video player HUD variant registered under
/// `ComponentVariantIds.playerHudLiquidGlass` for
/// `ComponentSlotIds.videoPlayerHud`.
///
/// ### GPU Blur Budget & Auto-Hide Invariants
/// - When `contract.isHudVisible == false` (auto-hidden) and no transient
///   gesture/skip/Up Next overlay is active, **zero** `BackdropFilter` widgets
///   are mounted in the tree for maximum video frame rate.
/// - When the HUD is visible, top/bottom readability scrims use GPU-cheap
///   [LinearGradient] (`0` blur layers), secondary circular buttons use
///   translucent tinted surfaces (`enableBlur: false`), the single primary
///   centered Play/Pause button renders Layer 1 Liquid Glass blur, and an open
///   anchored popover or overlay card renders Layer 2 (strictly within the
///   `<= 2` active `BackdropFilter` budget).
final class LiquidGlassPlayerHudWidget extends StatefulWidget {
  /// Creates a [LiquidGlassPlayerHudWidget] driven by [contract].
  const LiquidGlassPlayerHudWidget({required this.contract, super.key});

  /// Pure-UI HUD state and callback contract.
  final PlayerHudContract contract;

  @override
  State<LiquidGlassPlayerHudWidget> createState() =>
      _LiquidGlassPlayerHudWidgetState();
}

final class _LiquidGlassPlayerHudWidgetState
    extends State<LiquidGlassPlayerHudWidget> {
  /// Subtle top readability gradient stop height (`120dp`).
  static const double _topScrimHeight = 120.0;

  /// Top gradient scrim peak opacity for HUD title legibility.
  static const double _topScrimPeakAlpha = 0.72;

  /// Subtle bottom readability gradient stop height (`156dp`).
  static const double _bottomScrimHeight = 156.0;

  /// Bottom gradient scrim peak opacity for timeline and button legibility.
  static const double _bottomScrimPeakAlpha = 0.78;

  /// Bottom offset lifting the Skip Segment pill and Up Next card cleanly
  /// above the bottom HUD bar when controls are visible.
  static const double _overlayOffsetWithHud = 124.0;

  /// Bottom offset when the full HUD is hidden.
  static const double _overlayOffsetHiddenHud = OpenfinSpacing.large;

  /// Top offset placing transient notices below the top HUD bar when visible.
  static const double _transientNoticeOffsetWithHud = 72.0;

  final LayerLink _qualityAnchorLink = LayerLink();
  final LayerLink _audioAnchorLink = LayerLink();
  final LayerLink _subtitlesAnchorLink = LayerLink();
  final LayerLink _moreAnchorLink = LayerLink();

  @override
  Widget build(BuildContext context) {
    final PlayerHudContract contract = widget.contract;

    if (contract.isControlsLocked) {
      return PlayerLockedOverlayWidget(
        isUnlockHintVisible: contract.isUnlockHintVisible,
        unlockTooltip: contract.unlockTooltip,
        lockedMessage: contract.controlsLockedMessage,
        onTapScreen: contract.onTapLockedScreen,
        onUnlock: contract.onToggleLock,
        isBuffering: contract.isBuffering,
      );
    }

    final PlayerHudGestureIndicatorData? gestureIndicator =
        contract.gestureIndicator;
    final PlayerHudFeedbackPillData? feedbackPill = contract.feedbackPill;
    final String? skipSegmentLabel = contract.skipSegmentLabel;
    final VoidCallback? onSkipSegment = contract.onSkipSegment;
    final PlayerHudUpNextData? upNext = contract.upNext;
    final PlayerHudPopoverType? activePopover = contract.activePopover;
    final String? transientNoticeMessage = contract.transientNoticeMessage;

    final double floatingBottomOffset = contract.isHudVisible
        ? _overlayOffsetWithHud
        : _overlayOffsetHiddenHud;

    return Stack(
      children: <Widget>[
        // Top and bottom GPU-cheap gradient readability scrims (0 blur layers),
        // mounted strictly when the full HUD is visible.
        if (contract.isHudVisible) ...<Widget>[
          Positioned(
            top: 0.0,
            left: 0.0,
            right: 0.0,
            height: _topScrimHeight,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[
                      Colors.black.withValues(alpha: _topScrimPeakAlpha),
                      Colors.black.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 0.0,
            left: 0.0,
            right: 0.0,
            height: _bottomScrimHeight,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: <Color>[
                      Colors.black.withValues(alpha: _bottomScrimPeakAlpha),
                      Colors.black.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: OpenfinSpacing.medium,
                  vertical: OpenfinSpacing.small,
                ),
                child: Column(
                  children: <Widget>[
                    PlayerTopBarWidget(
                      title: contract.title,
                      backTooltip: contract.backTooltip,
                      lockTooltip: contract.lockTooltip,
                      pipTooltip: contract.pipTooltip,
                      isPipSupported: contract.isPipSupported,
                      onBack: contract.onBack,
                      onLock: contract.onToggleLock,
                      onEnterPip: contract.onEnterPip,
                      castData: contract.castData,
                      subtitleBadgeLabel: contract.subtitleBadgeLabel,
                      isMinimalTrailerMode: contract.isMinimalTrailerMode,
                    ),
                    Expanded(
                      child: PlayerCenterControlsWidget(
                        isPlaying: contract.isPlaying,
                        isBuffering: contract.isBuffering,
                        playTooltip: contract.playTooltip,
                        pauseTooltip: contract.pauseTooltip,
                        rewindTooltip: contract.rewindTooltip,
                        forwardTooltip: contract.forwardTooltip,
                        onTogglePlayPause: contract.onTogglePlayPause,
                        onRewind10: contract.onRewind10,
                        onForward10: contract.onForward10,
                      ),
                    ),
                    PlayerBottomBarWidget(
                      progressFraction: contract.progressFraction,
                      bufferedFraction: contract.bufferedFraction,
                      elapsedLabel: contract.elapsedLabel,
                      remainingLabel: contract.remainingLabel,
                      qualityTooltip: contract.qualityTooltip,
                      audioTooltip: contract.audioTooltip,
                      subtitlesTooltip: contract.subtitlesTooltip,
                      moreTooltip: contract.moreTooltip,
                      activePopover: activePopover,
                      qualityAnchorLink: _qualityAnchorLink,
                      audioAnchorLink: _audioAnchorLink,
                      subtitlesAnchorLink: _subtitlesAnchorLink,
                      moreAnchorLink: _moreAnchorLink,
                      onScrubStart: contract.onScrubStart,
                      onScrubUpdate: contract.onScrubUpdate,
                      onScrubEnd: contract.onScrubEnd,
                      onSelectPopover: contract.onSelectPopover,
                      showEpisodeNavigation: contract.showEpisodeNavigation,
                      previousEpisodeTooltip: contract.previousEpisodeTooltip,
                      nextEpisodeTooltip: contract.nextEpisodeTooltip,
                      onPreviousEpisode: contract.onPreviousEpisode,
                      onNextEpisode: contract.onNextEpisode,
                      isMinimalTrailerMode: contract.isMinimalTrailerMode,
                      isMuted: contract.isMuted,
                      muteTooltip: contract.muteTooltip,
                      unmuteTooltip: contract.unmuteTooltip,
                      onToggleMute: contract.onToggleMute,
                      timelineProgressListenable:
                          contract.timelineProgressListenable,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],

        // Persistent centered zero-blur buffering spinner when the HUD is
        // auto-hidden so users always see loading/buffering feedback while
        // single-tap gestures continue passing through to toggle the HUD.
        if (!contract.isHudVisible && contract.isBuffering)
          const Positioned.fill(
            child: IgnorePointer(
              child: Center(child: PlayerBufferingIndicatorWidget()),
            ),
          ),

        // Floating Skip Segment pill (Intro / Outro / Recap), suppressed while
        // the Up Next card or a popover menu occupies the bottom-right corner.
        if (skipSegmentLabel != null &&
            onSkipSegment != null &&
            upNext == null &&
            activePopover == null)
          Positioned(
            right: OpenfinSpacing.large,
            bottom: floatingBottomOffset,
            child: SafeArea(
              top: false,
              left: false,
              child: PlayerSkipSegmentPillWidget(
                label: skipSegmentLabel,
                onPressed: onSkipSegment,
              ),
            ),
          ),

        // Floating Up Next card (Outro / final 15 seconds / completion).
        if (upNext != null && activePopover == null)
          Positioned(
            right: OpenfinSpacing.large,
            bottom: floatingBottomOffset,
            child: SafeArea(
              top: false,
              left: false,
              child: PlayerUpNextCardWidget(data: upNext),
            ),
          ),

        // Transient brightness/volume vertical Liquid Glass level bar (works
        // even when the full HUD is auto-hidden).
        if (gestureIndicator != null)
          Positioned.fill(
            child: IgnorePointer(
              child: SafeArea(
                child: PlayerGestureLevelIndicatorWidget(
                  data: gestureIndicator,
                ),
              ),
            ),
          ),

        // Transient double-tap seek accumulation or pinch-to-zoom feedback pill.
        if (feedbackPill != null)
          Positioned.fill(
            child: IgnorePointer(
              child: SafeArea(
                child: PlayerFeedbackPillWidget(data: feedbackPill),
              ),
            ),
          ),

        // Transient non-fatal stream notice banner (for example quality or
        // version switch rollback), spatially disjoint from bottom controls.
        if (transientNoticeMessage != null && transientNoticeMessage.isNotEmpty)
          Positioned(
            top: contract.isHudVisible
                ? _transientNoticeOffsetWithHud
                : OpenfinSpacing.medium,
            left: OpenfinSpacing.medium,
            right: OpenfinSpacing.medium,
            child: SafeArea(
              bottom: false,
              child: Center(
                child: PlayerTransientNoticeWidget(
                  message: transientNoticeMessage,
                  dismissTooltip: contract.transientNoticeDismissTooltip,
                  onDismiss: contract.onDismissTransientNotice,
                ),
              ),
            ),
          ),

        // Unified Liquid Glass popover anchored to the triggering bottom-right
        // round button (`bottomRight` of popover aligned to `topRight` of
        // trigger button).
        if (contract.isHudVisible && activePopover != null)
          Positioned.fill(
            child: PlayerAnchoredPopoverMenuWidget(
              anchorLink: _resolveAnchorLink(activePopover),
              title: contract.activePopoverTitle ?? '',
              options: contract.activePopoverOptions,
              onDismiss: contract.onDismissPopover,
            ),
          ),
      ],
    );
  }

  LayerLink _resolveAnchorLink(PlayerHudPopoverType popoverType) {
    return switch (popoverType) {
      PlayerHudPopoverType.quality => _qualityAnchorLink,
      PlayerHudPopoverType.audio => _audioAnchorLink,
      PlayerHudPopoverType.subtitles => _subtitlesAnchorLink,
      PlayerHudPopoverType.more => _moreAnchorLink,
    };
  }
}

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../tokens/openfin_spacing.dart';
import 'player_hud_popover_type.dart';
import 'player_round_icon_button_widget.dart';
import 'player_timeline_progress_data.dart';
import 'player_timeline_scrubber_widget.dart';

/// Bottom bar of the Liquid Glass video player HUD combining the interactive
/// [PlayerTimelineScrubberWidget] and the bottom-right round icon action
/// cluster (**Quality**, **Audio**, **Subtitles**, **More `⋮`**).
///
/// Each cluster button is wrapped in a [CompositedTransformTarget] bound to its
/// dedicated [LayerLink] so `PlayerAnchoredPopoverMenuWidget` aligns its
/// bottom-right corner directly with the top-right corner of the active button.
final class PlayerBottomBarWidget extends StatelessWidget {
  /// Creates a [PlayerBottomBarWidget].
  const PlayerBottomBarWidget({
    required this.progressFraction,
    required this.bufferedFraction,
    required this.elapsedLabel,
    required this.remainingLabel,
    required this.qualityTooltip,
    required this.audioTooltip,
    required this.subtitlesTooltip,
    required this.moreTooltip,
    required this.activePopover,
    required this.qualityAnchorLink,
    required this.audioAnchorLink,
    required this.subtitlesAnchorLink,
    required this.moreAnchorLink,
    required this.onScrubStart,
    required this.onScrubUpdate,
    required this.onScrubEnd,
    required this.onSelectPopover,
    this.showEpisodeNavigation = false,
    this.previousEpisodeTooltip,
    this.nextEpisodeTooltip,
    this.onPreviousEpisode,
    this.onNextEpisode,
    this.isMinimalTrailerMode = false,
    this.isMuted = false,
    this.muteTooltip,
    this.unmuteTooltip,
    this.onToggleMute,
    this.timelineProgressListenable,
    super.key,
  });

  /// Normalized playback progress (`0.0`–`1.0`).
  final double progressFraction;

  /// Normalized buffered range (`0.0`–`1.0`).
  final double bufferedFraction;

  /// Formatted elapsed timestamp.
  final String elapsedLabel;

  /// Formatted remaining timestamp.
  final String remainingLabel;

  /// Localized tooltip for the Quality button.
  final String qualityTooltip;

  /// Localized tooltip for the Audio tracks button.
  final String audioTooltip;

  /// Localized tooltip for the Subtitles button.
  final String subtitlesTooltip;

  /// Localized tooltip for the More (`⋮`) button.
  final String moreTooltip;

  /// Currently open anchored popover, or `null` when closed.
  final PlayerHudPopoverType? activePopover;

  /// Anchor link bound to the Quality round button.
  final LayerLink qualityAnchorLink;

  /// Anchor link bound to the Audio round button.
  final LayerLink audioAnchorLink;

  /// Anchor link bound to the Subtitles round button.
  final LayerLink subtitlesAnchorLink;

  /// Anchor link bound to the More (`⋮`) round button.
  final LayerLink moreAnchorLink;

  /// Invoked when scrubbing begins.
  final VoidCallback onScrubStart;

  /// Invoked continuously during scrubbing.
  final ValueChanged<double> onScrubUpdate;

  /// Invoked when scrubbing ends.
  final ValueChanged<double> onScrubEnd;

  /// Invoked when any bottom-right cluster button is tapped.
  final ValueChanged<PlayerHudPopoverType> onSelectPopover;

  /// Whether Previous/Next episode buttons should be rendered on the left of
  /// the bottom action row (`true` for TV series episodes, `false` for movies).
  final bool showEpisodeNavigation;

  /// Localized tooltip for the Previous Episode button.
  final String? previousEpisodeTooltip;

  /// Localized tooltip for the Next Episode button.
  final String? nextEpisodeTooltip;

  /// Callback invoked when the user taps Previous Episode, or `null` when
  /// disabled.
  final VoidCallback? onPreviousEpisode;

  /// Callback invoked when the user taps Next Episode, or `null` when disabled.
  final VoidCallback? onNextEpisode;

  /// When `true`, replaces the Quality/Audio/Subtitles/More popover cluster
  /// with a single compact Mute/Unmute toggle button.
  final bool isMinimalTrailerMode;

  /// Whether fullscreen trailer audio is currently muted.
  final bool isMuted;

  /// Localized tooltip for muting trailer audio.
  final String? muteTooltip;

  /// Localized tooltip for unmuting trailer audio.
  final String? unmuteTooltip;

  /// Callback invoked when the user taps the fullscreen Mute/Unmute button.
  final VoidCallback? onToggleMute;

  /// Optional decoupled progress listenable updating only
  /// [PlayerTimelineScrubberWidget] on playback ticks.
  final ValueListenable<PlayerTimelineProgressData>? timelineProgressListenable;

  @override
  Widget build(BuildContext context) {
    final ValueListenable<PlayerTimelineProgressData>? progressListenable =
        timelineProgressListenable;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (progressListenable != null)
          ValueListenableBuilder<PlayerTimelineProgressData>(
            valueListenable: progressListenable,
            builder:
                (
                  BuildContext _,
                  PlayerTimelineProgressData progressData,
                  Widget? _,
                ) {
                  return PlayerTimelineScrubberWidget(
                    progressFraction: progressData.progressFraction,
                    bufferedFraction: progressData.bufferedFraction,
                    elapsedLabel: progressData.elapsedLabel,
                    remainingLabel: progressData.remainingLabel,
                    onScrubStart: onScrubStart,
                    onScrubUpdate: onScrubUpdate,
                    onScrubEnd: onScrubEnd,
                  );
                },
          )
        else
          PlayerTimelineScrubberWidget(
            progressFraction: progressFraction,
            bufferedFraction: bufferedFraction,
            elapsedLabel: elapsedLabel,
            remainingLabel: remainingLabel,
            onScrubStart: onScrubStart,
            onScrubUpdate: onScrubUpdate,
            onScrubEnd: onScrubEnd,
          ),
        const SizedBox(height: OpenfinSpacing.extraExtraSmall),
        Row(
          mainAxisAlignment: showEpisodeNavigation
              ? MainAxisAlignment.spaceBetween
              : MainAxisAlignment.end,
          children: <Widget>[
            if (showEpisodeNavigation) ...<Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  PlayerRoundIconButtonWidget(
                    key: const ValueKey<String>(
                      'player_previous_episode_button',
                    ),
                    icon: Icons.skip_previous_rounded,
                    tooltip: previousEpisodeTooltip ?? '',
                    onPressed: onPreviousEpisode,
                  ),
                  const SizedBox(width: OpenfinSpacing.extraSmall),
                  PlayerRoundIconButtonWidget(
                    key: const ValueKey<String>('player_next_episode_button'),
                    icon: Icons.skip_next_rounded,
                    tooltip: nextEpisodeTooltip ?? '',
                    onPressed: onNextEpisode,
                  ),
                ],
              ),
              const Spacer(),
            ],
            if (isMinimalTrailerMode) ...<Widget>[
              PlayerRoundIconButtonWidget(
                key: const ValueKey<String>('trailer_player_mute_button'),
                icon: isMuted
                    ? Icons.volume_off_rounded
                    : Icons.volume_up_rounded,
                tooltip: isMuted ? (unmuteTooltip ?? '') : (muteTooltip ?? ''),
                isActive: isMuted,
                onPressed: onToggleMute,
              ),
            ] else ...<Widget>[
              CompositedTransformTarget(
                link: qualityAnchorLink,
                child: PlayerRoundIconButtonWidget(
                  icon: Icons.high_quality_rounded,
                  tooltip: qualityTooltip,
                  isActive: activePopover == PlayerHudPopoverType.quality,
                  onPressed: () =>
                      onSelectPopover(PlayerHudPopoverType.quality),
                ),
              ),
              const SizedBox(width: OpenfinSpacing.extraSmall),
              CompositedTransformTarget(
                link: audioAnchorLink,
                child: PlayerRoundIconButtonWidget(
                  icon: Icons.audiotrack_rounded,
                  tooltip: audioTooltip,
                  isActive: activePopover == PlayerHudPopoverType.audio,
                  onPressed: () => onSelectPopover(PlayerHudPopoverType.audio),
                ),
              ),
              const SizedBox(width: OpenfinSpacing.extraSmall),
              CompositedTransformTarget(
                link: subtitlesAnchorLink,
                child: PlayerRoundIconButtonWidget(
                  icon: Icons.subtitles_rounded,
                  tooltip: subtitlesTooltip,
                  isActive: activePopover == PlayerHudPopoverType.subtitles,
                  onPressed: () =>
                      onSelectPopover(PlayerHudPopoverType.subtitles),
                ),
              ),
              const SizedBox(width: OpenfinSpacing.extraSmall),
              CompositedTransformTarget(
                link: moreAnchorLink,
                child: PlayerRoundIconButtonWidget(
                  icon: Icons.more_vert_rounded,
                  tooltip: moreTooltip,
                  isActive: activePopover == PlayerHudPopoverType.more,
                  onPressed: () => onSelectPopover(PlayerHudPopoverType.more),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

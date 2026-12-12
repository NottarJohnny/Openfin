import 'package:material_ui/material_ui.dart';

import '../../tokens/openfin_spacing.dart';
import 'player_hud_popover_type.dart';
import 'player_round_icon_button_widget.dart';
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

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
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
          mainAxisAlignment: MainAxisAlignment.end,
          children: <Widget>[
            CompositedTransformTarget(
              link: qualityAnchorLink,
              child: PlayerRoundIconButtonWidget(
                icon: Icons.high_quality_rounded,
                tooltip: qualityTooltip,
                isActive: activePopover == PlayerHudPopoverType.quality,
                onPressed: () => onSelectPopover(PlayerHudPopoverType.quality),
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
        ),
      ],
    );
  }
}

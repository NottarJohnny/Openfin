import 'package:material_ui/material_ui.dart';

import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_spacing.dart';
import '../surfaces/glass_surface_widget.dart';
import 'player_hud_popover_option_data.dart';
import 'player_popover_option_tile_widget.dart';

/// Unified Liquid Glass popover menu shared by all four bottom-right player
/// controls (**Quality**, **Audio**, **Subtitles**, and **More `⋮`**).
///
/// ### Anchoring Geometry Invariant
/// Uses [CompositedTransformFollower] with `targetAnchor: Alignment.topRight`
/// and `followerAnchor: Alignment.bottomRight` plus a vertical gap of
/// `-OpenfinSpacing.extraSmall` (`-8dp`). This mathematically aligns the
/// popover's **bottom-right corner** with the **top-right corner** of the
/// triggering round icon button across all landscape and tablet screen sizes.
final class PlayerAnchoredPopoverMenuWidget extends StatelessWidget {
  /// Creates a [PlayerAnchoredPopoverMenuWidget].
  const PlayerAnchoredPopoverMenuWidget({
    required this.anchorLink,
    required this.title,
    required this.options,
    required this.onDismiss,
    super.key,
  });

  /// Fixed optical popover width (`260dp`) accommodating track names and codec
  /// metadata cleanly without covering the video center.
  static const double popoverWidth = 260.0;

  /// Maximum popover height (`240dp`) before internal vertical scrolling kicks
  /// in on compact landscape phones.
  static const double popoverMaxHeight = 240.0;

  /// `LayerLink` attached to the triggering button's `CompositedTransformTarget`.
  final LayerLink anchorLink;

  /// Localized header label displayed at the top of the popover.
  final String title;

  /// Selectable options rendered inside the scrollable menu body.
  final List<PlayerHudPopoverOptionData> options;

  /// Invoked when the user taps outside the popover menu.
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;

    return Stack(
      children: <Widget>[
        // Full-viewport transparent tap barrier to dismiss the popover cleanly
        // when tapping anywhere outside its bounds.
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: onDismiss,
            child: const SizedBox.expand(),
          ),
        ),
        CompositedTransformFollower(
          link: anchorLink,
          showWhenUnlinked: false,
          targetAnchor: Alignment.topRight,
          followerAnchor: Alignment.bottomRight,
          offset: const Offset(0.0, -OpenfinSpacing.extraSmall),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: popoverWidth,
              maxWidth: popoverWidth,
              maxHeight: popoverMaxHeight,
            ),
            child: GlassSurfaceWidget(
              level: GlassSurfaceLevel.elevated,
              padding: const EdgeInsets.all(OpenfinSpacing.extraSmall),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      OpenfinSpacing.small,
                      OpenfinSpacing.extraExtraSmall,
                      OpenfinSpacing.small,
                      OpenfinSpacing.extraSmall,
                    ),
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Divider(
                    height: 1.0,
                    thickness: OpenfinSpacing.glassBorderWidth,
                    color: colorScheme.outlineVariant,
                  ),
                  const SizedBox(height: OpenfinSpacing.extraExtraSmall),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          for (final PlayerHudPopoverOptionData option
                              in options)
                            PlayerPopoverOptionTileWidget(option: option),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

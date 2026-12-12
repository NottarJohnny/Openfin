import 'package:material_ui/material_ui.dart';

import '../../tokens/openfin_spacing.dart';
import '../controls/glass_popover_menu_surface_widget.dart';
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
          child: GlassPopoverMenuSurfaceWidget(
            title: title,
            width: popoverWidth,
            maxHeight: popoverMaxHeight,
            customBody: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                for (final PlayerHudPopoverOptionData option in options)
                  PlayerPopoverOptionTileWidget(option: option),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

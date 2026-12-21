import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_contrast_resolver.dart';
import '../../theme/openfin_glass_theme_extension.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_motion.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../feedback/glass_status_badge_widget.dart';
import '../focus/glass_focus_frame_widget.dart';
import '../surfaces/glass_readability_scrim_widget.dart';
import '../surfaces/glass_surface_widget.dart';
import 'media_artwork_surface_widget.dart';
import 'media_carousel_item_data.dart';

/// Reusable `16:9` cinematic spotlight backdrop card used by
/// `SpotlightBackdropCarouselWidget`.
///
/// ### Performance, Contrast & Motion Invariants
/// - Strictly **zero `BackdropFilter`** (`GlassSurfaceWidget(enableBlur: false)`)
///   so horizontal carousel scrolling stays smooth across mobile and TV GPUs.
/// - Wraps all overlaid text inside [GlassReadabilityScrimWidget] and resolves
///   foreground ink via [OpenfinContrastResolver] against
///   `glassTheme.scrimBottomColor` so typography maintains WCAG 2.1 AA contrast
///   in both Dark Cinema and Warm Alabaster Cinema themes.
/// - Applies a subtle focus scale when [isFocused] toggles, automatically
///   collapsing to [OpenfinMotion.instant] when `context.isReducedMotionActive`
///   is enabled.
final class MediaSpotlightBackdropCardWidget extends StatelessWidget {
  /// Creates a [MediaSpotlightBackdropCardWidget].
  const MediaSpotlightBackdropCardWidget({
    required this.item,
    required this.isFocused,
    this.onPressed,
    this.onFocusChange,
    super.key,
  });

  /// Canonical `16:9` widescreen cinema backdrop aspect ratio.
  static const double backdropAspectRatio = 16.0 / 9.0;

  /// Subtle scale factor applied to neighboring unfocused cards in the peeking
  /// spotlight carousel.
  static const double _unfocusedScale = 0.94;

  /// Subtle opacity applied to supporting subtitle text above the dark scrim
  /// while keeping high contrast.
  static const double _subtitleForegroundAlpha = 0.86;

  /// Media item rendered by this spotlight card.
  final MediaCarouselItemData item;

  /// Whether this card is currently the centered active card in the carousel.
  final bool isFocused;

  /// Optional callback invoked when the user taps this spotlight card.
  final VoidCallback? onPressed;

  /// Optional callback notified when this spotlight card gains or loses D-Pad
  /// or keyboard focus.
  final ValueChanged<bool>? onFocusChange;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;
    final bool isReducedMotionActive = context.isReducedMotionActive;

    // Derive overlay foreground ink directly from the calibrated dark bottom
    // scrim color so contrast stays >= 4.5:1 in both Light and Dark themes.
    final Color scrimForegroundColor =
        OpenfinContrastResolver.selectAccessibleForegroundColor(
          glassTheme.scrimBottomColor,
        );
    final Color scrimSecondaryForegroundColor = scrimForegroundColor.withValues(
      alpha: _subtitleForegroundAlpha,
    );

    return AnimatedScale(
      scale: isFocused ? 1.0 : _unfocusedScale,
      duration: isReducedMotionActive
          ? OpenfinMotion.instant
          : OpenfinMotion.standard,
      curve: OpenfinMotion.standardCurve,
      child: Semantics(
        button: onPressed != null,
        selected: isFocused,
        label: item.effectiveSemanticLabel,
        child: GlassFocusFrameWidget(
          borderRadius: OpenfinRadius.large,
          onFocusChange: onFocusChange,
          child: GlassSurfaceWidget(
            level: GlassSurfaceLevel.subtle,
            enableBlur: false,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                key: ValueKey<String>('media_spotlight_card_${item.id}'),
                borderRadius: OpenfinRadius.large,
                onTap: onPressed,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    MediaArtworkSurfaceWidget(
                      imageUrl: item.effectiveBackdropImageUrl,
                      fallbackAccentColor: item.fallbackAccentColor,
                      fallbackIcon: item.fallbackIcon,
                      borderRadius: OpenfinRadius.large,
                    ),
                    GlassReadabilityScrimWidget(
                      borderRadius: OpenfinRadius.large,
                      padding: const EdgeInsets.all(OpenfinSpacing.small),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          if (item.badgeLabel != null &&
                              item.badgeLabel!.trim().isNotEmpty)
                            Align(
                              alignment: Alignment.topRight,
                              child: GlassStatusBadgeWidget(
                                label: item.badgeLabel!,
                                tone: item.badgeTone,
                              ),
                            )
                          else
                            const SizedBox.shrink(),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.titleMedium?.copyWith(
                                  color: scrimForegroundColor,
                                ),
                              ),
                              if (item.subtitle != null &&
                                  item.subtitle!.trim().isNotEmpty) ...<Widget>[
                                const SizedBox(
                                  height: OpenfinSpacing.extraExtraSmall,
                                ),
                                Text(
                                  item.subtitle!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: scrimSecondaryForegroundColor,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../feedback/glass_status_badge_widget.dart';
import '../focus/glass_focus_frame_widget.dart';
import '../surfaces/glass_surface_widget.dart';
import 'media_artwork_surface_widget.dart';
import 'media_carousel_item_data.dart';

/// Reusable `2:3` vertical media poster card used by
/// `ClassicPosterRailCarouselWidget` and future poster grids.
///
/// ### Performance & Accessibility Invariants
/// - Strictly **zero `BackdropFilter`** (`GlassSurfaceWidget(enableBlur: false)`)
///   so scrolling rails stay within Openfin's `<= 2` global blur-layer budget.
/// - Exposes a `>= 48dp` interactive tap target and composite screen-reader
///   semantics via [MediaCarouselItemData.effectiveSemanticLabel].
final class MediaPosterCardWidget extends StatelessWidget {
  /// Creates a [MediaPosterCardWidget].
  const MediaPosterCardWidget({
    required this.item,
    required this.width,
    this.onPressed,
    super.key,
  });

  /// Canonical `2:3` vertical cinema poster aspect ratio.
  static const double posterAspectRatio = 2.0 / 3.0;

  /// Media item rendered by this card.
  final MediaCarouselItemData item;

  /// Fixed horizontal width of the poster card in logical pixels.
  final double width;

  /// Optional callback invoked when the user taps this poster card.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: onPressed != null,
      label: item.effectiveSemanticLabel,
      child: SizedBox(
        width: width,
        child: GlassFocusFrameWidget(
          enableScale: true,
          child: GlassSurfaceWidget(
            level: GlassSurfaceLevel.subtle,
            enableBlur: false,
            borderRadius: OpenfinRadius.medium,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                key: ValueKey<String>('media_poster_card_${item.id}'),
                borderRadius: OpenfinRadius.medium,
                onTap: onPressed,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    AspectRatio(
                      aspectRatio: posterAspectRatio,
                      child: Stack(
                        fit: StackFit.expand,
                        children: <Widget>[
                          MediaArtworkSurfaceWidget(
                            imageUrl: item.imageUrl,
                            fallbackAccentColor: item.fallbackAccentColor,
                            fallbackIcon: item.fallbackIcon,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(OpenfinRadius.mediumValue),
                            ),
                          ),
                          if (item.badgeLabel != null &&
                              item.badgeLabel!.trim().isNotEmpty)
                            Positioned(
                              top: OpenfinSpacing.extraSmall,
                              right: OpenfinSpacing.extraSmall,
                              left: OpenfinSpacing.extraSmall,
                              child: Align(
                                alignment: Alignment.topRight,
                                child: GlassStatusBadgeWidget(
                                  label: item.badgeLabel!,
                                  tone: item.badgeTone,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(OpenfinSpacing.small),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleSmall?.copyWith(
                              color: colorScheme.onSurface,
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
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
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

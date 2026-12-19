import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_glass_theme_extension.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../feedback/glass_shimmer_box_widget.dart';
import '../feedback/glass_shimmer_scope_widget.dart';

/// Geometry-matched zero-blur shimmer skeleton list rendered while an uncached
/// TV season's episodes are loading.
final class MediaDetailEpisodesSkeletonListWidget extends StatelessWidget {
  /// Creates a [MediaDetailEpisodesSkeletonListWidget].
  const MediaDetailEpisodesSkeletonListWidget({this.itemCount = 4, super.key});

  /// Canonical `16:9` episode still aspect ratio matching
  /// `MediaDetailEpisodeCardWidget`.
  static const double _thumbnailAspectRatio = 16 / 9;

  /// Placeholder still thumbnail width (`128dp`).
  static const double _thumbnailWidth = 128.0;

  /// Placeholder title line height (`16dp`).
  static const double _titleHeight = 16.0;

  /// Placeholder metadata line height (`12dp`).
  static const double _metaHeight = 12.0;

  /// Placeholder metadata line width (`110dp`).
  static const double _metaWidth = 110.0;

  /// Number of skeleton episode cards to display.
  final int itemCount;

  @override
  Widget build(BuildContext context) {
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;
    final bool isReducedTransparencyActive =
        context.isReducedTransparencyActive;
    final Color cardFillColor = glassTheme.subtleSurface.resolveFillColor(
      isReducedTransparencyActive: isReducedTransparencyActive,
    );
    final Color cardBorderColor = glassTheme.subtleSurface.resolveBorderColor(
      isReducedTransparencyActive: isReducedTransparencyActive,
    );

    return GlassShimmerScopeWidget(
      child: Column(
        children: <Widget>[
          for (int index = 0; index < itemCount; index += 1) ...<Widget>[
            if (index > 0) const SizedBox(height: OpenfinSpacing.small),
            DecoratedBox(
              decoration: BoxDecoration(
                color: cardFillColor,
                borderRadius: OpenfinRadius.large,
                border: Border.all(color: cardBorderColor),
              ),
              child: const Padding(
                padding: EdgeInsets.all(OpenfinSpacing.small),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    SizedBox(
                      width: _thumbnailWidth,
                      child: AspectRatio(
                        aspectRatio: _thumbnailAspectRatio,
                        child: GlassShimmerBoxWidget(),
                      ),
                    ),
                    SizedBox(width: OpenfinSpacing.small),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          GlassShimmerBoxWidget(
                            width: double.infinity,
                            height: _titleHeight,
                            borderRadius: OpenfinRadius.extraSmall,
                          ),
                          SizedBox(height: OpenfinSpacing.extraSmall),
                          GlassShimmerBoxWidget(
                            width: _metaWidth,
                            height: _metaHeight,
                            borderRadius: OpenfinRadius.extraSmall,
                          ),
                          SizedBox(height: OpenfinSpacing.extraSmall),
                          GlassShimmerBoxWidget(
                            width: double.infinity,
                            height: _metaHeight,
                            borderRadius: OpenfinRadius.extraSmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

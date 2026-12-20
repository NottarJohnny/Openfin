import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../feedback/glass_shimmer_box_widget.dart';
import '../feedback/glass_shimmer_scope_widget.dart';
import 'media_detail_episodes_skeleton_list_widget.dart';

/// Geometry-matched zero-blur shimmer skeleton displayed while initial Movie
/// or Series detail metadata is loading.
final class MediaDetailSkeletonWidget extends StatelessWidget {
  /// Creates a [MediaDetailSkeletonWidget].
  const MediaDetailSkeletonWidget({
    this.showEpisodesSkeleton = false,
    super.key,
  });

  /// Canonical `2:3` poster aspect ratio.
  static const double _posterAspectRatio = 2 / 3;

  /// Placeholder poster width (`120dp`).
  static const double _posterWidth = 120.0;

  /// Placeholder title line height (`24dp`).
  static const double _titleHeight = 24.0;

  /// Placeholder pill height (`24dp`).
  static const double _pillHeight = 24.0;

  /// Placeholder primary CTA button width (`140dp`).
  static const double _primaryButtonWidth = 140.0;

  /// Placeholder synopsis line height (`14dp`).
  static const double _synopsisLineHeight = 14.0;

  /// Whether to include an episodes skeleton section below the header.
  final bool showEpisodesSkeleton;

  @override
  Widget build(BuildContext context) {
    final double dockBottomInset = context.openfinDockBottomInset;

    return GlassShimmerScopeWidget(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          OpenfinSpacing.large,
          OpenfinSpacing.large,
          OpenfinSpacing.large,
          OpenfinSpacing.large + dockBottomInset,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(
                  width: _posterWidth,
                  child: AspectRatio(
                    aspectRatio: _posterAspectRatio,
                    child: GlassShimmerBoxWidget(
                      borderRadius: OpenfinRadius.medium,
                    ),
                  ),
                ),
                SizedBox(width: OpenfinSpacing.medium),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      GlassShimmerBoxWidget(
                        width: double.infinity,
                        height: _titleHeight,
                      ),
                      SizedBox(height: OpenfinSpacing.small),
                      Wrap(
                        spacing: OpenfinSpacing.extraSmall,
                        runSpacing: OpenfinSpacing.extraSmall,
                        children: <Widget>[
                          GlassShimmerBoxWidget(
                            width: 64.0,
                            height: _pillHeight,
                            borderRadius: OpenfinRadius.pill,
                          ),
                          GlassShimmerBoxWidget(
                            width: 84.0,
                            height: _pillHeight,
                            borderRadius: OpenfinRadius.pill,
                          ),
                          GlassShimmerBoxWidget(
                            width: 56.0,
                            height: _pillHeight,
                            borderRadius: OpenfinRadius.pill,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: OpenfinSpacing.large),
            const Row(
              children: <Widget>[
                GlassShimmerBoxWidget(
                  width: _primaryButtonWidth,
                  height: OpenfinSpacing.minimumTouchTarget,
                  borderRadius: OpenfinRadius.pill,
                ),
                SizedBox(width: OpenfinSpacing.extraSmall),
                GlassShimmerBoxWidget(
                  width: OpenfinSpacing.minimumTouchTarget,
                  height: OpenfinSpacing.minimumTouchTarget,
                  borderRadius: OpenfinRadius.pill,
                ),
                SizedBox(width: OpenfinSpacing.extraSmall),
                GlassShimmerBoxWidget(
                  width: OpenfinSpacing.minimumTouchTarget,
                  height: OpenfinSpacing.minimumTouchTarget,
                  borderRadius: OpenfinRadius.pill,
                ),
              ],
            ),
            const SizedBox(height: OpenfinSpacing.large),
            const GlassShimmerBoxWidget(
              width: double.infinity,
              height: _synopsisLineHeight,
              borderRadius: OpenfinRadius.extraSmall,
            ),
            const SizedBox(height: OpenfinSpacing.extraSmall),
            const GlassShimmerBoxWidget(
              width: double.infinity,
              height: _synopsisLineHeight,
              borderRadius: OpenfinRadius.extraSmall,
            ),
            const SizedBox(height: OpenfinSpacing.extraSmall),
            const GlassShimmerBoxWidget(
              width: 220.0,
              height: _synopsisLineHeight,
              borderRadius: OpenfinRadius.extraSmall,
            ),
            if (showEpisodesSkeleton) ...<Widget>[
              const SizedBox(height: OpenfinSpacing.extraLarge),
              const MediaDetailEpisodesSkeletonListWidget(itemCount: 3),
            ],
          ],
        ),
      ),
    );
  }
}

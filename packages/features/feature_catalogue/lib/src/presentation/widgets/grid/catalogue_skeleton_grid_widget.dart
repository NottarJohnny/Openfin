import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

/// Adaptive Glass Shimmer skeleton grid mirroring the exact column count and
/// `2:3` card aspect ratio of [CataloguePosterGridWidget] during initial load.
final class CatalogueSkeletonGridWidget extends StatelessWidget {
  /// Creates a [CatalogueSkeletonGridWidget].
  const CatalogueSkeletonGridWidget({
    this.itemCount = defaultItemCount,
    super.key,
  });

  /// Default number of placeholder poster skeletons rendered on initial load.
  static const int defaultItemCount = 12;

  /// Target maximum tile width (`180dp`) producing 2 columns on narrow phones
  /// and scaling smoothly across tablets and desktop viewports.
  static const double maxCrossAxisExtent = 180.0;

  /// Number of shimmer skeleton cards to render.
  final int itemCount;

  @override
  Widget build(BuildContext context) {
    final double dockInset = context.openfinDockBottomInset;

    return GlassShimmerScopeWidget(
      child: GridView.builder(
        key: const ValueKey<String>('catalogue_skeleton_grid'),
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          OpenfinSpacing.medium,
          OpenfinSpacing.extraSmall,
          OpenfinSpacing.medium,
          dockInset,
        ),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: maxCrossAxisExtent,
          childAspectRatio: FullBleedMediaPosterCardWidget.posterAspectRatio,
          crossAxisSpacing: OpenfinSpacing.small,
          mainAxisSpacing: OpenfinSpacing.small,
        ),
        itemCount: itemCount,
        itemBuilder: (BuildContext gridContext, int index) {
          return const FullBleedMediaPosterSkeletonCardWidget();
        },
      ),
    );
  }
}

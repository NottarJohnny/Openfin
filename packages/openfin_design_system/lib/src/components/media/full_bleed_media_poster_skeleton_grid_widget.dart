import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/openfin_spacing.dart';
import '../feedback/glass_shimmer_scope_widget.dart';
import 'full_bleed_media_poster_card_widget.dart';
import 'full_bleed_media_poster_skeleton_card_widget.dart';

/// Domain-agnostic responsive `2:3` Glass shimmer skeleton grid mirroring the
/// geometry and dock-aware bottom clearance of full-bleed poster grids during
/// initial loading.
final class FullBleedMediaPosterSkeletonGridWidget extends StatelessWidget {
  /// Creates a [FullBleedMediaPosterSkeletonGridWidget].
  const FullBleedMediaPosterSkeletonGridWidget({
    this.itemCount = defaultItemCount,
    this.maxCrossAxisExtent = defaultMaxCrossAxisExtent,
    super.key,
  });

  /// Default number of placeholder poster skeletons rendered on initial load.
  static const int defaultItemCount = 12;

  /// Canonical maximum tile width (`180dp`) producing 2–3 columns on mobile
  /// and scaling smoothly across tablets and landscape split panes.
  static const double defaultMaxCrossAxisExtent = 180.0;

  /// Number of shimmer skeleton cards to render.
  final int itemCount;

  /// Maximum cross-axis extent passed to
  /// [SliverGridDelegateWithMaxCrossAxisExtent].
  final double maxCrossAxisExtent;

  @override
  Widget build(BuildContext context) {
    final double dockInset = context.openfinDockBottomInset;

    return GlassShimmerScopeWidget(
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          OpenfinSpacing.medium,
          OpenfinSpacing.extraSmall,
          OpenfinSpacing.medium,
          dockInset,
        ),
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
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

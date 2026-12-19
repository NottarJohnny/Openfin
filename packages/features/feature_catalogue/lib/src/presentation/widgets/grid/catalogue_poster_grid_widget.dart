import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/catalogue_availability_badge_resolver.dart';
import '../../../l10n/generated/feature_catalogue_localizations.dart';
import 'catalogue_pagination_footer_widget.dart';
import 'catalogue_skeleton_grid_widget.dart';

/// Infinite-scrolling, pull-to-refresh adaptive `2:3` full-bleed poster grid
/// for Seerr movies, TV series, trending, and search results.
///
/// Uses `SliverGridDelegateWithMaxCrossAxisExtent` so the column count adapts
/// automatically between full-width browse mode and the `38%` landscape split
/// Master pane without custom `MediaQuery` width checks.
final class CataloguePosterGridWidget extends StatelessWidget {
  /// Creates a [CataloguePosterGridWidget].
  const CataloguePosterGridWidget({
    required this.items,
    required this.selectedItemKey,
    required this.hasMore,
    required this.isLoadingMore,
    required this.paginationError,
    required this.onItemSelected,
    required this.onLoadNextPage,
    required this.onRetryNextPage,
    required this.onRefresh,
    this.scrollController,
    this.headerSliver,
    super.key,
  });

  /// Pixel threshold from the bottom scroll extent at which infinite pagination
  /// triggers automatically (`360dp`).
  static const double _paginationTriggerThreshold = 360.0;

  /// Loaded catalogue items rendered in the grid.
  final List<SeerrCatalogueItem> items;

  /// Composite key (`movie:123` / `tv:456`) of the currently selected item, or
  /// `null` when no item is inspected.
  final String? selectedItemKey;

  /// Whether additional pages remain available.
  final bool hasMore;

  /// Whether page `N > 1` is currently loading.
  final bool isLoadingMore;

  /// Non-null when page `N > 1` failed and an inline Retry footer is shown.
  final OpenfinError? paginationError;

  /// Callback invoked when the user taps a poster card.
  final ValueChanged<SeerrCatalogueItem> onItemSelected;

  /// Callback invoked as the user approaches the end of the scroll extent.
  final VoidCallback onLoadNextPage;

  /// Callback invoked when tapping Retry in the pagination error footer.
  final VoidCallback onRetryNextPage;

  /// Pull-to-refresh callback reloading page 1.
  final Future<void> Function() onRefresh;

  /// Optional external scroll controller preserving scroll offset across
  /// detail open/close transitions.
  final ScrollController? scrollController;

  /// Optional leading sliver (for example a section header inside For You).
  final Widget? headerSliver;

  @override
  Widget build(BuildContext context) {
    final FeatureCatalogueLocalizations l10n = FeatureCatalogueLocalizations.of(
      context,
    );
    final double dockInset = context.openfinDockBottomInset;

    return NotificationListener<ScrollNotification>(
      onNotification: (ScrollNotification notification) {
        if (hasMore &&
            !isLoadingMore &&
            paginationError == null &&
            notification.metrics.pixels >=
                notification.metrics.maxScrollExtent -
                    _paginationTriggerThreshold) {
          onLoadNextPage();
        }
        return false;
      },
      child: RepaintBoundary(
        child: RefreshIndicator(
          onRefresh: onRefresh,
          child: CustomScrollView(
            key: const ValueKey<String>('catalogue_poster_grid_scroll'),
            controller: scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: <Widget>[
              ?headerSliver,
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  OpenfinSpacing.medium,
                  OpenfinSpacing.extraSmall,
                  OpenfinSpacing.medium,
                  OpenfinSpacing.small,
                ),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent:
                        CatalogueSkeletonGridWidget.maxCrossAxisExtent,
                    childAspectRatio:
                        FullBleedMediaPosterCardWidget.posterAspectRatio,
                    crossAxisSpacing: OpenfinSpacing.small,
                    mainAxisSpacing: OpenfinSpacing.small,
                  ),
                  delegate: SliverChildBuilderDelegate((
                    BuildContext itemContext,
                    int index,
                  ) {
                    final SeerrCatalogueItem item = items[index];
                    final ({String label, GlassStatusTone tone})? badge =
                        CatalogueAvailabilityBadgeResolver.resolve(
                          status: item.availabilityStatus,
                          localizations: l10n,
                        );
                    final String? formattedRating =
                        (item.voteAverage != null && item.voteAverage! > 0)
                        ? item.voteAverage!.toStringAsFixed(1)
                        : null;
                    final String? releaseYearText = item.releaseYear != null
                        ? '${item.releaseYear}'
                        : null;

                    return FullBleedMediaPosterCardWidget(
                      key: ValueKey<String>(
                        'catalogue_poster_${item.compositeKey}',
                      ),
                      title: item.title,
                      subtitle: releaseYearText,
                      imageUrl: item.posterUrl,
                      ratingLabel: formattedRating,
                      statusBadgeLabel: badge?.label,
                      statusBadgeTone: badge?.tone ?? GlassStatusTone.neutral,
                      fallbackIcon: item.mediaType == SeerrMediaType.tv
                          ? Icons.tv_outlined
                          : Icons.movie_outlined,
                      isSelected: item.compositeKey == selectedItemKey,
                      onPressed: () => onItemSelected(item),
                    );
                  }, childCount: items.length),
                ),
              ),
              SliverToBoxAdapter(
                child: CataloguePaginationFooterWidget(
                  isLoadingMore: isLoadingMore,
                  paginationError: paginationError,
                  onRetryNextPage: onRetryNextPage,
                ),
              ),
              SliverToBoxAdapter(child: SizedBox(height: dockInset)),
            ],
          ),
        ),
      ),
    );
  }
}

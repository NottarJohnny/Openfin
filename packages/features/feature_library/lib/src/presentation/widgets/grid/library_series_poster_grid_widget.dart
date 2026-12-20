import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_library_localizations.dart';

/// Infinite-scrolling, pull-to-refresh adaptive `2:3` full-bleed poster grid
/// displaying Jellyfin TV series with community rating pills, `Watched` or
/// compact unplayed episode count badges (with ICU-pluralized semantics),
/// zero resume progress bar, and a non-blocking bottom pagination footer.
final class LibrarySeriesPosterGridWidget extends StatelessWidget {
  /// Creates a [LibrarySeriesPosterGridWidget].
  const LibrarySeriesPosterGridWidget({
    required this.seriesList,
    required this.selectedSeriesId,
    required this.hasMore,
    required this.isLoadingMore,
    required this.paginationError,
    required this.onSeriesSelected,
    required this.onLoadNextPage,
    required this.onRetryNextPage,
    required this.onRefresh,
    this.scrollController,
    super.key,
  });

  /// Pixel threshold from the bottom scroll extent at which infinite pagination
  /// triggers automatically (`360dp`).
  static const double _paginationTriggerThreshold = 360.0;

  /// Loaded Jellyfin TV series rendered in the grid.
  final List<JellyfinSeriesItem> seriesList;

  /// Identifier of the currently inspected series, or `null` when browsing
  /// full-width.
  final String? selectedSeriesId;

  /// Whether additional pages remain available on the Jellyfin server.
  final bool hasMore;

  /// Whether page `N > 1` is actively loading.
  final bool isLoadingMore;

  /// Non-null when page `N > 1` failed and an inline Retry footer is needed.
  final OpenfinError? paginationError;

  /// Callback invoked when the user taps a series poster card.
  final ValueChanged<JellyfinSeriesItem> onSeriesSelected;

  /// Callback invoked as the user approaches the bottom of the scroll extent.
  final VoidCallback onLoadNextPage;

  /// Callback invoked when tapping Retry in the pagination error footer.
  final VoidCallback onRetryNextPage;

  /// Pull-to-refresh callback reloading page 1.
  final Future<void> Function() onRefresh;

  /// Optional external scroll controller preserving scroll offset across
  /// tab switches and compact detail popup open/dismiss transitions.
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    final FeatureLibraryLocalizations l10n = FeatureLibraryLocalizations.of(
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
            key: const PageStorageKey<String>('library_series_poster_grid'),
            controller: scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: <Widget>[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  OpenfinSpacing.medium,
                  OpenfinSpacing.extraSmall,
                  OpenfinSpacing.medium,
                  OpenfinSpacing.small,
                ),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: FullBleedMediaPosterSkeletonGridWidget
                        .defaultMaxCrossAxisExtent,
                    childAspectRatio:
                        FullBleedMediaPosterCardWidget.posterAspectRatio,
                    crossAxisSpacing: OpenfinSpacing.small,
                    mainAxisSpacing: OpenfinSpacing.small,
                  ),
                  delegate: SliverChildBuilderDelegate((
                    BuildContext itemContext,
                    int index,
                  ) {
                    final JellyfinSeriesItem series = seriesList[index];
                    final String? formattedRating =
                        (series.communityRating != null &&
                            series.communityRating! > 0)
                        ? series.communityRating!.toStringAsFixed(1)
                        : null;
                    final String? premiereYearText = series.premiereYear != null
                        ? '${series.premiereYear}'
                        : null;

                    // WHY: Series poster cards display `Watched` when fully
                    // played OR a compact unplayed episode count badge when
                    // unplayed episodes remain, and strictly omit any resume
                    // progress bar by product design.
                    final String? statusBadgeLabel;
                    final GlassStatusTone statusBadgeTone;
                    final String? statusBadgeSemanticsLabel;
                    if (series.isPlayed) {
                      statusBadgeLabel = l10n.libraryPosterWatchedBadge;
                      statusBadgeTone = GlassStatusTone.positive;
                      statusBadgeSemanticsLabel = null;
                    } else if (series.hasUnplayedEpisodes) {
                      statusBadgeLabel = '${series.unplayedEpisodeCount}';
                      statusBadgeTone = GlassStatusTone.info;
                      statusBadgeSemanticsLabel = l10n
                          .libraryPosterUnplayedEpisodesSemanticLabel(
                            series.unplayedEpisodeCount,
                          );
                    } else {
                      statusBadgeLabel = null;
                      statusBadgeTone = GlassStatusTone.neutral;
                      statusBadgeSemanticsLabel = null;
                    }

                    return FullBleedMediaPosterCardWidget(
                      key: ValueKey<String>(
                        'library_series_poster_${series.id}',
                      ),
                      title: series.title,
                      subtitle: premiereYearText,
                      imageUrl: series.posterUrl,
                      ratingLabel: formattedRating,
                      statusBadgeLabel: statusBadgeLabel,
                      statusBadgeTone: statusBadgeTone,
                      statusBadgeSemanticsLabel: statusBadgeSemanticsLabel,
                      fallbackIcon: Icons.tv_outlined,
                      isSelected: series.id == selectedSeriesId,
                      onPressed: () => onSeriesSelected(series),
                    );
                  }, childCount: seriesList.length),
                ),
              ),
              SliverToBoxAdapter(
                child: GlassPaginationFooterWidget(
                  key: const ValueKey<String>(
                    'library_series_pagination_footer',
                  ),
                  isLoadingMore: isLoadingMore,
                  loadingLabel: l10n.libraryPaginationLoading,
                  errorMessage: paginationError != null
                      ? l10n.libraryPaginationError
                      : null,
                  retryActionLabel: l10n.libraryPaginationRetryAction,
                  onRetry: onRetryNextPage,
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

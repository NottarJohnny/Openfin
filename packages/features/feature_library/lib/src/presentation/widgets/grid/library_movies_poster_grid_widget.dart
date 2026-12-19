import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_library_localizations.dart';

/// Infinite-scrolling, pull-to-refresh adaptive `2:3` full-bleed poster grid
/// displaying Jellyfin movies with community rating pills, `Watched` badges,
/// subtle Glass resume progress bars, and a non-blocking bottom pagination
/// footer.
final class LibraryMoviesPosterGridWidget extends StatelessWidget {
  /// Creates a [LibraryMoviesPosterGridWidget].
  const LibraryMoviesPosterGridWidget({
    required this.movies,
    required this.selectedMovieId,
    required this.hasMore,
    required this.isLoadingMore,
    required this.paginationError,
    required this.onMovieSelected,
    required this.onLoadNextPage,
    required this.onRetryNextPage,
    required this.onRefresh,
    this.scrollController,
    super.key,
  });

  /// Pixel threshold from the bottom scroll extent at which infinite pagination
  /// triggers automatically (`360dp`).
  static const double _paginationTriggerThreshold = 360.0;

  /// Loaded Jellyfin movies rendered in the grid.
  final List<JellyfinMovieItem> movies;

  /// Identifier of the currently inspected movie, or `null` when browsing
  /// full-width.
  final String? selectedMovieId;

  /// Whether additional pages remain available on the Jellyfin server.
  final bool hasMore;

  /// Whether page `N > 1` is actively loading.
  final bool isLoadingMore;

  /// Non-null when page `N > 1` failed and an inline Retry footer is needed.
  final OpenfinError? paginationError;

  /// Callback invoked when the user taps a movie poster card.
  final ValueChanged<JellyfinMovieItem> onMovieSelected;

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
            key: const PageStorageKey<String>('library_movies_poster_grid'),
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
                    final JellyfinMovieItem movie = movies[index];
                    final String? formattedRating =
                        (movie.communityRating != null &&
                            movie.communityRating! > 0)
                        ? movie.communityRating!.toStringAsFixed(1)
                        : null;
                    final String? releaseYearText = movie.releaseYear != null
                        ? '${movie.releaseYear}'
                        : null;
                    final double? resumeFraction = movie.hasResumeProgress
                        ? movie.playbackProgressFraction
                        : null;
                    final String? resumeSemantics = resumeFraction != null
                        ? l10n.libraryPosterResumeSemanticLabel(
                            (resumeFraction * 100).round(),
                          )
                        : null;

                    return FullBleedMediaPosterCardWidget(
                      key: ValueKey<String>('library_movie_poster_${movie.id}'),
                      title: movie.title,
                      subtitle: releaseYearText,
                      imageUrl: movie.posterUrl,
                      ratingLabel: formattedRating,
                      statusBadgeLabel: movie.isPlayed
                          ? l10n.libraryPosterWatchedBadge
                          : null,
                      statusBadgeTone: GlassStatusTone.positive,
                      progressFraction: resumeFraction,
                      progressSemanticsLabel: resumeSemantics,
                      isSelected: movie.id == selectedMovieId,
                      onPressed: () => onMovieSelected(movie),
                    );
                  }, childCount: movies.length),
                ),
              ),
              SliverToBoxAdapter(
                child: GlassPaginationFooterWidget(
                  key: const ValueKey<String>(
                    'library_movies_pagination_footer',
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

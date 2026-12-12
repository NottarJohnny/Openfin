import 'package:meta/meta.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../../domain/catalogue_recommendation_seed_source.dart';

/// Immutable presentation state for a single `For You` discovery carousel rail
/// managed by `CatalogueForYouRailNotifier`.
@immutable
final class CatalogueForYouRailState {
  /// Creates an immutable [CatalogueForYouRailState].
  CatalogueForYouRailState({
    Iterable<SeerrCatalogueItem> items = const <SeerrCatalogueItem>[],
    this.currentPage = 0,
    this.hasMore = false,
    this.isLoadingInitial = false,
    this.isRefreshing = false,
    this.isLoadingMore = false,
    this.hasLoadedOnce = false,
    this.error,
    this.isAuthExpired = false,
    this.recommendationSeedTitle,
    this.recommendationSeedSource,
    this.recommendationSeedTmdbId,
    this.recommendationSeedMediaType,
  }) : items = List<SeerrCatalogueItem>.unmodifiable(items);

  /// Idle state used when a rail is disabled or Seerr is unconfigured.
  static final CatalogueForYouRailState idle = CatalogueForYouRailState();

  /// Initial skeleton loading state before page 1 resolves.
  static final CatalogueForYouRailState loading = CatalogueForYouRailState(
    isLoadingInitial: true,
  );

  /// Ordered, deduplicated items rendered in the rail.
  final List<SeerrCatalogueItem> items;

  /// Latest successfully fetched 1-based page number (`0` before first fetch).
  final int currentPage;

  /// Whether additional pages remain available for horizontal pagination.
  final bool hasMore;

  /// `true` during initial page-1 skeleton loading.
  final bool isLoadingInitial;

  /// `true` while pull-to-refresh is in flight.
  final bool isRefreshing;

  /// `true` while prefetching page `currentPage + 1`.
  final bool isLoadingMore;

  /// `true` after at least one fetch attempt has completed.
  final bool hasLoadedOnce;

  /// Structured error emitted when loading this rail failed.
  final OpenfinError? error;

  /// `true` when Seerr rejected this rail with `401 Unauthorized` or
  /// `403 Forbidden`.
  final bool isAuthExpired;

  /// Display title of the seed driving the contextualized Recommendations rail.
  final String? recommendationSeedTitle;

  /// Origin (`jellyfin` vs `seerrRequest`) of the active recommendation seed.
  final CatalogueRecommendationSeedSource? recommendationSeedSource;

  /// TMDB identifier of the active recommendation seed used for page `2+`.
  final int? recommendationSeedTmdbId;

  /// Media type of the active recommendation seed used for page `2+`.
  final SeerrMediaType? recommendationSeedMediaType;

  /// Returns `true` when the rail resolved cleanly with zero items and should
  /// collapse to `0dp` without rendering an empty placeholder or error card.
  bool get shouldHideWhenEmpty =>
      hasLoadedOnce && !isLoadingInitial && error == null && items.isEmpty;

  /// Returns `true` when [tmdbId] + [mediaType] is currently present in [items].
  bool containsMedia({required int tmdbId, required SeerrMediaType mediaType}) {
    for (final SeerrCatalogueItem item in items) {
      if (item.tmdbId == tmdbId && item.mediaType == mediaType) {
        return true;
      }
    }
    return false;
  }

  /// Returns a copy of this state with updated fields.
  CatalogueForYouRailState copyWith({
    Iterable<SeerrCatalogueItem>? items,
    int? currentPage,
    bool? hasMore,
    bool? isLoadingInitial,
    bool? isRefreshing,
    bool? isLoadingMore,
    bool? hasLoadedOnce,
    OpenfinError? error,
    bool clearError = false,
    bool? isAuthExpired,
    String? recommendationSeedTitle,
    CatalogueRecommendationSeedSource? recommendationSeedSource,
    int? recommendationSeedTmdbId,
    SeerrMediaType? recommendationSeedMediaType,
    bool clearRecommendationSeed = false,
  }) {
    return CatalogueForYouRailState(
      items: items ?? this.items,
      currentPage: currentPage ?? this.currentPage,
      hasMore: hasMore ?? this.hasMore,
      isLoadingInitial: isLoadingInitial ?? this.isLoadingInitial,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasLoadedOnce: hasLoadedOnce ?? this.hasLoadedOnce,
      error: clearError ? null : (error ?? this.error),
      isAuthExpired: isAuthExpired ?? this.isAuthExpired,
      recommendationSeedTitle: clearRecommendationSeed
          ? null
          : (recommendationSeedTitle ?? this.recommendationSeedTitle),
      recommendationSeedSource: clearRecommendationSeed
          ? null
          : (recommendationSeedSource ?? this.recommendationSeedSource),
      recommendationSeedTmdbId: clearRecommendationSeed
          ? null
          : (recommendationSeedTmdbId ?? this.recommendationSeedTmdbId),
      recommendationSeedMediaType: clearRecommendationSeed
          ? null
          : (recommendationSeedMediaType ?? this.recommendationSeedMediaType),
    );
  }
}

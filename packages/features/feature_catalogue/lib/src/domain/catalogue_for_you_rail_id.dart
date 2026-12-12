import 'package:openfin_core/openfin_core.dart';

import 'catalogue_tab.dart';

/// Typed identifier for each of the 8 independent discovery carousel rails
/// hosted inside `UiSlotIds.catalogueForYouSections` on the **For You** tab.
enum CatalogueForYouRailId {
  /// Seerr cross-media trending movies and TV series.
  trending(
    sectionId: 'catalogue.section.trending',
    featureFlagId: FeatureFlagIds.sectionCatalogueTrending,
    priority: 10,
    scrollStorageId: 'catalogue_for_you_trending',
  ),

  /// Single contextualized recommendation rail seeded from Jellyfin watch
  /// history/favorites with automatic Seerr user-request fallback.
  recommendations(
    sectionId: 'catalogue.section.recommendations',
    featureFlagId: FeatureFlagIds.sectionCatalogueRecommendations,
    priority: 20,
    scrollStorageId: 'catalogue_for_you_recommendations',
  ),

  /// Signed-in user's native Seerr Watchlist ("My Wishlist").
  watchlist(
    sectionId: 'catalogue.section.watchlist',
    featureFlagId: FeatureFlagIds.sectionCatalogueWatchlist,
    priority: 30,
    scrollStorageId: 'catalogue_for_you_watchlist',
  ),

  /// Signed-in user's personal Seerr requests ("My Recent Requests"), strictly
  /// user-scoped even for Seerr administrators.
  recentRequests(
    sectionId: 'catalogue.section.recent_requests',
    featureFlagId: FeatureFlagIds.sectionCatalogueRecentRequests,
    priority: 40,
    scrollStorageId: 'catalogue_for_you_recent_requests',
  ),

  /// Popular movies rail with a "See All" action switching to [CatalogueTab.movies].
  popularMovies(
    sectionId: 'catalogue.section.popular_movies',
    featureFlagId: FeatureFlagIds.sectionCataloguePopularMovies,
    priority: 50,
    scrollStorageId: 'catalogue_for_you_popular_movies',
    seeAllTab: CatalogueTab.movies,
  ),

  /// Popular TV series rail with a "See All" action switching to [CatalogueTab.series].
  popularSeries(
    sectionId: 'catalogue.section.popular_series',
    featureFlagId: FeatureFlagIds.sectionCataloguePopularSeries,
    priority: 60,
    scrollStorageId: 'catalogue_for_you_popular_series',
    seeAllTab: CatalogueTab.series,
  ),

  /// Dedicated upcoming movies discovery rail.
  upcomingMovies(
    sectionId: 'catalogue.section.upcoming_movies',
    featureFlagId: FeatureFlagIds.sectionCatalogueUpcomingMovies,
    priority: 70,
    scrollStorageId: 'catalogue_for_you_upcoming_movies',
  ),

  /// Dedicated upcoming TV series discovery rail.
  upcomingSeries(
    sectionId: 'catalogue.section.upcoming_series',
    featureFlagId: FeatureFlagIds.sectionCatalogueUpcomingSeries,
    priority: 80,
    scrollStorageId: 'catalogue_for_you_upcoming_series',
  );

  const CatalogueForYouRailId({
    required this.sectionId,
    required this.featureFlagId,
    required this.priority,
    required this.scrollStorageId,
    this.seeAllTab,
  });

  /// Stable `OpenfinSectionDescriptor.id` for this rail.
  final String sectionId;

  /// Controlling Level-2 `FeatureFlagIds` constant for this rail.
  final String featureFlagId;

  /// Deterministic display priority inside `UiSlotIds.catalogueForYouSections`.
  final int priority;

  /// Stable scroll-storage identifier preserving horizontal scroll offsets.
  final String scrollStorageId;

  /// Target [CatalogueTab] opened when tapping **See All**, if applicable.
  final CatalogueTab? seeAllTab;
}

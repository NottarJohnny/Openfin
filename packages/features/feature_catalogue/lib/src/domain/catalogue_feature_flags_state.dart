import 'package:meta/meta.dart';

import 'catalogue_for_you_rail_id.dart';

/// Immutable snapshot of all live feature flags relevant to
/// `feature_catalogue`, bridged from the app composition root via
/// `catalogueFeatureFlagsProvider`.
@immutable
final class CatalogueFeatureFlagsState {
  /// Creates an immutable [CatalogueFeatureFlagsState].
  const CatalogueFeatureFlagsState({
    this.isModuleEnabled = true,
    this.isFiltersEnabled = true,
    this.isTrendingEnabled = true,
    this.isRecommendationsEnabled = true,
    this.isWatchlistEnabled = true,
    this.isRecentRequestsEnabled = true,
    this.isPopularMoviesEnabled = true,
    this.isPopularSeriesEnabled = true,
    this.isUpcomingMoviesEnabled = true,
    this.isUpcomingSeriesEnabled = true,
    this.isJellyfinCrossLinkEnabled = true,
    this.isDetailTrailersEnabled = true,
    this.isBackgroundTrailerAutoplayEnabled = true,
    this.isDetailCreditsEnabled = true,
  });

  /// Default snapshot with all Catalogue flags enabled.
  static const CatalogueFeatureFlagsState allEnabled =
      CatalogueFeatureFlagsState();

  /// Effective state of `module.catalogue`.
  final bool isModuleEnabled;

  /// Effective state of `section.catalogue.filters`.
  final bool isFiltersEnabled;

  /// Effective state of `section.catalogue.trending`.
  final bool isTrendingEnabled;

  /// Effective state of `section.catalogue.recommendations`.
  final bool isRecommendationsEnabled;

  /// Effective state of `section.catalogue.watchlist`.
  final bool isWatchlistEnabled;

  /// Effective state of `section.catalogue.recent_requests`.
  final bool isRecentRequestsEnabled;

  /// Effective state of `section.catalogue.popular_movies`.
  final bool isPopularMoviesEnabled;

  /// Effective state of `section.catalogue.popular_series`.
  final bool isPopularSeriesEnabled;

  /// Effective state of `section.catalogue.upcoming_movies`.
  final bool isUpcomingMoviesEnabled;

  /// Effective state of `section.catalogue.upcoming_series`.
  final bool isUpcomingSeriesEnabled;

  /// Effective state of `section.detail.jellyfin_cross_link`.
  final bool isJellyfinCrossLinkEnabled;

  /// Effective state of `capability.detail.trailers`.
  final bool isDetailTrailersEnabled;

  /// Effective state of `detail.feature.background_trailer_autoplay`.
  final bool isBackgroundTrailerAutoplayEnabled;

  /// Effective state of `capability.detail.credits`.
  final bool isDetailCreditsEnabled;

  /// Returns whether [railId] is currently enabled (requiring both
  /// [isModuleEnabled] and the rail's own section flag).
  bool isRailEnabled(CatalogueForYouRailId railId) {
    if (!isModuleEnabled) {
      return false;
    }
    return switch (railId) {
      CatalogueForYouRailId.trending => isTrendingEnabled,
      CatalogueForYouRailId.recommendations => isRecommendationsEnabled,
      CatalogueForYouRailId.watchlist => isWatchlistEnabled,
      CatalogueForYouRailId.recentRequests => isRecentRequestsEnabled,
      CatalogueForYouRailId.popularMovies => isPopularMoviesEnabled,
      CatalogueForYouRailId.popularSeries => isPopularSeriesEnabled,
      CatalogueForYouRailId.upcomingMovies => isUpcomingMoviesEnabled,
      CatalogueForYouRailId.upcomingSeries => isUpcomingSeriesEnabled,
    };
  }

  /// Ordered list of currently enabled `For You` discovery rails.
  List<CatalogueForYouRailId> get enabledForYouRails =>
      List<CatalogueForYouRailId>.unmodifiable(<CatalogueForYouRailId>[
        for (final CatalogueForYouRailId railId in CatalogueForYouRailId.values)
          if (isRailEnabled(railId)) railId,
      ]);

  /// Returns `true` when at least one built-in `For You` carousel rail is
  /// currently enabled.
  bool get hasAnyForYouSectionEnabled => enabledForYouRails.isNotEmpty;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is CatalogueFeatureFlagsState &&
        other.isModuleEnabled == isModuleEnabled &&
        other.isFiltersEnabled == isFiltersEnabled &&
        other.isTrendingEnabled == isTrendingEnabled &&
        other.isRecommendationsEnabled == isRecommendationsEnabled &&
        other.isWatchlistEnabled == isWatchlistEnabled &&
        other.isRecentRequestsEnabled == isRecentRequestsEnabled &&
        other.isPopularMoviesEnabled == isPopularMoviesEnabled &&
        other.isPopularSeriesEnabled == isPopularSeriesEnabled &&
        other.isUpcomingMoviesEnabled == isUpcomingMoviesEnabled &&
        other.isUpcomingSeriesEnabled == isUpcomingSeriesEnabled &&
        other.isJellyfinCrossLinkEnabled == isJellyfinCrossLinkEnabled &&
        other.isDetailTrailersEnabled == isDetailTrailersEnabled &&
        other.isBackgroundTrailerAutoplayEnabled ==
            isBackgroundTrailerAutoplayEnabled &&
        other.isDetailCreditsEnabled == isDetailCreditsEnabled;
  }

  @override
  int get hashCode => Object.hash(
    isModuleEnabled,
    isFiltersEnabled,
    isTrendingEnabled,
    isRecommendationsEnabled,
    isWatchlistEnabled,
    isRecentRequestsEnabled,
    isPopularMoviesEnabled,
    isPopularSeriesEnabled,
    isUpcomingMoviesEnabled,
    isUpcomingSeriesEnabled,
    isJellyfinCrossLinkEnabled,
    isDetailTrailersEnabled,
    isBackgroundTrailerAutoplayEnabled,
    isDetailCreditsEnabled,
  );
}

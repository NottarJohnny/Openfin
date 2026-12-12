import 'package:feature_catalogue/feature_catalogue.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Mutable Riverpod notifier allowing widget tests to toggle Catalogue feature
/// flags (such as `section.detail.jellyfin_cross_link`) live at runtime.
final class TestCatalogueFlagsNotifier
    extends Notifier<CatalogueFeatureFlagsState> {
  @override
  CatalogueFeatureFlagsState build() {
    return CatalogueFeatureFlagsState.allEnabled;
  }

  /// Replaces the full Catalogue feature-flag snapshot live.
  void setFlags(CatalogueFeatureFlagsState nextFlags) {
    state = nextFlags;
  }

  /// Toggles `section.detail.jellyfin_cross_link` live.
  void setJellyfinCrossLinkEnabled(bool isEnabled) {
    state = CatalogueFeatureFlagsState(
      isModuleEnabled: state.isModuleEnabled,
      isFiltersEnabled: state.isFiltersEnabled,
      isTrendingEnabled: state.isTrendingEnabled,
      isRecommendationsEnabled: state.isRecommendationsEnabled,
      isWatchlistEnabled: state.isWatchlistEnabled,
      isRecentRequestsEnabled: state.isRecentRequestsEnabled,
      isPopularMoviesEnabled: state.isPopularMoviesEnabled,
      isPopularSeriesEnabled: state.isPopularSeriesEnabled,
      isUpcomingMoviesEnabled: state.isUpcomingMoviesEnabled,
      isUpcomingSeriesEnabled: state.isUpcomingSeriesEnabled,
      isJellyfinCrossLinkEnabled: isEnabled,
    );
  }
}

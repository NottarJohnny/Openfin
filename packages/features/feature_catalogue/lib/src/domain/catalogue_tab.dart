import 'package:openfin_core/openfin_core.dart';

/// Top-level browse tabs inside the Catalogue Top Control Bar.
enum CatalogueTab {
  /// Movie discovery tab (`/api/v1/discover/movies`, default selected).
  movies,

  /// TV series discovery tab (`/api/v1/discover/tv`).
  series,

  /// Extensible discovery hub hosting `UiSlotIds.catalogueForYouSections`
  /// (populated by Seerr Trending by default).
  forYou;

  /// Returns the matching [SeerrMediaType] for discovery/genre queries, or
  /// `null` for the mixed [forYou] hub.
  SeerrMediaType? get mediaType => switch (this) {
    CatalogueTab.movies => SeerrMediaType.movie,
    CatalogueTab.series => SeerrMediaType.tv,
    CatalogueTab.forYou => null,
  };

  /// Returns `true` when core TMDB/Seerr discovery filters apply to this tab.
  bool get supportsDiscoveryFilters =>
      this == CatalogueTab.movies || this == CatalogueTab.series;
}

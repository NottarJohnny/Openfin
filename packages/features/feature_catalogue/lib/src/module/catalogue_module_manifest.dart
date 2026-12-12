import 'package:openfin_core/openfin_core.dart';

/// Module manifest registering `feature_catalogue` inside Openfin's
/// `ModuleRegistry`.
///
/// Contributes:
/// - Level-1 destination `module.catalogue` (Dock #1, `/catalogue`, requires
///   [IntegrationType.seerr]).
/// - Level-2 section flag `section.catalogue.filters` controlling the Top
///   Control Bar Filter button & Glass Filter Popup.
/// - Eight Level-2 `For You` discovery carousel flags & section descriptors
///   targeting `UiSlotIds.catalogueForYouSections` in deterministic priority
///   order (`10..80`).
/// - Cross-module Jellyfin availability & *Open on Jellyfin* action section
///   targeting `UiSlotIds.mediaDetailActions`.
abstract final class CatalogueModuleManifest {
  /// Semantic version of the Catalogue module.
  static const String moduleVersion = '0.2.0';

  /// Canonical Floating Glass Dock display order for Catalogue (1st / leftmost).
  static const int dockDisplayOrder = 10;

  /// Stable section identifier for the Trending Now carousel (`priority: 10`).
  static const String trendingSectionId = 'catalogue.section.trending';

  /// Stable section identifier for the Recommended For You carousel
  /// (`priority: 20`).
  static const String recommendationsSectionId =
      'catalogue.section.recommendations';

  /// Stable section identifier for the My Wishlist carousel (`priority: 30`).
  static const String watchlistSectionId = 'catalogue.section.watchlist';

  /// Stable section identifier for the My Recent Requests carousel
  /// (`priority: 40`).
  static const String recentRequestsSectionId =
      'catalogue.section.recent_requests';

  /// Stable section identifier for the Popular Movies carousel (`priority: 50`).
  static const String popularMoviesSectionId =
      'catalogue.section.popular_movies';

  /// Stable section identifier for the Popular Series carousel (`priority: 60`).
  static const String popularSeriesSectionId =
      'catalogue.section.popular_series';

  /// Stable section identifier for the Upcoming Movies carousel (`priority: 70`).
  static const String upcomingMoviesSectionId =
      'catalogue.section.upcoming_movies';

  /// Stable section identifier for the Upcoming Series carousel (`priority: 80`).
  static const String upcomingSeriesSectionId =
      'catalogue.section.upcoming_series';

  /// Stable section identifier for the cross-module Jellyfin availability &
  /// *Open on Jellyfin* action injected into `UiSlotIds.mediaDetailActions`.
  static const String jellyfinCrossLinkSectionId =
      'catalogue.section.detail.jellyfin_cross_link';

  /// Builds the canonical [OpenfinModuleDescriptor] for `feature_catalogue`.
  static OpenfinModuleDescriptor buildDescriptor() {
    return OpenfinModuleDescriptor(
      id: ModuleIds.catalogue,
      version: moduleVersion,
      featureFlagId: FeatureFlagIds.moduleCatalogue,
      routePath: OpenfinRoutePaths.catalogue,
      requiredIntegrations: const <IntegrationType>{IntegrationType.seerr},
      dockDestination: const DockDestinationDescriptor(
        iconKey: ModuleIds.catalogue,
        labelKey: 'dockDestinationCatalogue',
        displayOrder: dockDisplayOrder,
      ),
      featureFlags: <FeatureFlagDefinition>[
        FeatureFlagDefinition(
          id: FeatureFlagIds.moduleCatalogue,
          scope: FeatureFlagScope.module,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagModuleCatalogueTitle',
          descriptionKey: 'flagModuleCatalogueDescription',
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.sectionCatalogueFilters,
          scope: FeatureFlagScope.section,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagSectionCatalogueFiltersTitle',
          descriptionKey: 'flagSectionCatalogueFiltersDescription',
          dependsOnFlags: const <String>[FeatureFlagIds.moduleCatalogue],
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.sectionCatalogueTrending,
          scope: FeatureFlagScope.section,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagSectionCatalogueTrendingTitle',
          descriptionKey: 'flagSectionCatalogueTrendingDescription',
          dependsOnFlags: const <String>[FeatureFlagIds.moduleCatalogue],
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.sectionCatalogueRecommendations,
          scope: FeatureFlagScope.section,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagSectionCatalogueRecommendationsTitle',
          descriptionKey: 'flagSectionCatalogueRecommendationsDescription',
          dependsOnFlags: const <String>[FeatureFlagIds.moduleCatalogue],
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.sectionCatalogueWatchlist,
          scope: FeatureFlagScope.section,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagSectionCatalogueWatchlistTitle',
          descriptionKey: 'flagSectionCatalogueWatchlistDescription',
          dependsOnFlags: const <String>[FeatureFlagIds.moduleCatalogue],
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.sectionCatalogueRecentRequests,
          scope: FeatureFlagScope.section,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagSectionCatalogueRecentRequestsTitle',
          descriptionKey: 'flagSectionCatalogueRecentRequestsDescription',
          dependsOnFlags: const <String>[FeatureFlagIds.moduleCatalogue],
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.sectionCataloguePopularMovies,
          scope: FeatureFlagScope.section,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagSectionCataloguePopularMoviesTitle',
          descriptionKey: 'flagSectionCataloguePopularMoviesDescription',
          dependsOnFlags: const <String>[FeatureFlagIds.moduleCatalogue],
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.sectionCataloguePopularSeries,
          scope: FeatureFlagScope.section,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagSectionCataloguePopularSeriesTitle',
          descriptionKey: 'flagSectionCataloguePopularSeriesDescription',
          dependsOnFlags: const <String>[FeatureFlagIds.moduleCatalogue],
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.sectionCatalogueUpcomingMovies,
          scope: FeatureFlagScope.section,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagSectionCatalogueUpcomingMoviesTitle',
          descriptionKey: 'flagSectionCatalogueUpcomingMoviesDescription',
          dependsOnFlags: const <String>[FeatureFlagIds.moduleCatalogue],
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.sectionCatalogueUpcomingSeries,
          scope: FeatureFlagScope.section,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagSectionCatalogueUpcomingSeriesTitle',
          descriptionKey: 'flagSectionCatalogueUpcomingSeriesDescription',
          dependsOnFlags: const <String>[FeatureFlagIds.moduleCatalogue],
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.sectionDetailJellyfinCrossLink,
          scope: FeatureFlagScope.section,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagSectionDetailJellyfinCrossLinkTitle',
          descriptionKey: 'flagSectionDetailJellyfinCrossLinkDescription',
          dependsOnFlags: const <String>[
            FeatureFlagIds.moduleCatalogue,
            FeatureFlagIds.moduleLibrary,
          ],
        ),
      ],
      sections: <OpenfinSectionDescriptor>[
        OpenfinSectionDescriptor(
          id: trendingSectionId,
          slotId: UiSlotIds.catalogueForYouSections,
          featureFlagId: FeatureFlagIds.sectionCatalogueTrending,
          priority: 10,
          titleKey: 'flagSectionCatalogueTrendingTitle',
          requiredIntegrations: const <IntegrationType>{IntegrationType.seerr},
        ),
        OpenfinSectionDescriptor(
          id: recommendationsSectionId,
          slotId: UiSlotIds.catalogueForYouSections,
          featureFlagId: FeatureFlagIds.sectionCatalogueRecommendations,
          priority: 20,
          titleKey: 'flagSectionCatalogueRecommendationsTitle',
          requiredIntegrations: const <IntegrationType>{IntegrationType.seerr},
        ),
        OpenfinSectionDescriptor(
          id: watchlistSectionId,
          slotId: UiSlotIds.catalogueForYouSections,
          featureFlagId: FeatureFlagIds.sectionCatalogueWatchlist,
          priority: 30,
          titleKey: 'flagSectionCatalogueWatchlistTitle',
          requiredIntegrations: const <IntegrationType>{IntegrationType.seerr},
        ),
        OpenfinSectionDescriptor(
          id: recentRequestsSectionId,
          slotId: UiSlotIds.catalogueForYouSections,
          featureFlagId: FeatureFlagIds.sectionCatalogueRecentRequests,
          priority: 40,
          titleKey: 'flagSectionCatalogueRecentRequestsTitle',
          requiredIntegrations: const <IntegrationType>{IntegrationType.seerr},
        ),
        OpenfinSectionDescriptor(
          id: popularMoviesSectionId,
          slotId: UiSlotIds.catalogueForYouSections,
          featureFlagId: FeatureFlagIds.sectionCataloguePopularMovies,
          priority: 50,
          titleKey: 'flagSectionCataloguePopularMoviesTitle',
          requiredIntegrations: const <IntegrationType>{IntegrationType.seerr},
        ),
        OpenfinSectionDescriptor(
          id: popularSeriesSectionId,
          slotId: UiSlotIds.catalogueForYouSections,
          featureFlagId: FeatureFlagIds.sectionCataloguePopularSeries,
          priority: 60,
          titleKey: 'flagSectionCataloguePopularSeriesTitle',
          requiredIntegrations: const <IntegrationType>{IntegrationType.seerr},
        ),
        OpenfinSectionDescriptor(
          id: upcomingMoviesSectionId,
          slotId: UiSlotIds.catalogueForYouSections,
          featureFlagId: FeatureFlagIds.sectionCatalogueUpcomingMovies,
          priority: 70,
          titleKey: 'flagSectionCatalogueUpcomingMoviesTitle',
          requiredIntegrations: const <IntegrationType>{IntegrationType.seerr},
        ),
        OpenfinSectionDescriptor(
          id: upcomingSeriesSectionId,
          slotId: UiSlotIds.catalogueForYouSections,
          featureFlagId: FeatureFlagIds.sectionCatalogueUpcomingSeries,
          priority: 80,
          titleKey: 'flagSectionCatalogueUpcomingSeriesTitle',
          requiredIntegrations: const <IntegrationType>{IntegrationType.seerr},
        ),
        OpenfinSectionDescriptor(
          id: jellyfinCrossLinkSectionId,
          slotId: UiSlotIds.mediaDetailActions,
          featureFlagId: FeatureFlagIds.sectionDetailJellyfinCrossLink,
          priority: 10,
          titleKey: 'flagSectionDetailJellyfinCrossLinkTitle',
          requiredIntegrations: const <IntegrationType>{
            IntegrationType.seerr,
            IntegrationType.jellyfin,
          },
        ),
      ],
    );
  }
}

import 'package:openfin_core/openfin_core.dart';

/// Module manifest registering `feature_movies` inside Openfin's
/// `ModuleRegistry`.
///
/// Contributes:
/// - Level-1 destination `module.movies` (Dock #2, `/movies`, requires
///   [IntegrationType.jellyfin]).
/// - Level-2 section flag `section.movies.filters` controlling the Top Control
///   Bar Filter button and Glass Filter Popup (`dependsOnFlags: [moduleMovies]`).
abstract final class MoviesModuleManifest {
  /// Semantic version of the Movies module.
  static const String moduleVersion = '0.1.0';

  /// Canonical Floating Glass Dock display order for Movies (2nd).
  static const int dockDisplayOrder = 20;

  /// Builds the canonical [OpenfinModuleDescriptor] for `feature_movies`.
  static OpenfinModuleDescriptor buildDescriptor() {
    return OpenfinModuleDescriptor(
      id: ModuleIds.movies,
      version: moduleVersion,
      featureFlagId: FeatureFlagIds.moduleMovies,
      routePath: OpenfinRoutePaths.movies,
      requiredIntegrations: const <IntegrationType>{IntegrationType.jellyfin},
      dockDestination: const DockDestinationDescriptor(
        iconKey: ModuleIds.movies,
        labelKey: 'dockDestinationMovies',
        displayOrder: dockDisplayOrder,
      ),
      featureFlags: <FeatureFlagDefinition>[
        FeatureFlagDefinition(
          id: FeatureFlagIds.moduleMovies,
          scope: FeatureFlagScope.module,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagModuleMoviesTitle',
          descriptionKey: 'flagModuleMoviesDescription',
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.sectionMoviesFilters,
          scope: FeatureFlagScope.section,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagSectionMoviesFiltersTitle',
          descriptionKey: 'flagSectionMoviesFiltersDescription',
          dependsOnFlags: const <String>[FeatureFlagIds.moduleMovies],
        ),
      ],
    );
  }
}

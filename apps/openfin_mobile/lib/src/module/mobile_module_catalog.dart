import 'package:feature_settings/feature_settings.dart';
import 'package:openfin_core/openfin_core.dart';

/// Composition-root module catalog assembling all Level-1 modules registered
/// into `openfin_mobile`'s [ModuleRegistry].
///
/// Registers:
/// 1. `Catalogue` (`/catalogue`, Dock #1, requires Seerr)
/// 2. `Movies` (`/movies`, Dock #2, requires Jellyfin)
/// 3. `Series` (`/series`, Dock #3, requires Jellyfin)
/// 4. `Settings` (`/settings`, Dock #4, `isCoreRequired: true`, from
///    `feature_settings`)
abstract final class MobileModuleCatalog {
  /// Semantic version applied to placeholder media modules until their
  /// dedicated feature packages land in Phase 2/3.
  static const String placeholderModuleVersion = '0.1.0';

  /// Canonical Floating Glass Dock display order for Catalogue (1st).
  static const int catalogueDockOrder = 10;

  /// Canonical Floating Glass Dock display order for Movies (2nd).
  static const int moviesDockOrder = 20;

  /// Canonical Floating Glass Dock display order for Series (3rd).
  static const int seriesDockOrder = 30;

  /// Builds the canonical [ModuleRegistry] for `openfin_mobile`.
  static ModuleRegistry buildRegistry() {
    return ModuleRegistry(
      modules: <OpenfinModuleDescriptor>[
        OpenfinModuleDescriptor(
          id: ModuleIds.catalogue,
          version: placeholderModuleVersion,
          featureFlagId: FeatureFlagIds.moduleCatalogue,
          routePath: OpenfinRoutePaths.catalogue,
          requiredIntegrations: const <IntegrationType>[IntegrationType.seerr],
          dockDestination: const DockDestinationDescriptor(
            iconKey: ModuleIds.catalogue,
            labelKey: 'dockDestinationCatalogue',
            displayOrder: catalogueDockOrder,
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
          ],
        ),
        OpenfinModuleDescriptor(
          id: ModuleIds.movies,
          version: placeholderModuleVersion,
          featureFlagId: FeatureFlagIds.moduleMovies,
          routePath: OpenfinRoutePaths.movies,
          requiredIntegrations: const <IntegrationType>[
            IntegrationType.jellyfin,
          ],
          dockDestination: const DockDestinationDescriptor(
            iconKey: ModuleIds.movies,
            labelKey: 'dockDestinationMovies',
            displayOrder: moviesDockOrder,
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
          ],
        ),
        OpenfinModuleDescriptor(
          id: ModuleIds.series,
          version: placeholderModuleVersion,
          featureFlagId: FeatureFlagIds.moduleSeries,
          routePath: OpenfinRoutePaths.series,
          requiredIntegrations: const <IntegrationType>[
            IntegrationType.jellyfin,
          ],
          dockDestination: const DockDestinationDescriptor(
            iconKey: ModuleIds.series,
            labelKey: 'dockDestinationSeries',
            displayOrder: seriesDockOrder,
          ),
          featureFlags: <FeatureFlagDefinition>[
            FeatureFlagDefinition(
              id: FeatureFlagIds.moduleSeries,
              scope: FeatureFlagScope.module,
              lifecycle: FeatureFlagLifecycle.permanent,
              defaultEnabled: true,
              titleKey: 'flagModuleSeriesTitle',
              descriptionKey: 'flagModuleSeriesDescription',
            ),
          ],
        ),
        SettingsModuleManifest.buildDescriptor(),
      ],
    );
  }
}

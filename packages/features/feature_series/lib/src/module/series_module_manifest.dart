import 'package:openfin_core/openfin_core.dart';

/// Module manifest registering `feature_series` inside Openfin's
/// `ModuleRegistry`.
///
/// Contributes:
/// - Level-1 destination `module.series` (Dock #3, `/series`, requires
///   [IntegrationType.jellyfin]).
/// - Level-2 section flag `section.series.filters` controlling the Top Control
///   Bar Filter button and Glass Filter Popup (`dependsOnFlags: [moduleSeries]`).
abstract final class SeriesModuleManifest {
  /// Semantic version of the Series module.
  static const String moduleVersion = '0.1.0';

  /// Canonical Floating Glass Dock display order for Series (3rd).
  static const int dockDisplayOrder = 30;

  /// Builds the canonical [OpenfinModuleDescriptor] for `feature_series`.
  static OpenfinModuleDescriptor buildDescriptor() {
    return OpenfinModuleDescriptor(
      id: ModuleIds.series,
      version: moduleVersion,
      featureFlagId: FeatureFlagIds.moduleSeries,
      routePath: OpenfinRoutePaths.series,
      requiredIntegrations: const <IntegrationType>{IntegrationType.jellyfin},
      dockDestination: const DockDestinationDescriptor(
        iconKey: ModuleIds.series,
        labelKey: 'dockDestinationSeries',
        displayOrder: dockDisplayOrder,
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
        FeatureFlagDefinition(
          id: FeatureFlagIds.sectionSeriesFilters,
          scope: FeatureFlagScope.section,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagSectionSeriesFiltersTitle',
          descriptionKey: 'flagSectionSeriesFiltersDescription',
          dependsOnFlags: const <String>[FeatureFlagIds.moduleSeries],
        ),
      ],
    );
  }
}

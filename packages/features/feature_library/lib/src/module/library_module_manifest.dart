import 'package:openfin_core/openfin_core.dart';

/// Module manifest registering `feature_library` inside Openfin's
/// `ModuleRegistry`.
///
/// Contributes:
/// - Level-1 destination `module.library` (Dock #2, `/library`, requires
///   [IntegrationType.jellyfin]).
/// - Level-2 section flag `section.library.filters` controlling the Top Control
///   Bar Filter button and unified Glass Filter Popup
///   (`dependsOnFlags: [moduleLibrary]`).
abstract final class LibraryModuleManifest {
  /// Semantic version of the unified Library module.
  static const String moduleVersion = '0.1.0';

  /// Canonical Floating Glass Dock display order for Library (2nd, between
  /// Catalogue and Settings).
  static const int dockDisplayOrder = 20;

  /// Builds the canonical [OpenfinModuleDescriptor] for `feature_library`.
  static OpenfinModuleDescriptor buildDescriptor() {
    return OpenfinModuleDescriptor(
      id: ModuleIds.library,
      version: moduleVersion,
      featureFlagId: FeatureFlagIds.moduleLibrary,
      routePath: OpenfinRoutePaths.library,
      requiredIntegrations: const <IntegrationType>{IntegrationType.jellyfin},
      dockDestination: const DockDestinationDescriptor(
        iconKey: ModuleIds.library,
        labelKey: 'dockDestinationLibrary',
        displayOrder: dockDisplayOrder,
      ),
      featureFlags: <FeatureFlagDefinition>[
        FeatureFlagDefinition(
          id: FeatureFlagIds.moduleLibrary,
          scope: FeatureFlagScope.module,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagModuleLibraryTitle',
          descriptionKey: 'flagModuleLibraryDescription',
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.sectionLibraryFilters,
          scope: FeatureFlagScope.section,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagSectionLibraryFiltersTitle',
          descriptionKey: 'flagSectionLibraryFiltersDescription',
          dependsOnFlags: const <String>[FeatureFlagIds.moduleLibrary],
        ),
      ],
    );
  }
}

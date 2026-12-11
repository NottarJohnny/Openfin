import 'package:openfin_core/openfin_core.dart';

/// Module manifest registering `feature_catalogue` inside Openfin's
/// `ModuleRegistry`.
///
/// Contributes:
/// - Level-1 destination `module.catalogue` (Dock #1, `/catalogue`, requires
///   [IntegrationType.seerr]).
/// - Level-2 section flag `section.catalogue.filters` controlling the Top
///   Control Bar Filter button & Glass Filter Popup.
/// - Level-2 section flag `section.catalogue.trending` & section descriptor
///   `catalogue.section.trending` targeting `UiSlotIds.catalogueForYouSections`.
abstract final class CatalogueModuleManifest {
  /// Semantic version of the Catalogue module.
  static const String moduleVersion = '0.1.0';

  /// Canonical Floating Glass Dock display order for Catalogue (1st / leftmost).
  static const int dockDisplayOrder = 10;

  /// Stable section identifier for the Seerr Trending discovery section inside
  /// `UiSlotIds.catalogueForYouSections`.
  static const String trendingSectionId = 'catalogue.section.trending';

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

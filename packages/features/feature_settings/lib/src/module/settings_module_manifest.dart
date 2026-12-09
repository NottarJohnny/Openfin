import 'package:openfin_core/openfin_core.dart';

/// Module manifest registering `feature_settings` inside Openfin's
/// `ModuleRegistry`.
///
/// Marks `settings` as `isCoreRequired: true` (Dock #4, `/settings`) and
/// contributes two toggleable Level-2 UI sections:
/// - **Runtime Diagnostics** (`section.settings.diagnostics`, default ON)
/// - **Glass Surface Gallery** (`section.settings.glass_gallery`, experimental,
///   default OFF)
abstract final class SettingsModuleManifest {
  /// Semantic version of the Settings module.
  static const String moduleVersion = '0.1.0';

  /// Canonical Floating Glass Dock display order for Settings (4th / rightmost).
  static const int dockDisplayOrder = 40;

  /// Stable section identifier for the Runtime Diagnostics Level-2 section.
  static const String runtimeDiagnosticsSectionId =
      'settings.section.runtime_diagnostics';

  /// Stable section identifier for the Glass Surface Gallery Level-2 section.
  static const String glassSurfaceGallerySectionId =
      'settings.section.glass_surface_gallery';

  /// Stable section identifier for the Seerr Integration Level-2 section.
  static const String seerrIntegrationSectionId =
      'settings.section.integration_seerr';

  /// Builds the canonical [OpenfinModuleDescriptor] for `feature_settings`.
  static OpenfinModuleDescriptor buildDescriptor() {
    return OpenfinModuleDescriptor(
      id: ModuleIds.settings,
      version: moduleVersion,
      featureFlagId: FeatureFlagIds.moduleSettings,
      routePath: OpenfinRoutePaths.settings,
      isCoreRequired: true,
      dockDestination: const DockDestinationDescriptor(
        iconKey: ModuleIds.settings,
        labelKey: 'dockDestinationSettings',
        displayOrder: dockDisplayOrder,
      ),
      featureFlags: <FeatureFlagDefinition>[
        FeatureFlagDefinition(
          id: FeatureFlagIds.moduleSettings,
          scope: FeatureFlagScope.module,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagModuleSettingsTitle',
          descriptionKey: 'flagModuleSettingsDescription',
          isCoreRequired: true,
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.sectionSettingsDiagnostics,
          scope: FeatureFlagScope.section,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagSectionSettingsDiagnosticsTitle',
          descriptionKey: 'flagSectionSettingsDiagnosticsDescription',
          dependsOnFlags: const <String>[FeatureFlagIds.moduleSettings],
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.sectionSettingsGlassGallery,
          scope: FeatureFlagScope.section,
          lifecycle: FeatureFlagLifecycle.experimental,
          defaultEnabled: false,
          titleKey: 'flagSectionSettingsGlassGalleryTitle',
          descriptionKey: 'flagSectionSettingsGlassGalleryDescription',
          dependsOnFlags: const <String>[FeatureFlagIds.moduleSettings],
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.settingsIntegrationSeerr,
          scope: FeatureFlagScope.section,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagSettingsIntegrationSeerrTitle',
          descriptionKey: 'flagSettingsIntegrationSeerrDescription',
          dependsOnFlags: const <String>[FeatureFlagIds.moduleSettings],
        ),
      ],
      sections: <OpenfinSectionDescriptor>[
        OpenfinSectionDescriptor(
          id: runtimeDiagnosticsSectionId,
          slotId: UiSlotIds.settingsDiagnostics,
          featureFlagId: FeatureFlagIds.sectionSettingsDiagnostics,
          priority: 10,
          titleKey: 'flagSectionSettingsDiagnosticsTitle',
        ),
        OpenfinSectionDescriptor(
          id: glassSurfaceGallerySectionId,
          slotId: UiSlotIds.settingsAppearance,
          featureFlagId: FeatureFlagIds.sectionSettingsGlassGallery,
          priority: 10,
          titleKey: 'flagSectionSettingsGlassGalleryTitle',
        ),
        OpenfinSectionDescriptor(
          id: seerrIntegrationSectionId,
          slotId: UiSlotIds.settingsIntegrations,
          featureFlagId: FeatureFlagIds.settingsIntegrationSeerr,
          priority: 20,
          titleKey: 'flagSettingsIntegrationSeerrTitle',
        ),
      ],
    );
  }
}

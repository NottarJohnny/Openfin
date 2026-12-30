import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:openfin_core/openfin_core.dart';

/// Module manifest registering `feature_settings` inside Openfin's
/// `ModuleRegistry`.
///
/// Marks `settings` as `isCoreRequired: true` (Dock #4, `/settings`) and
/// contributes toggleable Level-2 UI sections plus capability flags:
/// - **Runtime Diagnostics** (`section.settings.diagnostics`, default ON)
/// - **Glass Surface Gallery** (`section.settings.glass_gallery`, experimental,
///   default OFF)
/// - **Network & VPN Transport** (`section.settings.network_transport.enabled`,
///   default ON on native targets, `priority: 5`)
/// - **Jellyfin Integration** (`settings.integration.jellyfin`, default ON,
///   `priority: 10`)
/// - **Seerr Integration** (`settings.integration.seerr`, default ON,
///   `priority: 20`)
/// - **UI Components Customization** (`settings.section.component_variants`,
///   default ON, `priority: 10`)
/// - **Spotlight Backdrop Carousel (`16:9`)**
///   (`component.carousel.spotlight_backdrop`, capability, default ON)
/// - **Isolated WireGuard VPN Transport**
///   (`capability.vpn.wireguard.enabled`, capability, default ON on native
///   targets and OFF on Web)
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

  /// Stable section identifier for Tab #1 (`Network & VPN`, `priority: 5`)
  /// inside `UiSlotIds.settingsIntegrations`.
  static const String networkTransportIntegrationSectionId =
      'settings.section.integration_network_transport';

  /// Stable section identifier for the Jellyfin Integration Level-2 section.
  static const String jellyfinIntegrationSectionId =
      'settings.section.integration_jellyfin';

  /// Stable section identifier for the Seerr Integration Level-2 section.
  static const String seerrIntegrationSectionId =
      'settings.section.integration_seerr';

  /// Stable section identifier for the UI Components customization Level-2
  /// section rendered inside `UiSlotIds.settingsComponents`.
  static const String componentVariantsSectionId =
      'settings.section.component_variants';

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
          id: FeatureFlagIds.capabilityVpnWireguardEnabled,
          scope: FeatureFlagScope.capability,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: !kIsWeb,
          titleKey: 'flagCapabilityVpnWireguardTitle',
          descriptionKey: 'flagCapabilityVpnWireguardDescription',
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.sectionSettingsNetworkTransportEnabled,
          scope: FeatureFlagScope.section,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagSectionSettingsNetworkTransportTitle',
          descriptionKey: 'flagSectionSettingsNetworkTransportDescription',
          dependsOnFlags: const <String>[
            FeatureFlagIds.moduleSettings,
            FeatureFlagIds.capabilityVpnWireguardEnabled,
          ],
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.settingsIntegrationJellyfin,
          scope: FeatureFlagScope.section,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagSettingsIntegrationJellyfinTitle',
          descriptionKey: 'flagSettingsIntegrationJellyfinDescription',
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
        FeatureFlagDefinition(
          id: FeatureFlagIds.settingsSectionComponentVariants,
          scope: FeatureFlagScope.section,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagSettingsSectionComponentVariantsTitle',
          descriptionKey: 'flagSettingsSectionComponentVariantsDescription',
          dependsOnFlags: const <String>[FeatureFlagIds.moduleSettings],
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.componentCarouselSpotlightBackdrop,
          scope: FeatureFlagScope.capability,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagComponentCarouselSpotlightBackdropTitle',
          descriptionKey: 'flagComponentCarouselSpotlightBackdropDescription',
          dependsOnFlags: const <String>[
            FeatureFlagIds.settingsSectionComponentVariants,
          ],
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.capabilityDetailTrailers,
          scope: FeatureFlagScope.capability,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagCapabilityDetailTrailersTitle',
          descriptionKey: 'flagCapabilityDetailTrailersDescription',
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.detailFeatureBackgroundTrailerAutoplay,
          scope: FeatureFlagScope.capability,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagDetailBackgroundTrailerAutoplayTitle',
          descriptionKey: 'flagDetailBackgroundTrailerAutoplayDescription',
          dependsOnFlags: const <String>[
            FeatureFlagIds.capabilityDetailTrailers,
          ],
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.capabilityDetailCredits,
          scope: FeatureFlagScope.capability,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagCapabilityDetailCreditsTitle',
          descriptionKey: 'flagCapabilityDetailCreditsDescription',
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.tvFeatureOverscanSafeArea,
          scope: FeatureFlagScope.capability,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagTvOverscanSafeAreaTitle',
          descriptionKey: 'flagTvOverscanSafeAreaDescription',
          supportedPlatforms: OpenfinAppPlatform.tvOnly,
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.tvFeatureCollapsibleNavigationRail,
          scope: FeatureFlagScope.capability,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagTvCollapsibleNavigationRailTitle',
          descriptionKey: 'flagTvCollapsibleNavigationRailDescription',
          supportedPlatforms: OpenfinAppPlatform.tvOnly,
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.capabilityOnboardingPhoneCompanion,
          scope: FeatureFlagScope.capability,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: false,
          titleKey: 'flagCapabilityOnboardingPhoneCompanionTitle',
          descriptionKey: 'flagCapabilityOnboardingPhoneCompanionDescription',
          dependsOnFlags: const <String>[FeatureFlagIds.moduleSettings],
          supportedPlatforms: OpenfinAppPlatform.nativeOnly,
          platformDefaultOverrides: const <OpenfinAppPlatform, bool>{
            OpenfinAppPlatform.tv: true,
          },
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.capabilityJellyfinQuickConnect,
          scope: FeatureFlagScope.capability,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagCapabilityJellyfinQuickConnectTitle',
          descriptionKey: 'flagCapabilityJellyfinQuickConnectDescription',
          dependsOnFlags: const <String>[
            FeatureFlagIds.settingsIntegrationJellyfin,
          ],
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
          id: networkTransportIntegrationSectionId,
          slotId: UiSlotIds.settingsIntegrations,
          featureFlagId: FeatureFlagIds.sectionSettingsNetworkTransportEnabled,
          priority: 5,
          titleKey: 'flagSectionSettingsNetworkTransportTitle',
        ),
        OpenfinSectionDescriptor(
          id: jellyfinIntegrationSectionId,
          slotId: UiSlotIds.settingsIntegrations,
          featureFlagId: FeatureFlagIds.settingsIntegrationJellyfin,
          priority: 10,
          titleKey: 'flagSettingsIntegrationJellyfinTitle',
        ),
        OpenfinSectionDescriptor(
          id: seerrIntegrationSectionId,
          slotId: UiSlotIds.settingsIntegrations,
          featureFlagId: FeatureFlagIds.settingsIntegrationSeerr,
          priority: 20,
          titleKey: 'flagSettingsIntegrationSeerrTitle',
        ),
        OpenfinSectionDescriptor(
          id: componentVariantsSectionId,
          slotId: UiSlotIds.settingsComponents,
          featureFlagId: FeatureFlagIds.settingsSectionComponentVariants,
          priority: 10,
          titleKey: 'flagSettingsSectionComponentVariantsTitle',
        ),
      ],
    );
  }
}

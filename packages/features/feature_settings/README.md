# `feature_settings`

Core-required Openfin feature module (`isCoreRequired: true`) providing the Adaptive Master-Detail **Settings** experience, reactive Riverpod preference/flag/vault providers, and extensible Settings UI slots.

## Responsibility
- Registers the `settings` Level-1 module (`SettingsModuleManifest`) with five Level-2 sections and one component capability flag: **Runtime Diagnostics** (`section.settings.diagnostics`, default ON), **Glass Surface Gallery** (`section.settings.glass_gallery`, experimental, default OFF), **Jellyfin Integration** (`settings.integration.jellyfin`, permanent, default ON, `priority: 10`), **Seerr Integration** (`settings.integration.seerr`, permanent, default ON, `priority: 20`), **UI Component Customization** (`settings.section.component_variants`, permanent, default ON, `priority: 10`), and **Spotlight Backdrop Carousel (`16:9`)** (`component.carousel.spotlight_backdrop`, capability, permanent, default ON).
- Provides Riverpod providers/notifiers for persistent theme preferences (`themePreferencesProvider`), language preference (`languagePreferenceProvider`), Media Detail metadata pill visibility preferences (`mediaDetailPreferencesProvider`, pre-hydrated pre-first-frame), live feature flags (`featureFlagsProvider`), dynamic UI component variant preferences & resolution (`componentRegistryProvider`, `componentVariantPreferencesServiceProvider`, `componentVariantPreferencesProvider`, `resolvedComponentVariantProvider`, `availableComponentVariantsProvider`), synchronous Frame 1 pre-hydration (`startupPreferencesSnapshotProvider`), isolated encrypted server session credentials (`secureKeyValueStoreProvider`, `serverCredentialsVaultServiceProvider`), live Jellyfin connection orchestration (`jellyfinConnectionServiceProvider`, `jellyfinDeviceIdServiceProvider`, `jellyfinConnectionProvider`), and live Seerr connection orchestration (`seerrConnectionServiceProvider`, `seerrConnectionProvider`).
- Renders the 5-category Adaptive Master-Detail `SettingsModulePage`: **Appearance & Language**, **Modules & Feature Flags**, **Integrations**, **UI Components**, and **About & Diagnostics**.

## Public API Surface
Exported exclusively through `package:feature_settings/feature_settings.dart`:
- **Module Manifest**: `SettingsModuleManifest`.
- **Localization**: `FeatureSettingsLocalizations`, `SettingsErrorMessageResolver`.
- **State & Providers**: `localKeyValueStoreProvider`, `secureKeyValueStoreProvider`, `serverCredentialsVaultServiceProvider`, `componentRegistryProvider`, `componentVariantPreferencesServiceProvider`, `componentVariantPreferencesProvider`, `ComponentVariantPreferencesNotifier`, `ComponentVariantPreferencesViewState`, `resolvedComponentVariantProvider`, `availableComponentVariantsProvider`, `jellyfinConnectionServiceProvider`, `jellyfinDeviceIdServiceProvider`, `jellyfinConnectionProvider`, `JellyfinConnectionNotifier`, `JellyfinConnectionViewState`, `seerrConnectionServiceProvider`, `seerrConnectionProvider`, `SeerrConnectionNotifier`, `SeerrConnectionViewState`, `startupPreferencesSnapshotProvider`, `themePreferencesServiceProvider`, `themePreferencesProvider`, `ThemePreferencesNotifier`, `ThemePreferencesViewState`, `languagePreferenceServiceProvider`, `languagePreferenceProvider`, `LanguagePreferenceNotifier`, `LanguagePreferenceViewState`, `mediaDetailPreferencesServiceProvider`, `mediaDetailPreferencesProvider`, `MediaDetailPreferencesNotifier`, `MediaDetailPreferencesViewState`, `featureFlagDefinitionsProvider`, `featureFlagServiceProvider`, `featureFlagsProvider`, `FeatureFlagsNotifier`, `FeatureFlagsViewState`, `bootstrapGreetingServiceProvider`, `bootstrapGreetingProvider`, `settingsSlotEntriesProvider`.
- **Pages, Sections & Factories**: `SettingsModulePage`, `ComponentVariantsSectionWidget`, `MediaCarouselVariantWidgetFactory`, `RuntimeDiagnosticsSectionWidget`, `GlassSurfaceGallerySectionWidget`, `JellyfinIntegrationSectionWidget`, `SeerrIntegrationSectionWidget`.

## Modules & Feature Flags
- `module.settings` (`isCoreRequired: true`, permanent, locked ON)
- `section.settings.diagnostics` (`settings.diagnostics`, permanent, default ON, depends on `module.settings`)
- `section.settings.glass_gallery` (`settings.appearance`, experimental, default OFF, depends on `module.settings`)
- `settings.integration.jellyfin` (`settings.integrations`, permanent, default ON, `priority: 10`, depends on `module.settings`)
- `settings.integration.seerr` (`settings.integrations`, permanent, default ON, `priority: 20`, depends on `module.settings`)
- `settings.section.component_variants` (`settings.components`, permanent, default ON, `priority: 10`, depends on `module.settings`)
- `component.carousel.spotlight_backdrop` (capability, permanent, default ON, depends on `settings.section.component_variants`)

## Allowed Dependencies & Invariants
- **Allowed internal Openfin dependencies**: `openfin_core` and `openfin_design_system` only (zero horizontal feature imports, zero connector imports, barrel-only imports).
- **Internal organization**: Organized layer-first (`domain/`, `presentation/`, `module/`, `l10n/`), with thematic subfolders under `presentation/providers/` (`bootstrap/`, `components/`, `feature_flags/`, `integrations/`, `preferences/`, `storage/`) and `presentation/widgets/` (`appearance/`, `components/`, `diagnostics/`, `integrations/`, `modules/`, `navigation/`) mirrored identically in `test/`.
- **Zero hardcoded strings**: Ships its own EN + FR `FeatureSettingsLocalizations` delegate.

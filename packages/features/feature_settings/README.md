# `feature_settings`

Core-required Openfin feature module (`isCoreRequired: true`) providing the Adaptive Master-Detail **Settings** experience, reactive Riverpod preference/flag/vault providers, and extensible Settings UI slots.

## Responsibility
- Registers the `settings` Level-1 module (`SettingsModuleManifest`) with three Level-2 sections: **Runtime Diagnostics** (`section.settings.diagnostics`, default ON), **Glass Surface Gallery** (`section.settings.glass_gallery`, experimental, default OFF), and **Seerr Integration** (`settings.integration.seerr`, permanent, default ON).
- Provides Riverpod providers/notifiers for persistent theme preferences (`themePreferencesProvider`), language preference (`languagePreferenceProvider`), live feature flags (`featureFlagsProvider`), synchronous Frame 1 pre-hydration (`startupPreferencesSnapshotProvider`), isolated encrypted server session credentials (`secureKeyValueStoreProvider`, `serverCredentialsVaultServiceProvider`), and live Seerr connection orchestration (`seerrConnectionServiceProvider`, `seerrConnectionProvider`).
- Renders the 5-category Adaptive Master-Detail `SettingsModulePage`: **Appearance & Language**, **Modules & Feature Flags**, **Integrations**, **UI Components**, and **About & Diagnostics**.

## Public API Surface
Exported exclusively through `package:feature_settings/feature_settings.dart`:
- **Module Manifest**: `SettingsModuleManifest`.
- **Localization**: `FeatureSettingsLocalizations`, `SettingsErrorMessageResolver`.
- **State & Providers**: `localKeyValueStoreProvider`, `secureKeyValueStoreProvider`, `serverCredentialsVaultServiceProvider`, `seerrConnectionServiceProvider`, `seerrConnectionProvider`, `SeerrConnectionNotifier`, `SeerrConnectionViewState`, `startupPreferencesSnapshotProvider`, `themePreferencesServiceProvider`, `themePreferencesProvider`, `ThemePreferencesNotifier`, `ThemePreferencesViewState`, `languagePreferenceServiceProvider`, `languagePreferenceProvider`, `LanguagePreferenceNotifier`, `LanguagePreferenceViewState`, `featureFlagDefinitionsProvider`, `featureFlagServiceProvider`, `featureFlagsProvider`, `FeatureFlagsNotifier`, `FeatureFlagsViewState`, `bootstrapGreetingServiceProvider`, `bootstrapGreetingProvider`, `settingsSlotEntriesProvider`.
- **Pages & Sections**: `SettingsModulePage`, `RuntimeDiagnosticsSectionWidget`, `GlassSurfaceGallerySectionWidget`, `SeerrIntegrationSectionWidget`.

## Modules & Feature Flags
- `module.settings` (`isCoreRequired: true`, permanent, locked ON)
- `section.settings.diagnostics` (`settings.diagnostics`, permanent, default ON, depends on `module.settings`)
- `section.settings.glass_gallery` (`settings.appearance`, experimental, default OFF, depends on `module.settings`)
- `settings.integration.seerr` (`settings.integrations`, permanent, default ON, depends on `module.settings`)

## Allowed Dependencies & Invariants
- **Allowed internal Openfin dependencies**: `openfin_core` and `openfin_design_system` only (zero horizontal feature imports, zero connector imports, barrel-only imports).
- **Internal organization**: Organized layer-first (`domain/`, `presentation/`, `module/`, `l10n/`), with thematic subfolders under `presentation/providers/` (`bootstrap/`, `feature_flags/`, `integrations/`, `preferences/`, `storage/`) and `presentation/widgets/` (`appearance/`, `diagnostics/`, `integrations/`, `modules/`, `navigation/`) mirrored identically in `test/`.
- **Zero hardcoded strings**: Ships its own EN + FR `FeatureSettingsLocalizations` delegate.

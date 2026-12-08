# `feature_settings`

Core-required Openfin feature module (`isCoreRequired: true`) providing the Adaptive Master-Detail **Settings** experience, reactive Riverpod preference/flag/vault providers, and extensible Settings UI slots.

## Responsibility
- Registers the `settings` Level-1 module (`SettingsModuleManifest`) with two Level-2 sections: **Runtime Diagnostics** (`section.settings.diagnostics`, default ON) and **Glass Surface Gallery** (`section.settings.glass_gallery`, experimental, default OFF).
- Provides Riverpod providers/notifiers for persistent theme preferences (`themePreferencesProvider`), language preference (`languagePreferenceProvider`), live feature flags (`featureFlagsProvider`), synchronous Frame 1 pre-hydration (`startupPreferencesSnapshotProvider`), and isolated encrypted server session credentials (`secureKeyValueStoreProvider`, `serverCredentialsVaultServiceProvider`).
- Renders the 5-category Adaptive Master-Detail `SettingsModulePage`: **Appearance & Language**, **Modules & Feature Flags**, **Integrations**, **UI Components**, and **About & Diagnostics**.

## Public API Surface
Exported exclusively through `package:feature_settings/feature_settings.dart`:
- **Module Manifest**: `SettingsModuleManifest`.
- **Localization**: `FeatureSettingsLocalizations`, `SettingsErrorMessageResolver`.
- **State & Providers**: `localKeyValueStoreProvider`, `secureKeyValueStoreProvider`, `serverCredentialsVaultServiceProvider`, `startupPreferencesSnapshotProvider`, `themePreferencesServiceProvider`, `themePreferencesProvider`, `ThemePreferencesNotifier`, `ThemePreferencesViewState`, `languagePreferenceServiceProvider`, `languagePreferenceProvider`, `LanguagePreferenceNotifier`, `LanguagePreferenceViewState`, `featureFlagDefinitionsProvider`, `featureFlagServiceProvider`, `featureFlagsProvider`, `FeatureFlagsNotifier`, `FeatureFlagsViewState`, `bootstrapGreetingServiceProvider`, `bootstrapGreetingProvider`, `settingsSlotEntriesProvider`.
- **Pages & Sections**: `SettingsModulePage`, `RuntimeDiagnosticsSectionWidget`, `GlassSurfaceGallerySectionWidget`.

## Modules & Feature Flags
- `module.settings` (`isCoreRequired: true`, permanent, locked ON)
- `section.settings.diagnostics` (`settings.diagnostics`, permanent, default ON, depends on `module.settings`)
- `section.settings.glass_gallery` (`settings.appearance`, experimental, default OFF, depends on `module.settings`)

## Allowed Dependencies & Invariants
- **Allowed internal Openfin dependencies**: `openfin_core` and `openfin_design_system` only (zero horizontal feature imports, zero connector imports, barrel-only imports).
- **Zero hardcoded strings**: Ships its own EN + FR `FeatureSettingsLocalizations` delegate.

# `openfin_core`

Pure-Dart foundational contract, modular runtime registry, encrypted server credentials vault, and domain service layer shared across all Openfin packages and application shells.

## Responsibility
- Defines standardized Request (`BaseRequest`, `PaginatedRequest`) and Result (`BaseResult`, `ActionResult`, `ObjectResult<T>`, `CollectionResult<T>`, `OpenfinError`) contracts used across all core services, connectors, and feature use cases.
- Hosts Openfin's pure-Dart two-level modular runtime metadata (`OpenfinModuleDescriptor`, `OpenfinSectionDescriptor`, `DockDestinationDescriptor`), typed identifiers (`ModuleIds`, `FeatureFlagIds`, `UiSlotIds`, `OpenfinRoutePaths`, `OpenfinSettingsCategoryIds`, `OpenfinStorageKeys`, `OpenfinSecureStorageKeys`), and central `ModuleRegistry`.
- Provides persistent and in-memory domain services for live feature flags (`FeatureFlagService`, `PersistentFeatureFlagService`), language preferences (`LanguagePreferenceService`, `PersistentLanguagePreferenceService`), theme & Reduced Transparency preferences (`ThemePreferencesService`, `PersistentThemePreferencesService`, `InMemoryThemePreferencesService`), pre-first-frame startup hydration (`StartupPreferencesHydrationService`, `LocalStartupPreferencesHydrationService`), HTTPS-only (`https://`) server URL validation (`OpenfinServerUrlValidator`), isolated passwordless server credentials storage (`SecureKeyValueStore`, `InMemorySecureKeyValueStore`, `ServerCredentialsVaultService`, `EncryptedServerCredentialsVaultService`), and bootstrap greeting resolution (`BootstrapGreetingService`).

## Public API Surface
Exported exclusively through `package:openfin_core/openfin_core.dart`:
- **Results**: `BaseResult`, `ActionResult`, `ObjectResult<T>`, `CollectionResult<T>`, `ResultStatus`, `ResultActionType`, `OpenfinError`.
- **Requests**: `BaseRequest`, `PaginatedRequest`, `SortOrder`, `GetBootstrapGreetingRequest`, `GetThemePreferencesRequest`, `UpdateReducedTransparencyRequest`, `UpdateThemePreferencesRequest`, `ResetThemePreferencesRequest`, `GetFeatureFlagsRequest`, `SetFeatureFlagRequest`, `ResetFeatureFlagsRequest`, `GetLanguagePreferenceRequest`, `UpdateLanguagePreferenceRequest`, `ResetLanguagePreferenceRequest`, `GetJellyfinCredentialsRequest`, `SaveJellyfinCredentialsRequest`, `ClearJellyfinCredentialsRequest`, `GetSeerrCredentialsRequest`, `SaveSeerrCredentialsRequest`, `ClearSeerrCredentialsRequest`, `HydrateStartupPreferencesRequest`.
- **Constants**: `OpenfinErrorCodes`, `OpenfinErrorLocalizationKeys`, `ModuleIds`, `FeatureFlagIds`, `UiSlotIds`, `OpenfinRoutePaths`, `OpenfinSettingsCategoryIds`, `OpenfinStorageKeys`, `OpenfinSecureStorageKeys`.
- **Modular Registry & Models**: `ModuleRegistry`, `OpenfinModuleDescriptor`, `OpenfinSectionDescriptor`, `DockDestinationDescriptor`, `IntegrationType`, `FeatureFlagScope`, `FeatureFlagLifecycle`, `FeatureFlagDefinition`, `FeatureFlagState`, `OpenfinLanguagePreference`, `BootstrapGreeting`, `OpenfinThemeMode`, `OpenfinAccentRole`, `OpenfinColorValidator`, `OpenfinAccentPalette`, `OpenfinAccentPalettePreset`, `OpenfinAccentPalettePresets`, `OpenfinThemePreferences`, `OpenfinServerUrlValidator`, `JellyfinSessionCredentials`, `SeerrAuthMode`, `SeerrSessionCredentials`, `StartupPreferencesSnapshot`.
- **Services**: `LocalKeyValueStore`, `InMemoryKeyValueStore`, `SecureKeyValueStore`, `InMemorySecureKeyValueStore`, `ServerCredentialsVaultService`, `EncryptedServerCredentialsVaultService`, `StartupPreferencesHydrationService`, `LocalStartupPreferencesHydrationService`, `FeatureFlagService`, `PersistentFeatureFlagService`, `LanguagePreferenceService`, `PersistentLanguagePreferenceService`, `BootstrapGreetingService`, `LocalBootstrapGreetingService`, `ThemePreferencesService`, `InMemoryThemePreferencesService`, `PersistentThemePreferencesService`.

## Modules & Feature Flags
- Defines typed modular descriptors and flag contracts consumed by `feature_*` packages and app shells; does not register UI widgets directly.

## Allowed Dependencies & Invariants
- **Allowed internal Openfin dependencies**: None.
- **Pure-Dart invariant**: Strictly zero Flutter SDK (`package:flutter/...`) or `dart:ui` imports; verified automatically by `melos run verify:boundaries`.

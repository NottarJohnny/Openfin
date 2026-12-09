# `openfin_mobile`

Thin mobile Flutter composition root (Android & iOS) hosting Openfin's dynamic modular shell powered by `openfin_core`, `openfin_design_system`, `feature_settings`, `go_router`, `shared_preferences`, and `flutter_secure_storage`.

## Responsibility
- Initializes `SharedPreferencesKeyValueStore` (implementing `LocalKeyValueStore` for non-sensitive preferences) and device-bound `FlutterSecureStorageKeyValueStore` (implementing `SecureKeyValueStore` with `unlocked_this_device`, `synchronizable: false`, and isolated `'openfin_secure_vault_v1'` Android storage for HTTPS-only Jellyfin and Seerr session credentials).
- Executes pre-first-frame startup hydration via `OpenfinMobileBootstrap` (`LocalStartupPreferencesHydrationService`) before `runApp` so Frame 1 mounts immediately with persisted Theme Mode, 3-Role Accent Palette, Reduced Transparency, Locale, Floating Glass Dock items, and initial route without startup flashes, while surfacing localized non-blocking `ShellErrorBannerWidget` recovery notices whenever corrupted storage was safely restored.
- Builds Openfin Mobile's `ModuleRegistry` (`MobileModuleCatalog`) registering `Catalogue` (`feature_catalogue`), `Movies`, `Series`, and the core-required `Settings` module (`feature_settings`).
- Wires `DioJellyfinConnectionService` (`openfin_connector_jellyfin`), `DioSeerrConnectionService` (`openfin_connector_seerr`), and `DioSeerrCatalogueService` (`openfin_connector_seerr`) alongside reactive `catalogueSeerrSessionProvider` and `catalogueFeatureFlagsProvider` bridges at startup via `OpenfinMobileBootstrap`, keeping all connectors injectable for widget tests.
- Drives `FloatingGlassDockWidget` and `GoRouter` (`openfinMobileRouterProvider`) 100% dynamically from `ModuleRegistry` + `featureFlagsProvider`, with graceful route fallback when modules are disabled live and `ModuleErrorBoundaryWidget` isolation on every Level-1 module root.
- Mounts `CatalogueModulePage` (`feature_catalogue`) on `/catalogue` and parameterized reactive `JellyfinStatusModulePage` on `/movies` and `/series` linking directly to `/settings/integrations` and `/settings/modules`.

## Allowed Dependencies & Invariants
- **Composition root only**: imports `package:openfin_core/openfin_core.dart`, `package:openfin_connector_jellyfin/openfin_connector_jellyfin.dart`, `package:openfin_connector_seerr/openfin_connector_seerr.dart`, `package:openfin_design_system/openfin_design_system.dart`, `package:feature_catalogue/feature_catalogue.dart`, and `package:feature_settings/feature_settings.dart` via public barrels only (zero `/src/` cross-package imports).
- **Strict secret & transport hardening**: server authentication tokens and session cookies are persisted exclusively through device-bound `FlutterSecureStorageKeyValueStore` (never touching `SharedPreferencesKeyValueStore` or cloud backups), and `AndroidManifest.xml` enforces `android:allowBackup="false"`, `android:fullBackupContent="false"`, and `android:usesCleartextTraffic="false"` (`https://` only).
- **Zero hardcoded user-facing strings**: 100% EN (`app_en.arb`) and FR (`app_fr.arb`) localization coverage alongside `FeatureSettingsLocalizations.delegate`.

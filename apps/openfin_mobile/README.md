# `openfin_mobile`

Thin mobile Flutter composition root (Android & iOS) hosting Openfin's dynamic modular shell powered by `openfin_core`, `openfin_design_system`, `feature_settings`, `go_router`, and `shared_preferences`.

## Responsibility
- Initializes `SharedPreferencesKeyValueStore` (implementing `LocalKeyValueStore`) and wires Riverpod overrides for persistent feature flags, language preferences, and theme/Reduced Transparency preferences.
- Builds Openfin Mobile's `ModuleRegistry` (`MobileModuleCatalog`) registering `Catalogue`, `Movies`, `Series`, and the core-required `Settings` module (`feature_settings`).
- Drives `FloatingGlassDockWidget` and `GoRouter` (`openfinMobileRouterProvider`) 100% dynamically from `ModuleRegistry` + `featureFlagsProvider`, with graceful route fallback when modules are disabled live and `ModuleErrorBoundaryWidget` isolation on every Level-1 module root.
- Renders localized `UnconfiguredServerModulePage` placeholders for `Catalogue` (`Seerr`), `Movies` (`Jellyfin`), and `Series` (`Jellyfin`) linking directly to `/settings/integrations`.

## Allowed Dependencies & Invariants
- **Composition root only**: imports `package:openfin_core/openfin_core.dart`, `package:openfin_design_system/openfin_design_system.dart`, and `package:feature_settings/feature_settings.dart` via public barrels only (zero `/src/` cross-package imports).
- **Zero hardcoded user-facing strings**: 100% EN (`app_en.arb`) and FR (`app_fr.arb`) localization coverage alongside `FeatureSettingsLocalizations.delegate`.

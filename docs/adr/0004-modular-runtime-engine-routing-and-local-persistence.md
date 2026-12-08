# ADR 0004 — Modular Runtime Engine, Dynamic Routing & Local Persistence

- **Status**: Accepted
- **Date**: 2026-12-07
- **Issue**: [#6](https://github.com/NottarJohnny/Openfin/issues/6)

---

## Context

Openfin is designed as a two-level modular media client where every primary destination (`Catalogue`, `Movies`, `Series`, `Settings`) and every independent UI section can be toggled live at runtime via feature flags without coupling feature packages horizontally.

Before shipping real Jellyfin and Seerr connectors or media browsing modules, Openfin needed:
1. Pure-Dart metadata contracts (`OpenfinModuleDescriptor`, `OpenfinSectionDescriptor`, `DockDestinationDescriptor`, `ModuleRegistry`) inside `openfin_core` that remain 100% decoupled from Flutter (`dart:ui` / `IconData` / `BuildContext`).
2. Persistent local storage for non-sensitive preferences (feature flags, theme mode, 3-role accent palette, Reduced Transparency, and user language) without introducing Flutter plugin dependencies into `openfin_core` or `feature_*` packages.
3. Dynamic routing (`GoRouter`) whose Floating Glass Dock and route availability react immediately when feature flags are toggled live in Settings, while isolating runtime widget failures behind `ModuleErrorBoundaryWidget`.

---

## Decision

1. **Pure-Dart Modular Descriptors & `ModuleRegistry` in `openfin_core`**:
   - Define serializable, immutable descriptors (`OpenfinModuleDescriptor`, `OpenfinSectionDescriptor`, `DockDestinationDescriptor`, `FeatureFlagDefinition`, `FeatureFlagState`) and typed constants (`ModuleIds`, `FeatureFlagIds`, `UiSlotIds`, `OpenfinRoutePaths`, `OpenfinSettingsCategoryIds`, `OpenfinStorageKeys`) in `openfin_core`.
   - `ModuleRegistry` indexes modules, feature flags, and slot sections, resolving active dock destinations in canonical `displayOrder`, active slot sections in ascending `priority`, and graceful fallback routes when a module is disabled.
   - `FeatureFlagService` (`PersistentFeatureFlagService`) enforces `isCoreRequired` protection (Settings cannot be disabled), parent-child `dependsOnFlags` cascading (preserving child stored preferences), and corrupted-storage recovery (`ResultStatus.partialSuccess`).

2. **Storage Abstraction (`LocalKeyValueStore`)**:
   - Define `LocalKeyValueStore` in `openfin_core` with `InMemoryKeyValueStore` as the pure-Dart default for unit tests.
   - Implement `SharedPreferencesKeyValueStore` exclusively in the composition root (`apps/openfin_mobile`) using `shared_preferences`, keeping `openfin_core` and `feature_settings` 100% platform-agnostic.

3. **Domain-Agnostic UI Resilience & Slots in `openfin_design_system`**:
   - Provide `ModuleErrorBoundaryWidget`, `GlassSlotEntry`, `GlassSlotHostWidget`, and `GlassSelectableListTileWidget` in `openfin_design_system` with zero `openfin_core` dependencies.
   - All fallback cards and nested slot cards use `GlassSurfaceLevel.subtle` with `enableBlur: false` to stay strictly within the `<= 2` active `BackdropFilter` GPU budget.

4. **Dynamic `GoRouter` + `ShellRoute` in `apps/openfin_mobile`**:
   - Adopt `go_router` wired to `featureFlagsProvider` via `RouterRefreshListenable`.
   - `ShellRoute` hosts `OpenfinModularShellPage` and `FloatingGlassDockWidget` driven strictly by `ModuleRegistry.resolveActiveDockModules`.
   - Disabling a currently active module or deep-linking to a disabled route redirects cleanly to `ModuleRegistry.resolveFallbackRoutePath` (first enabled dock module or `Settings`).
   - Support deep-linking directly into Settings categories (`/settings/:categoryId`, e.g., `/settings/integrations`) from unconfigured server placeholders.

5. **First Feature Package (`packages/features/feature_settings`)**:
   - Ship `feature_settings` as a self-contained feature package (`openfin_core` + `openfin_design_system` only) with its own EN + FR `FeatureSettingsLocalizations` delegate, Riverpod preference/flag providers, Adaptive Master-Detail `SettingsModulePage`, and two Level-2 sections (`RuntimeDiagnosticsSectionWidget`, `GlassSurfaceGallerySectionWidget`).

---

## Consequences

- **Positive**:
  - `openfin_core` stays 100% pure Dart and `openfin_design_system` stays 100% domain-agnostic; `verify_dependency_boundaries.dart` continues to pass with zero exceptions.
  - Future feature packages (`feature_catalogue`, `feature_movies`, `feature_series`) and connectors (`openfin_connector_jellyfin`, `openfin_connector_seerr`) can register modules, flags, and Settings slot sections without modifying `feature_settings` or introducing horizontal feature imports.
  - Runtime widget failures in any Level-1 module or Level-2 section are isolated to compact Glass fallback cards with Retry recovery.
- **Trade-offs**:
  - Each feature package ships its own `l10n` delegate that must be registered in the host app shell's `MaterialApp.router.localizationsDelegates`.
  - Symbolic `iconKey` / `labelKey` strings in `openfin_core` descriptors require lightweight resolvers in the app shell / feature package to keep `openfin_core` free of Flutter UI types.

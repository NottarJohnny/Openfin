# Playfin — Plugins, Modular UI & Feature Flags Rules

Playfin is engineered so that **every page and every UI section is an independent module** that can be enabled or disabled **live at runtime** via feature flags, while laying clean foundations for future external plugins.

---

## 1. Two-Level Modularity Model

### Level 1 — Page Modules (Dock Destinations)
Each primary destination (`catalogue`, `movies`, `series`, `settings`) is a self-contained `PlayfinModule` registered in the `ModuleRegistry`:
- `id`: unique typed `ModuleId` (e.g., `ModuleIds.catalogue`).
- `version`: semantic version string.
- `featureFlagId`: the `FeatureFlagId` controlling whether the module is active.
- `isCoreRequired`: `bool` — **only `settings` is marked `isCoreRequired: true`** so users can never lock themselves out of configuring servers or re-enabling disabled modules.
- `requiredIntegrations`: set of `IntegrationType` (`jellyfin`, `seerr`, or empty).
- `dockDestination`: optional `DockDestinationDefinition` (icon, selected icon, localized label key, display order).
- `routes`: GoRouter routes contributed by the module.
- `sections`: list of Level-2 `PlayfinSection` definitions contributed by the module.

### Level 2 — Independent UI Sections & Slots
Every screen exposes named **UI Slots** (`UiSlotId`, e.g., `movies.home.sections`, `media.detail.actions`, `catalogue.discovery.sections`, `settings.integrations`).
- Any functional block (e.g., *Continue Watching*, *Recently Added Movies*, *Seerr Trending*, *Request on Seerr Button*, *Available on Jellyfin Badge*) MUST be implemented as an independent `PlayfinSection` bound to:
  - its own `FeatureFlagId`,
  - a target `UiSlotId`,
  - a display priority/order,
  - its required integrations (`jellyfin`, `seerr`, etc.),
  - a builder function returning its widget.
- **Cross-module UI enrichment without coupling**: for example, `feature_catalogue` (Seerr) can register a `SeerrRequestActionSection` into the `media.detail.actions` slot without `feature_movies` ever importing `feature_catalogue`.

---

## 2. Feature Flags Rules (Live Toggle at Runtime)

1. **Centralized Typed Definitions**:
   - Every feature flag is registered with a `FeatureFlagDefinition` containing:
     - `id` (`FeatureFlagId`),
     - `scope` (`module` | `section` | `capability`),
     - `lifecycle` (`permanent` for user-configurable modules/sections, or `experimental` with a review target),
     - `defaultEnabled` (`bool`),
     - `titleKey` & `descriptionKey` (l10n keys displayed in Settings → Modules & Feature Flags),
     - `dependsOnFlags` (optional parent flag — disabling a parent module automatically hides its child sections).
2. **Reactive Hot-Toggling**:
   - Feature flags are exposed via reactive Riverpod providers backed by persistent local storage.
   - Toggling a flag in **Settings** MUST immediately update:
     - the Floating Glass Dock (icons appear/disappear with smooth layout animation),
     - visible UI sections inside every active screen,
     - GoRouter route availability (if the user is currently on a route belonging to a newly disabled module, navigate gracefully to the first enabled dock destination or `settings`).
3. **Never Hardcode Feature Checks**:
   - Do not scatter `if (kDebugMode)` or raw string checks in UI code. Always read through the typed `FeatureFlagService` / Riverpod flag provider or a `FeatureFlagGateWidget`.

---

## 3. Resilience, Isolation & Offline Behavior

Every registered module and section MUST handle three runtime states cleanly:

1. **Flag Disabled**: renders nothing (`SizedBox.shrink()`), contributes zero routes/dock items, and triggers zero unnecessary network calls.
2. **Required Integration Missing or Offline**:
   - If Jellyfin is not configured or unreachable, `feature_movies` and `feature_series` show a clean Glass empty/reconnect state with a direct action button to **Settings → Integrations**, while `feature_catalogue` (Seerr) remains fully usable — and vice versa.
3. **Runtime Widget Failure (`ModuleErrorBoundary`)**:
   - Every module root and UI section slot MUST be wrapped inside `ModuleErrorBoundaryWidget`.
   - A rendering or state crash in one section/module MUST be caught, logged cleanly, and replaced by a compact Glass fallback card without crashing the app or blocking other modules.

---

## 4. Future External Plugin Readiness

Keep the `PlayfinModule` and `PlayfinSection` interfaces strictly serializable in metadata (`id`, `version`, `requiredIntegrations`, `featureFlagId`, `slotId`) and decoupled from static `switch` statements in the app shell. Adding dynamic/external plugin registration later should only require feeding additional module descriptors into `ModuleRegistry`.

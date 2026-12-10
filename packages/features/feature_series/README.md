# `feature_series`

Openfin's Jellyfin **Series** feature module delivering library-scoped TV series browsing, debounced search combined natively with server-side Jellyfin sort/filter criteria, infinite-scroll `2:3` poster grids with watched/unplayed episode indicators, and an injectable Adaptive Expandable Detail container.

## Responsibility
- Registers the Level-1 **Series** destination (`module.series`, Dock #3, `/series`, requiring `IntegrationType.jellyfin`) and the Level-2 **Series Filters** section flag (`section.series.filters`, depending on `module.series`).
- Renders a unified Top Control Bar with a horizontally scrollable TV library pill selector (`All` + user TV libraries when `>= 2` libraries exist, or a discrete header for `<= 1` library), a feature-flagged circular Filter button with active-filter count badge opening a Glass Filter Popup, and an expandable debounced search bar.
- Orchestrates generation-guarded concurrent requests, deduplicated infinite-scroll pagination, stale-genre cleanup on library switch, pull-to-refresh, live feature-flag reactions, and resilient unconfigured/offline/`401`/`403`/empty recovery states via `SeriesNotifier`.
- Exposes the injectable `UiSlotIds.seriesDetail` (`series.detail`) Detail container wrapped in `ModuleErrorBoundaryWidget` with a temporary TV series preview until full Detail views land.

## Public API Surface
Exported exclusively through `package:feature_series/feature_series.dart`:
- **Module**: `SeriesModuleManifest`
- **Page**: `SeriesModulePage`
- **State & Providers**: `jellyfinSeriesServiceProvider`, `SeriesJellyfinSessionState`, `seriesJellyfinSessionProvider`, `seriesFeatureFlagsProvider`, `seriesSlotEntriesProvider`, `SeriesFeedViewState`, `SeriesViewState`, `SeriesNotifier`, `seriesProvider`
- **Localization**: `FeatureSeriesLocalizations`

## Modules & Feature Flags
- `module.series` (`permanent`, default `true`, Dock #3 `/series`, requires `jellyfin`).
- `section.series.filters` (`permanent`, default `true`, `dependsOnFlags: [module.series]`).
- UI slot: `UiSlotIds.seriesDetail` (`series.detail`).

## Allowed Dependencies & Invariants
- **Allowed internal Openfin dependencies**: `openfin_core` and `openfin_design_system` only (zero horizontal imports to other `feature_*` or `openfin_connector_*` packages).
- **Blur & Accessibility budget**: Strictly `<= 2` active `BackdropFilter` layers (zero blur on poster cards, pills, search field, circular buttons, badges, and pagination footer), full Reduced Transparency fallback, ICU-pluralized screen-reader semantics for unplayed episode counts, and `context.openfinDockBottomInset` scroll clearance.
- **Localization**: 100% EN (`app_en.arb`) and FR (`app_fr.arb`) copy including ICU plurals; zero hardcoded user-facing strings.

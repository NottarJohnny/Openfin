# `feature_movies`

Openfin's Jellyfin **Movies** feature module delivering library-scoped browsing, debounced search combined natively with server-side Jellyfin sort/filter criteria, infinite-scroll `2:3` poster grids, watch-state indicators, and an injectable Adaptive Expandable Detail container.

## Responsibility
- Registers the Level-1 **Movies** destination (`module.movies`, Dock #2, `/movies`, requiring `IntegrationType.jellyfin`) and the Level-2 **Movies Filters** section flag (`section.movies.filters`, depending on `module.movies`).
- Renders a unified Top Control Bar with a horizontally scrollable library pill selector (`All` + user movie libraries when `>= 2` libraries exist, or a discrete header for `<= 1` library), a feature-flagged circular Filter button with active-filter count badge opening a Glass Filter Popup, and an expandable debounced search bar.
- Orchestrates generation-guarded concurrent requests, deduplicated infinite-scroll pagination, pull-to-refresh, live feature-flag reactions, and resilient unconfigured/offline/`401`/`403`/empty recovery states via `MoviesNotifier`.
- Exposes the injectable `UiSlotIds.moviesDetail` (`movies.detail`) Detail container wrapped in `ModuleErrorBoundaryWidget` with a temporary movie preview until full Detail views land.

## Public API Surface
Exported exclusively through `package:feature_movies/feature_movies.dart`:
- **Module**: `MoviesModuleManifest`
- **Page**: `MoviesModulePage`
- **State & Providers**: `jellyfinMoviesServiceProvider`, `MoviesJellyfinSessionState`, `moviesJellyfinSessionProvider`, `moviesFeatureFlagsProvider`, `moviesSlotEntriesProvider`, `MoviesFeedViewState`, `MoviesViewState`, `MoviesNotifier`, `moviesProvider`
- **Localization**: `FeatureMoviesLocalizations`

## Modules & Feature Flags
- `module.movies` (`permanent`, default `true`, Dock #2 `/movies`, requires `jellyfin`).
- `section.movies.filters` (`permanent`, default `true`, `dependsOnFlags: [module.movies]`).
- UI slot: `UiSlotIds.moviesDetail` (`movies.detail`).

## Allowed Dependencies & Invariants
- **Allowed internal Openfin dependencies**: `openfin_core` and `openfin_design_system` only (zero horizontal imports to other `feature_*` or `openfin_connector_*` packages).
- **Blur & Accessibility budget**: Strictly `<= 2` active `BackdropFilter` layers (zero blur on poster cards, pills, search field, circular buttons, badges, progress bars, and pagination footer), full Reduced Transparency fallback, and `context.openfinDockBottomInset` scroll clearance.
- **Localization**: 100% EN (`app_en.arb`) and FR (`app_fr.arb`) copy; zero hardcoded user-facing strings.

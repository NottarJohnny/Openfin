# ADR-0008: Unified Jellyfin Library Module & Three-Destination Floating Glass Dock

- **Status:** Accepted
- **Date:** 2026-12-10
- **Related Issue:** [#27](https://github.com/NottarJohnny/Openfin/issues/27)

---

## Context

Early Openfin architecture split Jellyfin personal media browsing into two separate Level-1 dock destinations and feature packages (`feature_movies` at `/movies` and `feature_series` at `/series`), resulting in a 4-destination Floating Glass Dock (`Catalogue`, `Movies`, `Series`, `Settings`).

Meanwhile, `feature_catalogue` (#10, #28) established a streamlined single-row Top Control Bar pattern combining:
- a pill segmented tab switcher (`GlassSegmentedControlWidget`) showing icons for all tabs and expanding the text label only for the active tab,
- a feature-flagged circular Filter button with an active-filter count badge, and
- a circular Search toggle button expanding a full-width debounced search field underneath.

Maintaining separate `feature_movies` and `feature_series` packages created duplicated browse/grid/filter/recovery scaffolding, split Jellyfin personal media across two dock entries, and diverged from Catalogue's browse ergonomics.

---

## Decision

1. **Three-Destination Floating Glass Dock:**
   - Consolidate Openfin's top-level navigation to **3 primary destinations**:
     1. **Catalogue** (`module.catalogue`, `/catalogue` — Seerr discovery & requests)
     2. **Library** (`module.library`, `/library` — Unified Jellyfin personal Movies & Series)
     3. **Settings** (`module.settings`, `/settings` — Core configuration, integrations, feature flags)
2. **Retire `feature_movies` and `feature_series`; Introduce `feature_library`:**
   - Remove `packages/features/feature_movies` and `packages/features/feature_series` along with legacy `ModuleIds.movies`/`series`, `OpenfinRoutePaths.movies`/`series`, `FeatureFlagIds.moduleMovies`/`moduleSeries`/`sectionMoviesFilters`/`sectionSeriesFilters`, and `UiSlotIds.moviesDetail`/`seriesDetail`.
   - Introduce `packages/features/feature_library` with `Movies` (default) and `Series` tabs, independent per-tab state preservation (libraries, sub-library scope, sort/filters, genres, pagination, scroll offset, selection), shared debounced search with `loadedSearchQuery` auto-refresh on tab switch, and simultaneous Search + native Jellyfin Filters (including Release/Premiere Year range via `MinPremiereDate`/`MaxPremiereDate` and Minimum Community Rating via `MinCommunityRating`).
3. **Promote Shared Browse Controls to `openfin_design_system`:**
   - Extract `GlassBrowseTopControlBarWidget<T>` and `GlassRangeInputRowWidget` into `packages/openfin_design_system` so `feature_catalogue` and `feature_library` share identical Top Control Bar and range-input ergonomics with zero horizontal feature-to-feature imports.
4. **Single Injectable Detail Slot (`UiSlotIds.libraryDetail`):**
   - Expose one unified detail slot (`UiSlotIds.libraryDetail`) accepting a typed sealed `LibrarySelectedItem` union (`LibrarySelectedMovie` | `LibrarySelectedSeries`), backed by a shared `LibraryDetailScaffoldWidget` and media-type-specific sections (`LibraryMovieDetailSectionWidget` / `LibrarySeriesDetailSectionWidget`), giving downstream **#13** (Full Detail Views) and **#24** (Video Player) a single clean injection contract.

---

## Consequences

### Positive
- Simpler, more balanced 3-destination Floating Glass Dock with clear separation between **Catalogue** (Seerr external discovery) and **Library** (Jellyfin personal media).
- Zero code duplication between `feature_catalogue` and `feature_library` top control bars and range inputs while preserving strict package isolation.
- Unified Settings → Modules & Feature Flags surface (`module.library` + `section.library.filters`) without redundant Movies/Series toggles.
- Single extensible `UiSlotIds.libraryDetail` contract for downstream Detail and Player features.

### Trade-offs & Mitigations
- Existing `openfin_core` Jellyfin service contracts (`JellyfinMoviesService`, `JellyfinSeriesService`) remain cleanly separated at the service layer while being orchestrated together inside `feature_library`, keeping connector responsibilities cohesive and avoiding breaking API changes.
- Legacy routes `/movies` and `/series` are retired; any unknown or disabled route redirects gracefully via `ModuleRegistry.resolveFallbackRoutePath`.

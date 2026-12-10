# `feature_library`

Unified Jellyfin personal media **Library** module (`module.library`, route `/library`, Dock #2) combining **Movies** and **Series** tabs behind Openfin's shared Catalogue-style Glass browsing experience.

## Responsibility
- Provides a single-row browse Top Control Bar (`GlassBrowseTopControlBarWidget<LibraryTab>`) with an active-tab-only pill switcher (`Movies` / `Series`), feature-flagged circular Filter button with active-filter count badge, and Reduced-Motion-aware expandable debounced search field.
- Shares search query and search-bar expansion across `Movies` and `Series` tabs with automatic page-1 refresh on tab switch when the target tab's `loadedSearchQuery` is stale, while preserving independent per-tab loaded items, pagination cursor, scroll position, sub-library scope, filter criteria, genres, and selection.
- Combines Search and Filters simultaneously via native Jellyfin `Users/{userId}/Items` queries (dynamic Library Scope when `>= 2` libraries exist, 8 Sort options, library-scoped Genre with non-blocking Retry, Release/Premiere Year range, Minimum Community Rating, Watch Status, and Favorites Only).
- Exposes a single injectable Detail UI slot (`UiSlotIds.libraryDetail`) backed by a shared base Glass detail scaffold (`LibraryDetailScaffoldWidget`) and media-type-specific content sections (`LibraryMovieDetailSectionWidget` / `LibrarySeriesDetailSectionWidget`).

## Public API Surface
Exported exclusively through `package:feature_library/feature_library.dart`:
- **Module**: `LibraryModuleManifest`.
- **Page & Detail Contract**: `LibraryModulePage`, `LibraryTab`, `LibrarySelectedItem`, `LibrarySelectedMovie`, `LibrarySelectedSeries`.
- **Providers & State**: `libraryProvider`, `LibraryNotifier`, `LibraryViewState`, `LibraryMoviesTabState`, `LibrarySeriesTabState`, `LibraryFeedViewState`, `jellyfinLibraryMoviesServiceProvider`, `jellyfinLibrarySeriesServiceProvider`, `libraryFeatureFlagsProvider`, `libraryJellyfinSessionProvider`, `LibraryJellyfinSessionState`, `librarySlotEntriesProvider`.
- **Localization**: `FeatureLibraryLocalizations` (`en` + `fr`).

## Modules & Feature Flags
- `ModuleIds.library` / `FeatureFlagIds.moduleLibrary` (`module.library`, default `true`, requires `IntegrationType.jellyfin`).
- `FeatureFlagIds.sectionLibraryFilters` (`section.library.filters`, default `true`, depends on `module.library`).
- UI Slot: `UiSlotIds.libraryDetail` (`library.detail`).

## Allowed Dependencies & Invariants
- **Allowed internal Openfin dependencies**: `openfin_core`, `openfin_design_system` only (zero horizontal imports to `feature_catalogue` or `feature_settings`, zero concrete connector imports).
- **Blur & Accessibility**: Respects `<= 2` stacked `BackdropFilter` layers, zero blur inside scrolling poster cards, Reduced Transparency, Reduced Motion, and full-bleed dock underlay (`openfinDockBottomInset`).

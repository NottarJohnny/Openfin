# Implementation Plan — Unified Jellyfin Library Module (#27)

> **Tracking & Workspace**
> - **GitHub Issue:** [#27](https://github.com/NottarJohnny/Openfin/issues/27) *(Functional Specification updated)*
> - **Draft PR:** [#29](https://github.com/NottarJohnny/Openfin/pull/29)
> - **Branch & Worktree:** `feat/27-unified-jellyfin-library` at `C:\Users\johnn\Documents\DEV\openfin-worktrees\feat-27-unified-jellyfin-library`

> [!NOTE]
> **3 Workspace-Wide Dependencies Confirmed During Codebase Inspection:**
> 1. **Melos 8 Workspace Configuration (`pubspec.yaml`):** Per ADR 0002, Openfin has no root `melos.yaml`; Melos 8 workspace entries live in root `pubspec.yaml` (`workspace:` list). Replacing `feature_movies` + `feature_series` with `feature_library` updates root `pubspec.yaml` directly. `tool/verify_dependency_boundaries.dart` discovers packages dynamically and needs no code edits.
> 2. **`feature_settings` Flag Label Resolution:** `FeatureFlagLabelResolver`, `feature_settings` EN/FR `.arb` files, and two `feature_settings` unit tests explicitly reference `module.movies`, `module.series`, `section.movies.filters`, and `section.series.filters`. All are included in this plan so **Settings → Modules & Feature Flags** displays only the unified **Library** and **Library Filters** toggles with zero orphaned legacy entries.
> 3. **Sub-Library Scope & `activeFilterCount`:** Because `libraryId` lives on `GetJellyfinMoviesRequest` / `GetJellyfinSeriesRequest` (not inside `JellyfinMovieFilterCriteria` / `JellyfinSeriesFilterCriteria`), `LibraryMoviesTabState` and `LibrarySeriesTabState` compute `effectiveActiveFilterCount = filters.activeFilterCount + (hasMultipleLibraries && selectedLibraryId != null ? 1 : 0)`. This preserves clean `openfin_core` service contracts while strictly satisfying the `+1` badge count requirement when `>= 2` libraries exist.

---

## 1. Architectural Impact & Dependencies

- **Packages Created:**
  - `packages/features/feature_library` (unified Jellyfin Library module with `Movies` and `Series` tabs)
- **Packages Removed (Retired):**
  - `packages/features/feature_movies`
  - `packages/features/feature_series`
- **Packages Modified:**
  - `packages/openfin_core` (constants, Jellyfin filter criteria, unit tests, `README.md`)
  - `packages/openfin_connector_jellyfin` (query parameter builders, unit tests, `README.md`)
  - `packages/openfin_design_system` (extracted `GlassBrowseTopControlBarWidget` & `GlassRangeInputRowWidget`, barrel exports, widget tests, `README.md`)
  - `packages/features/feature_catalogue` (refactored to consume `GlassBrowseTopControlBarWidget` and `GlassRangeInputRowWidget`, `README.md`)
  - `packages/features/feature_settings` (replace legacy Movies/Series flag l10n keys and resolver mappings with Library flag keys; update unit tests)
  - `apps/openfin_mobile` (`pubspec.yaml`, module catalog, dock icon resolver, bootstrap, router, app localizations delegates, EN/FR dock labels, tests, `README.md`)
  - Root `pubspec.yaml` (`workspace:` list)
  - Documentation & governance: `docs/adr/0008-unified-jellyfin-library-and-three-destination-dock.md`, `AGENTS.md`, `docs/VISION.md`, `docs/ROADMAP.md`, `.agents/rules/architecture.md`, `.agents/rules/plugins-and-feature-flags.md`, `.agents/rules/design-system-glass.md`
- **Dependency Graph Check:** Confirmed compliant with `.agents/rules/architecture.md`:
  - `openfin_core`: zero internal Openfin dependencies (pure Dart).
  - `openfin_design_system`: zero internal Openfin dependencies (Flutter + `material_ui` only).
  - `openfin_connector_jellyfin`: depends only on `openfin_core`.
  - `feature_library` (`pubspec.yaml`): depends only on `openfin_core`, `openfin_design_system`, `flutter`, `flutter_localizations`, `flutter_riverpod`, `intl`, `material_ui`, `meta` (zero horizontal imports to `feature_catalogue` or `feature_settings`, zero concrete connector imports).
  - `feature_catalogue`: unchanged dependencies (`openfin_core`, `openfin_design_system`); consumes extracted design-system widgets only.
  - `apps/openfin_mobile` (`pubspec.yaml`): removes `feature_movies` and `feature_series`, adds `feature_library: any`.
- **ADR Required:** **Yes** — `docs/adr/0008-unified-jellyfin-library-and-three-destination-dock.md` (records the 4 → 3 Floating Glass Dock consolidation, retirement of `feature_movies` / `feature_series`, extraction of the shared browse Top Control Bar into `openfin_design_system`, and single `UiSlotIds.libraryDetail` contract).

---

## 2. Core Contracts (Requests & Results)

Existing `openfin_core` Jellyfin service interfaces (`JellyfinMoviesService`, `JellyfinSeriesService`) and their `BaseRequest` / `PaginatedRequest` subclasses (`GetJellyfinMoviesRequest`, `GetJellyfinMovieLibrariesRequest`, `GetJellyfinMovieGenresRequest`, `GetJellyfinSeriesRequest`, `GetJellyfinSeriesLibrariesRequest`, `GetJellyfinSeriesGenresRequest`) are **preserved without breaking signatures**, returning `CollectionResult<T>` (`JellyfinMovieItem`, `JellyfinMovieLibrary`, `JellyfinMovieGenre`, `JellyfinSeriesItem`, `JellyfinSeriesLibrary`, `JellyfinSeriesGenre`).

Additive extensions to the immutable criteria value objects carried inside `GetJellyfinMoviesRequest.filters` and `GetJellyfinSeriesRequest.filters`:
- **`JellyfinMovieFilterCriteria`** (`packages/openfin_core/lib/src/domain/models/jellyfin/jellyfin_movie_filter_criteria.dart`):
  - Adds optional `int? releaseYearFrom`, `int? releaseYearTo`, and `double? minCommunityRating` (all default `null`).
  - Updates `activeFilterCount`: year range (`releaseYearFrom != null || releaseYearTo != null`) counts `+1`; `minCommunityRating != null` counts `+1`.
  - Updates `copyWith` (with `clearReleaseYearFrom`, `clearReleaseYearTo`, `clearMinCommunityRating`), `==`, `hashCode`, `toString`.
- **`JellyfinSeriesFilterCriteria`** (`packages/openfin_core/lib/src/domain/models/jellyfin/jellyfin_series_filter_criteria.dart`):
  - Adds optional `int? premiereYearFrom`, `int? premiereYearTo`, and `double? minCommunityRating` (all default `null`).
  - Updates `activeFilterCount`: year range (`premiereYearFrom != null || premiereYearTo != null`) counts `+1`; `minCommunityRating != null` counts `+1`.
  - Updates `copyWith` (with `clearPremiereYearFrom`, `clearPremiereYearTo`, `clearMinCommunityRating`), `==`, `hashCode`, `toString`.
- **Connector Wire Mapping (`openfin_connector_jellyfin`):**
  - `JellyfinMovieQueryParametersBuilder.buildMoviesQueryParameters` emits:
    - `MinPremiereDate: '${year.toString().padLeft(4, '0')}-01-01'` when `releaseYearFrom != null`
    - `MaxPremiereDate: '${year.toString().padLeft(4, '0')}-12-31'` when `releaseYearTo != null`
    - `MinCommunityRating: filters.minCommunityRating` when `minCommunityRating != null`
  - `JellyfinSeriesQueryParametersBuilder.buildSeriesQueryParameters` emits the exact same `MinPremiereDate`, `MaxPremiereDate`, and `MinCommunityRating` parameters from `premiereYearFrom`, `premiereYearTo`, and `minCommunityRating`.

---

## 3. Exact File & Class Inventory (1 Class Per File)

### 3.1 `packages/openfin_core`
| Action | Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `domain/constants` | `packages/openfin_core/lib/src/domain/constants/module_ids.dart` | `ModuleIds` | Add `library = 'library'`; remove `movies` & `series` |
| MODIFY | `domain/constants` | `packages/openfin_core/lib/src/domain/constants/openfin_route_paths.dart` | `OpenfinRoutePaths` | Add `library = '/library'`; remove `movies` & `series` |
| MODIFY | `domain/constants` | `packages/openfin_core/lib/src/domain/constants/feature_flag_ids.dart` | `FeatureFlagIds` | Add `moduleLibrary = 'module.library'` & `sectionLibraryFilters = 'section.library.filters'`; remove `moduleMovies`, `moduleSeries`, `sectionMoviesFilters`, `sectionSeriesFilters` |
| MODIFY | `domain/constants` | `packages/openfin_core/lib/src/domain/constants/ui_slot_ids.dart` | `UiSlotIds` | Add `libraryDetail = 'library.detail'`; remove `moviesDetail` & `seriesDetail` |
| MODIFY | `domain/models/jellyfin` | `packages/openfin_core/lib/src/domain/models/jellyfin/jellyfin_movie_filter_criteria.dart` | `JellyfinMovieFilterCriteria` | Add `releaseYearFrom`, `releaseYearTo`, `minCommunityRating` & update `activeFilterCount`/`copyWith`/equality |
| MODIFY | `domain/models/jellyfin` | `packages/openfin_core/lib/src/domain/models/jellyfin/jellyfin_series_filter_criteria.dart` | `JellyfinSeriesFilterCriteria` | Add `premiereYearFrom`, `premiereYearTo`, `minCommunityRating` & update `activeFilterCount`/`copyWith`/equality |
| MODIFY | `docs` | `packages/openfin_core/README.md` | — | Document unified `ModuleIds.library`, `FeatureFlagIds.moduleLibrary`/`sectionLibraryFilters`, `UiSlotIds.libraryDetail` |

### 3.2 `packages/openfin_connector_jellyfin`
| Action | Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `data/mappers` | `packages/openfin_connector_jellyfin/lib/src/data/mappers/jellyfin_movie_query_parameters_builder.dart` | `JellyfinMovieQueryParametersBuilder` | Emit `MinPremiereDate`, `MaxPremiereDate`, and `MinCommunityRating` |
| MODIFY | `data/mappers` | `packages/openfin_connector_jellyfin/lib/src/data/mappers/jellyfin_series_query_parameters_builder.dart` | `JellyfinSeriesQueryParametersBuilder` | Emit `MinPremiereDate`, `MaxPremiereDate`, and `MinCommunityRating` |
| MODIFY | `docs` | `packages/openfin_connector_jellyfin/README.md` | — | Document premiere-year range and minimum community rating query support |

### 3.3 `packages/openfin_design_system`
| Action | Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `components/controls` | `packages/openfin_design_system/lib/src/components/controls/glass_browse_top_control_bar_widget.dart` | `GlassBrowseTopControlBarWidget<T>` | Shared single-row browse Top Control Bar: pill `GlassSegmentedControlWidget<T>` (active-tab-only label), feature-flagged circular Filter `GlassIconBadgeButtonWidget`, circular Search toggle, and Reduced-Motion-aware expandable `GlassSearchFieldWidget` |
| CREATE | `components/controls` | `packages/openfin_design_system/lib/src/components/controls/glass_range_input_row_widget.dart` | `GlassRangeInputRowWidget` | Promoted domain-agnostic side-by-side min/max numeric input row with localized inline validation error text |
| MODIFY | `components/controls` | `packages/openfin_design_system/lib/src/components/controls/glass_filter_chip_selector_widget.dart` | `GlassFilterChipSelectorWidget<T>` | Update Dartdoc reference from `feature_movies`/`feature_series` to `feature_library` & `feature_catalogue` |
| MODIFY | `barrel` | `packages/openfin_design_system/lib/openfin_design_system.dart` | — | Export `GlassBrowseTopControlBarWidget` and `GlassRangeInputRowWidget` |
| MODIFY | `docs` | `packages/openfin_design_system/README.md` | — | Document `GlassBrowseTopControlBarWidget` and `GlassRangeInputRowWidget` |

### 3.4 `packages/features/feature_catalogue` (Refactoring to Shared Design-System Primitives)
| Action | Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `presentation/widgets/controls` | `packages/features/feature_catalogue/lib/src/presentation/widgets/controls/catalogue_top_control_bar_widget.dart` | `CatalogueTopControlBarWidget` | Thin l10n adapter delegating layout, pill switcher, search expand/collapse, and focus management to `GlassBrowseTopControlBarWidget<CatalogueTab>` |
| MODIFY | `presentation/widgets/filters` | `packages/features/feature_catalogue/lib/src/presentation/widgets/filters/catalogue_filter_dialog_widget.dart` | `CatalogueFilterDialogWidget` | Replace `CatalogueRangeInputRowWidget` references with `GlassRangeInputRowWidget` |
| DELETE | `presentation/widgets/filters` | `packages/features/feature_catalogue/lib/src/presentation/widgets/filters/catalogue_range_input_row_widget.dart` | `CatalogueRangeInputRowWidget` | Promoted to `openfin_design_system` as `GlassRangeInputRowWidget` |

### 3.5 `packages/features/feature_library` (New Package — Complete 1-Class-Per-File Inventory)
| Action | Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `root` | `packages/features/feature_library/pubspec.yaml` | — | Package manifest (`openfin_core`, `openfin_design_system`, `flutter_riverpod`, `material_ui`, `intl`, `meta`) |
| CREATE | `root` | `packages/features/feature_library/analysis_options.yaml` | — | Includes workspace `analysis_options.yaml` |
| CREATE | `root` | `packages/features/feature_library/l10n.yaml` | — | Flutter gen-l10n config (`FeatureLibraryLocalizations`) |
| CREATE | `root` | `packages/features/feature_library/README.md` | — | Package overview, public API, feature flags, UI slot, invariants |
| CREATE | `barrel` | `packages/features/feature_library/lib/feature_library.dart` | — | Public barrel exporting manifest, page, providers, l10n delegate, and detail slot contract |
| CREATE | `domain` | `packages/features/feature_library/lib/src/domain/library_tab.dart` | `LibraryTab` | Enum (`movies`, `series`) representing active Library browse tab |
| CREATE | `domain` | `packages/features/feature_library/lib/src/domain/library_selected_item.dart` | `LibrarySelectedItem` | Concise sealed union (`LibrarySelectedMovie`, `LibrarySelectedSeries`) providing a single typed selection contract for `UiSlotIds.libraryDetail` |
| CREATE | `domain` | `packages/features/feature_library/lib/src/domain/library_filter_validation_result.dart` | `LibraryFilterValidationResult` | Immutable result of validating year range & min community rating inputs (parsed values + typed error keys) |
| CREATE | `domain` | `packages/features/feature_library/lib/src/domain/library_filter_validator.dart` | `LibraryFilterValidator` | Pure Dart validator for year bounds (`1888 .. currentYear + 5`), `from <= to`, and min rating (`0.0 .. 10.0`) |
| CREATE | `domain` | `packages/features/feature_library/lib/src/domain/library_filter_dialog_result.dart` | `LibraryFilterDialogResult<T>` | Immutable return payload from `LibraryFilterDialogWidget` carrying updated `selectedLibraryId` and typed criteria (`T`) |
| CREATE | `l10n` | `packages/features/feature_library/lib/src/l10n/app_en.arb` | — | English template strings for all Library UI, filters, validation, states, and detail sections |
| CREATE | `l10n` | `packages/features/feature_library/lib/src/l10n/app_fr.arb` | — | Complete French translations matching `app_en.arb` |
| CREATE | `l10n/generated` | `packages/features/feature_library/lib/src/l10n/generated/feature_library_localizations*.dart` | `FeatureLibraryLocalizations` (+ `En`/`Fr`) | Generated by `flutter gen-l10n` |
| CREATE | `l10n` | `packages/features/feature_library/lib/src/l10n/library_error_message_resolver.dart` | `LibraryErrorMessageResolver` | Maps `OpenfinError` codes/localization keys to localized Library messages |
| CREATE | `l10n` | `packages/features/feature_library/lib/src/l10n/library_movie_runtime_formatter.dart` | `LibraryMovieRuntimeFormatter` | Formats movie runtime ticks/minutes into localized compact strings (e.g., `2h 14m`) |
| CREATE | `l10n` | `packages/features/feature_library/lib/src/l10n/library_series_year_range_formatter.dart` | `LibrarySeriesYearRangeFormatter` | Formats series premiere/end years & continuing status (e.g., `2019–Present` / `2019–En cours`) |
| CREATE | `module` | `packages/features/feature_library/lib/src/module/library_module_manifest.dart` | `LibraryModuleManifest` | Builds `OpenfinModuleDescriptor` for `ModuleIds.library` (Dock #2, order `20`, `/library`, `IntegrationType.jellyfin`, flags `module.library` & `section.library.filters`) |
| CREATE | `presentation/providers` | `packages/features/feature_library/lib/src/presentation/providers/jellyfin_library_movies_service_provider.dart` | `jellyfinLibraryMoviesServiceProvider` | Riverpod provider overridden in app composition root with `JellyfinMoviesService` |
| CREATE | `presentation/providers` | `packages/features/feature_library/lib/src/presentation/providers/jellyfin_library_series_service_provider.dart` | `jellyfinLibrarySeriesServiceProvider` | Riverpod provider overridden in app composition root with `JellyfinSeriesService` |
| CREATE | `presentation/providers` | `packages/features/feature_library/lib/src/presentation/providers/library_feature_flags_provider.dart` | `libraryFeatureFlagsProvider` | Exposes reactive `({bool isModuleEnabled, bool isFiltersEnabled})` overridden by app shell |
| CREATE | `presentation/providers` | `packages/features/feature_library/lib/src/presentation/providers/library_jellyfin_session_state.dart` | `LibraryJellyfinSessionState` | Immutable Jellyfin connection/session snapshot consumed by `LibraryModulePage` & `LibraryNotifier` |
| CREATE | `presentation/providers` | `packages/features/feature_library/lib/src/presentation/providers/library_jellyfin_session_provider.dart` | `libraryJellyfinSessionProvider` | Reactive Riverpod provider for active Jellyfin session credentials |
| CREATE | `presentation/providers` | `packages/features/feature_library/lib/src/presentation/providers/library_slot_entries_provider.dart` | `librarySlotEntriesProvider` | Family provider resolving externally injected `GlassSlotEntry` widgets for `UiSlotIds.libraryDetail` |
| CREATE | `presentation/providers` | `packages/features/feature_library/lib/src/presentation/providers/library_feed_view_state.dart` | `LibraryFeedViewState<T>` | Generic immutable paginated feed state (`items`, `currentPage`, `hasMore`, `isLoadingInitial`, `isLoadingMore`, `hasLoadedOnce`, `initialError`, `paginationError`, `isAuthExpiredError`, `loadedSearchQuery`) |
| CREATE | `presentation/providers` | `packages/features/feature_library/lib/src/presentation/providers/library_movies_tab_state.dart` | `LibraryMoviesTabState` | Independent preserved state for the Movies tab (libraries, `selectedLibraryId`, `JellyfinMovieFilterCriteria`, genres, `LibraryFeedViewState<JellyfinMovieItem>`, `selectedMovie`, `effectiveActiveFilterCount`) |
| CREATE | `presentation/providers` | `packages/features/feature_library/lib/src/presentation/providers/library_series_tab_state.dart` | `LibrarySeriesTabState` | Independent preserved state for the Series tab (libraries, `selectedLibraryId`, `JellyfinSeriesFilterCriteria`, genres, `LibraryFeedViewState<JellyfinSeriesItem>`, `selectedSeries`, `effectiveActiveFilterCount`) |
| CREATE | `presentation/providers` | `packages/features/feature_library/lib/src/presentation/providers/library_view_state.dart` | `LibraryViewState` | Root immutable state holding `activeTab`, shared `searchQuery`, `moviesTab`, `seriesTab`, and convenience getters |
| CREATE | `presentation/providers` | `packages/features/feature_library/lib/src/presentation/providers/library_notifier.dart` | `LibraryNotifier` & `libraryProvider` | Orchestrates per-tab preservation, shared debounced search with auto-refresh on tab switch, per-tab generation-guarded async calls, dynamic sub-library genre reloading, pagination deduplication, and live flag reactions |
| CREATE | `presentation/pages` | `packages/features/feature_library/lib/src/presentation/pages/library_module_page.dart` | `LibraryModulePage` | Root Adaptive page wiring `GlassSinglePaneScaffold` (unconfigured recovery) and `AdaptiveExpandableDetailScaffold`, per-tab `ScrollController`s + `PageStorageKey`s, live `section.library.filters` listener, Top Control Bar, active tab grid, and `LibraryDetailSlotContainerWidget` |
| CREATE | `presentation/widgets/controls` | `packages/features/feature_library/lib/src/presentation/widgets/controls/library_top_control_bar_widget.dart` | `LibraryTopControlBarWidget` | Thin l10n adapter configuring `GlassBrowseTopControlBarWidget<LibraryTab>` with Movies/Series icons & labels and always-enabled Filter button when `section.library.filters` is ON |
| CREATE | `presentation/widgets/filters` | `packages/features/feature_library/lib/src/presentation/widgets/filters/library_filter_dialog_widget.dart` | `LibraryFilterDialogWidget` | Unified elevated Glass Filter Popup for active tab: dynamic Library Scope (`>= 2` libraries only), Sort By (8 options), library-scoped Genre with non-blocking load + Retry, `GlassRangeInputRowWidget` Year Range, Min Community Rating (`GlassTextFieldWidget`), Watch Status, Favorites Only, Reset & Apply |
| CREATE | `presentation/widgets/grid` | `packages/features/feature_library/lib/src/presentation/widgets/grid/library_movies_poster_grid_widget.dart` | `LibraryMoviesPosterGridWidget` | Infinite-scroll `2:3` poster grid for `JellyfinMovieItem` using `FullBleedMediaPosterCardWidget`, pull-to-refresh, selection highlight, dock bottom inset, and `GlassPaginationFooterWidget` |
| CREATE | `presentation/widgets/grid` | `packages/features/feature_library/lib/src/presentation/widgets/grid/library_series_poster_grid_widget.dart` | `LibrarySeriesPosterGridWidget` | Infinite-scroll `2:3` poster grid for `JellyfinSeriesItem` using `FullBleedMediaPosterCardWidget`, pull-to-refresh, selection highlight, dock bottom inset, and `GlassPaginationFooterWidget` |
| CREATE | `presentation/widgets/detail` | `packages/features/feature_library/lib/src/presentation/widgets/detail/library_detail_slot_container_widget.dart` | `LibraryDetailSlotContainerWidget` | Official injectable host for `UiSlotIds.libraryDetail` (`GlassSlotHostWidget` when externally injected; `ModuleErrorBoundaryWidget` + `LibraryDetailScaffoldWidget` default fallback) |
| CREATE | `presentation/widgets/detail` | `packages/features/feature_library/lib/src/presentation/widgets/detail/library_detail_scaffold_widget.dart` | `LibraryDetailScaffoldWidget` | Shared base Glass detail scaffold (poster thumbnail, title, header badges, genre chips, overview, dock bottom inset, and `typeSpecificSection` slot) |
| CREATE | `presentation/widgets/detail` | `packages/features/feature_library/lib/src/presentation/widgets/detail/library_movie_detail_section_widget.dart` | `LibraryMovieDetailSectionWidget` | Movie-specific detail content section (runtime badge, resume `GlassProgressBarWidget`, watched/in-progress status, temporary preview notice) |
| CREATE | `presentation/widgets/detail` | `packages/features/feature_library/lib/src/presentation/widgets/detail/library_series_detail_section_widget.dart` | `LibrarySeriesDetailSectionWidget` | Series-specific detail content section (year range, Continuing/Ended badge, unwatched episodes/watched badge, temporary preview notice) |
| CREATE | `presentation/widgets/recovery` | `packages/features/feature_library/lib/src/presentation/widgets/recovery/library_connection_recovery_widget.dart` | `LibraryConnectionRecoveryWidget` | Centered full-bleed `GlassSinglePaneScaffold` recovery state when Jellyfin is unconfigured (CTA to `/settings/integrations`) |
| CREATE | `presentation/widgets/recovery` | `packages/features/feature_library/lib/src/presentation/widgets/recovery/library_feed_state_panel_widget.dart` | `LibraryFeedStatePanelWidget` | Handles initial offline/timeout error + Retry, `401`/`403` auth expired + Go to Settings/Retry, 0-libraries empty state, empty library state, and empty search/filter results with Clear Search / Reset Filters CTAs |

### 3.6 `packages/features/feature_settings` (Settings Flag Labels & Tests)
| Action | Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `l10n` | `packages/features/feature_settings/lib/src/l10n/app_en.arb` | — | Replace `flagModuleMovies*`, `flagModuleSeries*`, `flagSectionMoviesFilters*`, `flagSectionSeriesFilters*` with `flagModuleLibraryTitle`, `flagModuleLibraryDescription`, `flagSectionLibraryFiltersTitle`, `flagSectionLibraryFiltersDescription` |
| MODIFY | `l10n` | `packages/features/feature_settings/lib/src/l10n/app_fr.arb` | — | Matching French translations (`Bibliothèque`, `Filtres de la bibliothèque`, etc.) |
| MODIFY | `l10n/generated` | `packages/features/feature_settings/lib/src/l10n/generated/feature_settings_localizations*.dart` | `FeatureSettingsLocalizations` | Regenerate via `flutter gen-l10n` |
| MODIFY | `l10n` | `packages/features/feature_settings/lib/src/l10n/feature_flag_label_resolver.dart` | `FeatureFlagLabelResolver` | Replace legacy Movies/Series switch cases with `flagModuleLibrary*` & `flagSectionLibraryFilters*` |

### 3.7 Retiring `feature_movies` & `feature_series` + `apps/openfin_mobile` & Workspace Wiring
| Action | Scope | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| DELETE | `packages/features` | `packages/features/feature_movies/**` (entire directory) | — | Retire legacy Movies package |
| DELETE | `packages/features` | `packages/features/feature_series/**` (entire directory) | — | Retire legacy Series package |
| MODIFY | `workspace` | `pubspec.yaml` | — | Replace `feature_movies` & `feature_series` with `packages/features/feature_library` |
| MODIFY | `apps/openfin_mobile` | `apps/openfin_mobile/pubspec.yaml` | — | Replace `feature_movies` & `feature_series` deps with `feature_library: any` |
| MODIFY | `apps/openfin_mobile` | `apps/openfin_mobile/lib/src/module/mobile_module_catalog.dart` | `MobileModuleCatalog` | Register 3 modules: `Catalogue`, `Library`, `Settings` |
| MODIFY | `apps/openfin_mobile` | `apps/openfin_mobile/lib/src/module/mobile_dock_icon_resolver.dart` | `MobileDockIconResolver` | Map `ModuleIds.library` / `'dockDestinationLibrary'` → `Icons.video_library_outlined` / `Icons.video_library_rounded` and localized `Library` / `Bibliothèque`; remove `movies`/`series` |
| MODIFY | `apps/openfin_mobile` | `apps/openfin_mobile/lib/src/app/openfin_mobile_bootstrap.dart` | `OpenfinMobileBootstrap` | Override `jellyfinLibraryMoviesServiceProvider`, `jellyfinLibrarySeriesServiceProvider`, `libraryJellyfinSessionProvider`, and `libraryFeatureFlagsProvider` (reading `moduleLibrary` & `sectionLibraryFilters`) |
| MODIFY | `apps/openfin_mobile` | `apps/openfin_mobile/lib/src/app/openfin_mobile_app.dart` | `OpenfinMobileApp` | Replace `FeatureMoviesLocalizations.delegate` & `FeatureSeriesLocalizations.delegate` with `FeatureLibraryLocalizations.delegate` |
| MODIFY | `apps/openfin_mobile` | `apps/openfin_mobile/lib/src/navigation/openfin_mobile_router_provider.dart` | `openfinMobileRouterProvider` | Replace `/movies` & `/series` `GoRoute`s with `/library` mounting `LibraryModulePage` inside `ModuleErrorBoundaryWidget` |
| MODIFY | `apps/openfin_mobile` | `apps/openfin_mobile/lib/src/l10n/app_en.arb`, `app_fr.arb`, `generated/*` | `OpenfinMobileLocalizations` | Replace `dockDestinationMovies` & `dockDestinationSeries` with `dockDestinationLibrary` (`Library` / `Bibliothèque`) |
| MODIFY | `apps/openfin_mobile` | `apps/openfin_mobile/README.md` | — | Update composition-root doc to 3 destinations (`Catalogue`, `Library`, `Settings`) |

### 3.8 Documentation & Governance Updates
| Action | Scope | File Path | Responsibility |
| :--- | :--- | :--- | :--- |
| CREATE | `docs/adr` | `docs/adr/0008-unified-jellyfin-library-and-three-destination-dock.md` | Record ADR for 3-destination dock, unified `feature_library`, shared Top Control Bar extraction, and single `UiSlotIds.libraryDetail` |
| MODIFY | `root` | `AGENTS.md` | Update Floating Glass Dock destinations to `Catalogue`, `Library`, `Settings` |
| MODIFY | `docs` | `docs/VISION.md` | Update "Four Primary Destinations" → "Three Primary Destinations" (`Catalogue`, `Library`, `Settings`) |
| MODIFY | `docs` | `docs/ROADMAP.md` | Update Phase 3 package list (`feature_library` replacing `feature_movies` & `feature_series`) |
| MODIFY | `rules` | `.agents/rules/architecture.md`, `.agents/rules/plugins-and-feature-flags.md`, `.agents/rules/design-system-glass.md` | Update monorepo tree, module list, dock destinations, and example references from `feature_movies`/`feature_series` to `feature_library` |

---

## 4. Plugins, Feature Flags & UI Slots

- **Registered Module & Flags (`LibraryModuleManifest`):**
  - `ModuleIds.library` (`/library`, Dock #2, `displayOrder: 20`, `requiredIntegrations: {IntegrationType.jellyfin}`, `isCoreRequired: false`).
  - `FeatureFlagIds.moduleLibrary` (`module.library`, scope: `module`, lifecycle: `permanent`, `defaultEnabled: true`).
  - `FeatureFlagIds.sectionLibraryFilters` (`section.library.filters`, scope: `section`, lifecycle: `permanent`, `defaultEnabled: true`, `dependsOnFlags: [FeatureFlagIds.moduleLibrary]`).
- **Live Toggle Wiring:**
  - `openfin_mobile_bootstrap.dart` derives `libraryFeatureFlagsProvider` reactively from `featureFlagsProvider` (`isModuleEnabled` + `isFiltersEnabled = isModuleEnabled && effectiveFlags[sectionLibraryFilters]`).
  - When `module.library` toggles OFF: `FloatingGlassDockWidget` drops `Library` immediately, `GoRouter` redirects away from `/library` to the first enabled destination or `/settings`, and `LibraryNotifier.build()` cancels debounce timers, bumps all request generation counters, and fires zero Jellyfin calls.
  - When `section.library.filters` toggles OFF: `LibraryModulePage`'s `ref.listen` dismisses any open `LibraryFilterDialogWidget`, `LibraryTopControlBarWidget` hides the Filter button immediately, and `LibraryNotifier.build()` bypasses active filter criteria (running unfiltered queries while keeping search active).
- **UI Slots Used / Exposed:**
  - `UiSlotIds.libraryDetail` (`library.detail`) hosted by `LibraryDetailSlotContainerWidget` via `GlassSlotHostWidget` (when external entries are registered for #13) or default `LibraryDetailScaffoldWidget` + type-specific section (`LibraryMovieDetailSectionWidget` / `LibrarySeriesDetailSectionWidget`).
- **Error Boundary & Offline Handling:**
  - Route root wrapped in `ModuleErrorBoundaryWidget` in `openfin_mobile_router_provider.dart`.
  - Detail slot wrapped in `ModuleErrorBoundaryWidget` (or `GlassSlotHostWidget`'s per-entry boundary).
  - Unconfigured Jellyfin renders `LibraryConnectionRecoveryWidget` (`GlassSinglePaneScaffold(centerContent: true)`) with zero network calls and direct CTA to `/settings/integrations`.
  - Offline/timeout initial load, pagination error (non-blocking footer retry), and `401`/`403` auth expired recovery (CTA to Settings + Retry, stops auto-pagination) are handled per tab without affecting `Catalogue`.

---

## 5. Glass Design System, Reusable Components & Localization (EN + FR)

- **Design System Primitives Reused:**
  - `AdaptiveExpandableDetailScaffold`, `GlassSinglePaneScaffold`, `GlassDockInsetScope` (`context.openfinDockBottomInset`), `GlassSegmentedControlWidget`, `GlassSegmentedOption`, `GlassIconBadgeButtonWidget`, `GlassSearchFieldWidget`, `GlassModalDialogWidget`, `GlassFilterChipSelectorWidget`, `GlassTextFieldWidget`, `GlassSwitchTileWidget`, `GlassActionButtonWidget`, `GlassStatusBadgeWidget`, `GlassProgressBarWidget`, `GlassNoticeBannerWidget`, `GlassPaginationFooterWidget`, `FullBleedMediaPosterCardWidget`, `FullBleedMediaPosterSkeletonGridWidget`, `MediaArtworkSurfaceWidget`, `GlassIntegrationStatusPanelWidget`, `ModuleErrorBoundaryWidget`, `GlassSlotHostWidget`, `OpenfinSpacing`, `OpenfinRadius`, `OpenfinMotion`, `OpenfinBreakpoint`.
- **New Reusable Widgets Extracted (`>= 3` or Non-Unique Vocation):**
  - **Promoted to `packages/openfin_design_system` (cross-feature, domain-agnostic):**
    - `GlassBrowseTopControlBarWidget<T>` (shared by `feature_catalogue` and `feature_library`)
    - `GlassRangeInputRowWidget` (promoted from `feature_catalogue`, shared by `feature_catalogue` and `feature_library`)
  - **Domain-specific widgets in `packages/features/feature_library/lib/src/presentation/widgets/`:**
    - `LibraryTopControlBarWidget`, `LibraryFilterDialogWidget`, `LibraryMoviesPosterGridWidget`, `LibrarySeriesPosterGridWidget`, `LibraryDetailSlotContainerWidget`, `LibraryDetailScaffoldWidget`, `LibraryMovieDetailSectionWidget`, `LibrarySeriesDetailSectionWidget`, `LibraryConnectionRecoveryWidget`, `LibraryFeedStatePanelWidget`.
  - Zero `Widget _build...()` helper methods anywhere; all widgets are standalone classes in dedicated `snake_case.dart` files.
- **Blur Budget & Accessibility Check:**
  - Max 2 stacked `BackdropFilter` layers (Layer 1: outer full-bleed `AdaptiveExpandableDetailScaffold` / `GlassSinglePaneScaffold` pane extending behind the dock; Layer 2: `FloatingGlassDockWidget` or elevated `GlassModalDialogWidget`).
  - Zero `BackdropFilter` inside scrolling poster cards (`FullBleedMediaPosterCardWidget`) or Top Control Bar (`enableBlur: false`).
  - Reduced Transparency respected automatically via `GlassSurfaceWidget`; Reduced Motion respected via `context.isReducedMotionActive` → `OpenfinMotion.instant` in `GlassBrowseTopControlBarWidget` and `GlassSegmentedControlWidget`.
- **New l10n Keys (EN + FR):**
  - `openfin_mobile`: `dockDestinationLibrary` (`Library` / `Bibliothèque`).
  - `feature_settings`: `flagModuleLibraryTitle` (`Library` / `Bibliothèque`), `flagModuleLibraryDescription`, `flagSectionLibraryFiltersTitle` (`Library Sort & Filters` / `Tri et filtres de la bibliothèque`), `flagSectionLibraryFiltersDescription`.
  - `feature_library` (`app_en.arb` + `app_fr.arb`): full EN + FR translations for tabs, Top Control Bar & Search, Unified Filter Popup (scope, 8 sort options, genre states, year/rating inputs & validation errors, watch status, favorites, Reset/Apply), recovery/empty states, detail scaffold + Movie/Series sections, and error fallback copy.

---

## 6. Documentation Plan

- **Package `README.md`s:**
  - CREATE: `packages/features/feature_library/README.md`
  - UPDATE: `packages/openfin_core/README.md`, `packages/openfin_connector_jellyfin/README.md`, `packages/openfin_design_system/README.md`, `apps/openfin_mobile/README.md`
- **ADR & Governance Docs:**
  - CREATE: `docs/adr/0008-unified-jellyfin-library-and-three-destination-dock.md`
  - UPDATE: `AGENTS.md`, `docs/VISION.md`, `docs/ROADMAP.md`, `.agents/rules/architecture.md`, `.agents/rules/plugins-and-feature-flags.md`, `.agents/rules/design-system-glass.md`
- **Complex Logic Requiring Detailed Inline Comments (`WHY` + flow + edge cases):**
  - `LibraryNotifier`: shared search query + `loadedSearchQuery` staleness check on tab switch, per-tab request generation guards (preventing cross-tab / out-of-order overwrites), and live `section.library.filters` bypass without losing search state.
  - `LibraryFilterDialogWidget`: dynamic sub-library scope change → non-blocking genre reload → automatic clearing of incompatible selected genre.
  - `JellyfinMovieQueryParametersBuilder` & `JellyfinSeriesQueryParametersBuilder`: year-to-ISO-date boundary conversion (`YYYY-01-01` / `YYYY-12-31`) for Jellyfin's `MinPremiereDate` / `MaxPremiereDate`.

---

## 7. Targeted Test Plan

All test files mirror `lib/src/` paths, use `<TestedClassName>Test` root groups, `<method>_[<case>_]<expectedResult>` test names, and explicit `// Context:` & `// Expected result:` comments.

### Unit Tests
1. **`packages/openfin_core/test/`:**
   - CREATE `domain/models/jellyfin/jellyfin_movie_filter_criteria_test.dart`
   - CREATE `domain/models/jellyfin/jellyfin_series_filter_criteria_test.dart`
   - UPDATE `data/services/bootstrap/local_startup_preferences_hydration_service_test.dart`, `data/services/feature_flags/persistent_feature_flag_service_test.dart`, `domain/registry/module_registry_test.dart`
2. **`packages/openfin_connector_jellyfin/test/`:**
   - UPDATE `data/services/dio_jellyfin_movies_service_test.dart` (`MinPremiereDate`, `MaxPremiereDate`, `MinCommunityRating`)
   - UPDATE `data/services/dio_jellyfin_series_service_test.dart` (`MinPremiereDate`, `MaxPremiereDate`, `MinCommunityRating`)
3. **`packages/features/feature_library/test/`:**
   - CREATE `domain/library_filter_validator_test.dart`
   - CREATE `l10n/library_series_year_range_formatter_test.dart` & `l10n/library_movie_runtime_formatter_test.dart`
   - CREATE `presentation/providers/library_notifier_test.dart` (+ `test/support/stub_jellyfin_library_movies_service.dart`, `stub_jellyfin_library_series_service.dart`) covering initial load, instant tab switch, shared search auto-refresh, collapse/clear staleness, simultaneous search + filters, stale-response generation guard, sub-library genre reload, live flag toggles, pagination error retention, and `401`/`403` auth expired handling.
4. **`packages/features/feature_settings/test/`:**
   - UPDATE `presentation/providers/feature_flags/feature_flags_notifier_test.dart` & `presentation/providers/storage/server_credentials_vault_service_provider_test.dart`

### Widget Tests
1. **`packages/openfin_design_system/test/`:**
   - CREATE `components/controls/glass_browse_top_control_bar_widget_test.dart`
   - CREATE `components/controls/glass_range_input_row_widget_test.dart`
2. **`packages/features/feature_catalogue/test/`:**
   - VERIFY `presentation/pages/catalogue_module_page_test.dart` passes unchanged after refactoring.
3. **`packages/features/feature_library/test/`:**
   - CREATE `presentation/pages/library_module_page_test.dart` covering Top Control Bar, per-tab state preservation, shared search auto-refresh, Filter Popup (0/1/2+ libraries, validation, genre retry), `UiSlotIds.libraryDetail` shared base + Movie/Series sections in landscape & compact layouts, live flag toggles, recovery/error states, Reduced Transparency, Reduced Motion, and French (`fr`) locale.
4. **`apps/openfin_mobile/test/`:**
   - UPDATE `app/openfin_mobile_app_test.dart` & `app/openfin_mobile_bootstrap_test.dart` for 3 destinations (`Catalogue`, `Library`, `Settings`), live `module.library` toggle, and EN/FR dock labels.

---

## 8. Execution Order & Verification Commands

1. `openfin_core` constants & Jellyfin filter criteria extensions + tests
2. `openfin_connector_jellyfin` query parameter builders + tests
3. `openfin_design_system` (`GlassBrowseTopControlBarWidget`, `GlassRangeInputRowWidget`) + `feature_catalogue` refactor + tests
4. `packages/features/feature_library` full implementation + `flutter gen-l10n` + unit & widget tests
5. `feature_settings` flag labels/tests + deletion of `feature_movies` & `feature_series` + root `pubspec.yaml` + `apps/openfin_mobile` wiring & tests
6. ADR `0008` + governance & docs updates
7. Full workspace verification: `melos bootstrap`, `melos run format:check`, `melos run analyze`, `melos run verify:boundaries`, `melos run test`

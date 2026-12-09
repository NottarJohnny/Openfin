# Implementation Plan — Jellyfin Series Library Grid Page (#12)

- **GitHub Issue:** [#12 — feat(series): add Jellyfin series library grid page with infinite scroll and filters](https://github.com/NottarJohnny/Openfin/issues/12)
- **Draft Pull Request:** [#26 — feat(series): add Jellyfin series library grid page with infinite scroll and filters](https://github.com/NottarJohnny/Openfin/pull/26)
- **Feature Branch / Worktree:** `feat/12-jellyfin-series-grid` (`../openfin-worktrees/feat-12-jellyfin-series-grid`)

---

## 1. Architectural Impact & Dependencies
- **Packages Created / Modified:**
  - **MODIFY** `pubspec.yaml` (workspace root) — register `packages/features/feature_series` in the Dart/Melos workspace.
  - **MODIFY** `packages/openfin_core` — add `FeatureFlagIds.sectionSeriesFilters`, `UiSlotIds.seriesDetail`, Jellyfin series domain models (`JellyfinSeriesLibrary`, `JellyfinSeriesGenre`, `JellyfinSeriesSortField`, `JellyfinSeriesStatus`, `JellyfinSeriesFilterCriteria`, `JellyfinSeriesItem`), `BaseRequest`/`PaginatedRequest` subclasses, `JellyfinSeriesService` interface, and `UnconfiguredJellyfinSeriesService` fallback. Directly reuses `JellyfinWatchedFilter` and `SortOrder` with zero breaking changes to `feature_movies`.
  - **MODIFY** `packages/openfin_design_system` — extend `FullBleedMediaPosterCardWidget` with a backward-compatible optional `statusBadgeSemanticsLabel` (`String?`) parameter so compact numeric top-right badges (such as unplayed episode counts `"12"`) expose localized ICU-pluralized screen-reader semantics while preserving existing callers unchanged. Directly reuses `GlassFilterChipSelectorWidget<T>`, `GlassPaginationFooterWidget`, `FullBleedMediaPosterSkeletonGridWidget`, `AdaptiveExpandableDetailScaffold`, and `GlassSinglePaneScaffold`.
  - **MODIFY** `packages/openfin_connector_jellyfin` — implement `DioJellyfinSeriesService`, Series-specific DTOs (`JellyfinSeriesUserDataDto`, `JellyfinSeriesItemDto`), and Series mappers (`JellyfinSeriesQueryParametersBuilder`, `JellyfinSeriesLibraryMapper`, `JellyfinSeriesGenreMapper`, `JellyfinSeriesItemMapper`), while directly reusing `JellyfinApiPaths`, `JellyfinItemsEnvelopeDto`, `JellyfinLibraryViewDto`, `JellyfinGenreDto`, `JellyfinImageUrlBuilder`, `JellyfinDioClientFactory`, `JellyfinAuthorizationHeaderBuilder`, and `JellyfinDioErrorMapper` with zero breaking changes to `DioJellyfinMoviesService`.
  - **CREATE** `packages/features/feature_series` — new feature module package implementing the Series destination (Dock #3, `/series`), Top Control Bar (TV library pill selector / single-library header, feature-flagged Filter button + Glass Filter Popup, debounced Search), infinite-scroll `2:3` poster grid (rating pill, `Watched` or compact unplayed episode count badge, zero resume progress bar), Adaptive Expandable Detail container (`UiSlotIds.seriesDetail`) with temporary Series preview, recovery/empty states, and complete EN + FR localization (including ICU plurals).
  - **MODIFY** `packages/features/feature_settings` — add EN + FR l10n entries and `FeatureFlagLabelResolver` mappings for `FeatureFlagIds.sectionSeriesFilters`.
  - **MODIFY** `apps/openfin_mobile` — wire `feature_series` into `pubspec.yaml`, `MobileModuleCatalog`, `OpenfinMobileBootstrap`, `OpenfinMobileApp` (`FeatureSeriesLocalizations.delegate`), and `openfinMobileRouterProvider` (`/series` → `SeriesModulePage`), and cleanly delete the unused temporary `JellyfinStatusModulePage` placeholder, its widget test, and its strictly unused `jellyfin*` status l10n keys (confirmed zero remaining consumers outside `/series`).
- **Dependency Graph Check (`tool/verify_dependency_boundaries.dart`):** Confirmed compliant:
  - `openfin_core`: zero internal Openfin dependencies and zero Flutter / `dart:ui` coupling.
  - `openfin_design_system`: zero internal Openfin dependencies (Flutter + UI tokens only).
  - `openfin_connector_jellyfin`: depends only on `openfin_core` (+ `dio`, `meta`).
  - `feature_series`: depends only on `openfin_core` and `openfin_design_system` (+ `flutter`, `flutter_localizations`, `flutter_riverpod`, `intl`, `material_ui`, `meta`). Zero horizontal imports to `feature_movies`, `feature_catalogue`, `feature_settings`, or `openfin_connector_jellyfin`.
  - `apps/openfin_mobile`: composition root only — adds `feature_series: any` in `apps/openfin_mobile/pubspec.yaml`.
  - All cross-package imports remain strictly barrel-only (`package:<pkg>/<pkg>.dart`).
- **ADR Required:** No (strictly follows `ADR-0001` through `ADR-0006` and the established `feature_movies` / `feature_catalogue` modular pattern).

---

## 2. Core Contracts (Requests & Results)

### Requests (`BaseRequest` / `PaginatedRequest` subclasses in `openfin_core`)
All authenticated requests carry `serverUrl`, `userId`, `deviceId`, and `accessToken`, and **redact `accessToken`** in `toString()` via `JellyfinSessionCredentials.redactedSecretPlaceholder` (`<redacted>`).

1. **`GetJellyfinSeriesLibrariesRequest`** (`packages/openfin_core/lib/src/domain/requests/jellyfin/get_jellyfin_series_libraries_request.dart`, extends `BaseRequest`, `actionType = ResultActionType.fetch`):
   - Fields: `serverUrl` (`String`), `userId` (`String`), `deviceId` (`String`), `accessToken` (`String`), plus inherited `correlationId` / `serverId`.
   - Validation in connector: canonical HTTPS `serverUrl` via `OpenfinServerUrlValidator.tryNormalizeBaseUrl` (rejecting cleartext `http://`), non-empty `userId`, `deviceId`, `accessToken`.
2. **`GetJellyfinSeriesGenresRequest`** (`packages/openfin_core/lib/src/domain/requests/jellyfin/get_jellyfin_series_genres_request.dart`, extends `BaseRequest`, `actionType = ResultActionType.fetch`):
   - Fields: `serverUrl` (`String`), `userId` (`String`), `deviceId` (`String`), `accessToken` (`String`), `libraryId` (`String?` — `null` scopes genres across all TV series libraries).
   - Validation in connector: canonical HTTPS `serverUrl`, non-empty `userId`, `deviceId`, `accessToken`.
3. **`GetJellyfinSeriesRequest`** (`packages/openfin_core/lib/src/domain/requests/jellyfin/get_jellyfin_series_request.dart`, extends `PaginatedRequest`, `actionType = ResultActionType.fetch`, default `page = 1`, `pageSize = 30`):
   - Fields: `serverUrl` (`String`), `userId` (`String`), `deviceId` (`String`), `accessToken` (`String`), `libraryId` (`String?`), `searchQuery` (`String?`), `filters` (`JellyfinSeriesFilterCriteria`, default `JellyfinSeriesFilterCriteria.defaults`), plus inherited `page`, `pageSize`, `correlationId`, `serverId`.
   - Validation in connector: `hasValidPagination` (`page >= 1 && pageSize >= 1`), canonical HTTPS `serverUrl`, non-empty `userId`, `deviceId`, `accessToken`.

### Results & Service Contract (`JellyfinSeriesService` in `openfin_core`)
- `JellyfinSeriesService.getSeriesLibraries(GetJellyfinSeriesLibrariesRequest request)` → `Future<CollectionResult<JellyfinSeriesLibrary>>`
- `JellyfinSeriesService.getSeriesGenres(GetJellyfinSeriesGenresRequest request)` → `Future<CollectionResult<JellyfinSeriesGenre>>`
- `JellyfinSeriesService.getSeries(GetJellyfinSeriesRequest request)` → `Future<CollectionResult<JellyfinSeriesItem>>` *(includes `totalCount`, `page`, `pageSize`, and `hasMore`)*

All failures return `CollectionResult.failure` with typed `ResultStatus` (`validationError`, `unauthorized`, `offline`, `cancelled`, `failure`) and `OpenfinError` (`OpenfinErrorCodes.jellyfin*` + `OpenfinErrorLocalizationKeys.jellyfin*`).

---

## 3. Exact File & Class Inventory (1 Class Per File)

### Workspace Root
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | Workspace root | `pubspec.yaml` | `workspace` entry | Register `packages/features/feature_series` |

### `packages/openfin_core`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/constants/feature_flag_ids.dart` | `FeatureFlagIds` | Add `sectionSeriesFilters = 'section.series.filters'` |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/constants/ui_slot_ids.dart` | `UiSlotIds` | Add `seriesDetail = 'series.detail'` |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/jellyfin/jellyfin_series_library.dart` | `JellyfinSeriesLibrary` | Immutable Jellyfin TV series library entity (`id`, `name`) |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/jellyfin/jellyfin_series_genre.dart` | `JellyfinSeriesGenre` | Immutable Jellyfin TV series genre entity (`id`, `name`) |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/jellyfin/jellyfin_series_sort_field.dart` | `JellyfinSeriesSortField` | Typed enum (`title`, `dateAdded`, `premiereDate`, `communityRating`) |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/jellyfin/jellyfin_series_status.dart` | `JellyfinSeriesStatus` | Typed enum (`continuing`, `ended`, `unknown`) representing Jellyfin series run status |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/jellyfin/jellyfin_series_filter_criteria.dart` | `JellyfinSeriesFilterCriteria` | Immutable sort/genre/watched (`JellyfinWatchedFilter`)/favorites criteria with `defaults`, `activeFilterCount`, `hasActiveFilters`, `isDefault`, `withoutGenre()`, `copyWith()` |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/jellyfin/jellyfin_series_item.dart` | `JellyfinSeriesItem` | Immutable Jellyfin TV series entity (`id`, `title`, `premiereYear`, `endYear`, `status`, `communityRating`, `overview`, `genres`, `posterUrl`, `isPlayed`, `unplayedEpisodeCount`, `isFavorite`, `hasUnplayedEpisodes`) |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/jellyfin/get_jellyfin_series_libraries_request.dart` | `GetJellyfinSeriesLibrariesRequest` | Typed `BaseRequest` to fetch user TV series libraries |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/jellyfin/get_jellyfin_series_genres_request.dart` | `GetJellyfinSeriesGenresRequest` | Typed `BaseRequest` to fetch TV series genres (all or library-scoped) |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/jellyfin/get_jellyfin_series_request.dart` | `GetJellyfinSeriesRequest` | Typed `PaginatedRequest` for combined library/search/sort/filter series queries |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/services/jellyfin/jellyfin_series_service.dart` | `JellyfinSeriesService` | Abstract interface for Jellyfin series library operations |
| CREATE | `openfin_core/data` | `packages/openfin_core/lib/src/data/services/jellyfin/unconfigured_jellyfin_series_service.dart` | `UnconfiguredJellyfinSeriesService` | Safe fallback returning `jellyfinConnectorNotConfigured` failures |
| MODIFY | `openfin_core` | `packages/openfin_core/lib/openfin_core.dart` | Public barrel | Export new Jellyfin series models, requests, service, and fallback |
| MODIFY | `openfin_core` | `packages/openfin_core/README.md` | Package README | Document new Jellyfin series contracts, `section.series.filters`, and `series.detail` |

### `packages/openfin_design_system`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `openfin_design_system/components/media` | `packages/openfin_design_system/lib/src/components/media/full_bleed_media_poster_card_widget.dart` | `FullBleedMediaPosterCardWidget` | Add backward-compatible optional `statusBadgeSemanticsLabel` (`String?`) wrapping `GlassStatusBadgeWidget` in `Semantics(label: ..., excludeSemantics: true)` when provided |
| MODIFY | `openfin_design_system` | `packages/openfin_design_system/README.md` | Package README | Document optional `statusBadgeSemanticsLabel` accessibility support on `FullBleedMediaPosterCardWidget` |

### `packages/openfin_connector_jellyfin`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `openfin_connector_jellyfin/data/dtos` | `packages/openfin_connector_jellyfin/lib/src/data/dtos/jellyfin_series_user_data_dto.dart` | `JellyfinSeriesUserDataDto` | Parses series `UserData` (`Played`, `IsFavorite`, `UnplayedItemCount`) |
| CREATE | `openfin_connector_jellyfin/data/dtos` | `packages/openfin_connector_jellyfin/lib/src/data/dtos/jellyfin_series_item_dto.dart` | `JellyfinSeriesItemDto` | Parses `/Users/{userId}/Items` Series DTOs (`Id`, `Name`, `ProductionYear`, `EndDate`, `Status`, `CommunityRating`, `Overview`, `Genres`, `ImageTags.Primary`, `UserData`) |
| CREATE | `openfin_connector_jellyfin/data/mappers` | `packages/openfin_connector_jellyfin/lib/src/data/mappers/jellyfin_series_query_parameters_builder.dart` | `JellyfinSeriesQueryParametersBuilder` | Maps `GetJellyfinSeriesRequest` & `GetJellyfinSeriesGenresRequest` to Jellyfin query params (`IncludeItemTypes=Series`, `SortBy`, `SortOrder`, `Filters`, `GenreIds`, `SearchTerm`, `ParentId`, `StartIndex`, `Limit`, `Fields`) |
| CREATE | `openfin_connector_jellyfin/data/mappers` | `packages/openfin_connector_jellyfin/lib/src/data/mappers/jellyfin_series_library_mapper.dart` | `JellyfinSeriesLibraryMapper` | Maps `JellyfinLibraryViewDto` (filtered strictly to `CollectionType == 'tvshows'`) → `JellyfinSeriesLibrary` |
| CREATE | `openfin_connector_jellyfin/data/mappers` | `packages/openfin_connector_jellyfin/lib/src/data/mappers/jellyfin_series_genre_mapper.dart` | `JellyfinSeriesGenreMapper` | Maps `JellyfinGenreDto` → `JellyfinSeriesGenre` |
| CREATE | `openfin_connector_jellyfin/data/mappers` | `packages/openfin_connector_jellyfin/lib/src/data/mappers/jellyfin_series_item_mapper.dart` | `JellyfinSeriesItemMapper` | Maps `JellyfinSeriesItemDto` → `JellyfinSeriesItem` (reusing `JellyfinImageUrlBuilder`, normalizing `Status` → `JellyfinSeriesStatus`, extracting `endYear` from `EndDate`, suppressing unplayed count when `isPlayed == true`) |
| CREATE | `openfin_connector_jellyfin/data/services` | `packages/openfin_connector_jellyfin/lib/src/data/services/dio_jellyfin_series_service.dart` | `DioJellyfinSeriesService` | `dio`-backed implementation of `JellyfinSeriesService` reusing shared paths, envelope/library/genre DTOs, client factory, auth header builder, and Dio error mapper |
| MODIFY | `openfin_connector_jellyfin` | `packages/openfin_connector_jellyfin/lib/openfin_connector_jellyfin.dart` | Public barrel | Export `DioJellyfinSeriesService` |
| MODIFY | `openfin_connector_jellyfin` | `packages/openfin_connector_jellyfin/README.md` | Package README | Document `DioJellyfinSeriesService` and Jellyfin series endpoints |

### `packages/features/feature_series` (New Package)
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `feature_series` | `packages/features/feature_series/pubspec.yaml` | Package manifest | Workspace package depending strictly on `openfin_core` + `openfin_design_system` |
| CREATE | `feature_series` | `packages/features/feature_series/analysis_options.yaml` | Analyzer config | Inherits root workspace strict analysis options |
| CREATE | `feature_series` | `packages/features/feature_series/l10n.yaml` | Localization config | Configures `FeatureSeriesLocalizations` generation |
| CREATE | `feature_series` | `packages/features/feature_series/README.md` | Package README | Documents role, public API, flags, slots, allowed dependencies, and blur budget |
| CREATE | `feature_series` | `packages/features/feature_series/lib/feature_series.dart` | Public barrel | Exports manifest, page, providers, state, and localizations |
| CREATE | `feature_series/module` | `packages/features/feature_series/lib/src/module/series_module_manifest.dart` | `SeriesModuleManifest` | Builds `OpenfinModuleDescriptor` for `module.series` (Dock #3 `displayOrder: 30`, `/series`) and `section.series.filters` |
| CREATE | `feature_series/l10n` | `packages/features/feature_series/lib/src/l10n/app_en.arb` | English ARB | Complete EN translations for Series module (including ICU plurals) |
| CREATE | `feature_series/l10n` | `packages/features/feature_series/lib/src/l10n/app_fr.arb` | French ARB | Complete FR translations for Series module (including ICU plurals) |
| CREATE | `feature_series/l10n` | `packages/features/feature_series/lib/src/l10n/generated/feature_series_localizations*.dart` | `FeatureSeriesLocalizations` | Generated Flutter localizations (`en`, `fr`) |
| CREATE | `feature_series/l10n` | `packages/features/feature_series/lib/src/l10n/series_error_message_resolver.dart` | `SeriesErrorMessageResolver` | Maps `OpenfinError.localizationKey` to localized Series recovery messages |
| CREATE | `feature_series/l10n` | `packages/features/feature_series/lib/src/l10n/series_year_range_formatter.dart` | `SeriesYearRangeFormatter` | Formats `premiereYear`, `endYear`, and `JellyfinSeriesStatus` into localized `YYYY–YYYY`, `YYYY–`, or `YYYY` labels |
| CREATE | `feature_series/presentation/providers` | `packages/features/feature_series/lib/src/presentation/providers/jellyfin_series_service_provider.dart` | `jellyfinSeriesServiceProvider` | DI provider defaulting to `UnconfiguredJellyfinSeriesService` |
| CREATE | `feature_series/presentation/providers` | `packages/features/feature_series/lib/src/presentation/providers/series_jellyfin_session_state.dart` | `SeriesJellyfinSessionState` | Immutable bridge state carrying active Jellyfin session credentials & restore flag |
| CREATE | `feature_series/presentation/providers` | `packages/features/feature_series/lib/src/presentation/providers/series_jellyfin_session_provider.dart` | `seriesJellyfinSessionProvider` | Reactive bridge provider overridden in app composition root |
| CREATE | `feature_series/presentation/providers` | `packages/features/feature_series/lib/src/presentation/providers/series_feature_flags_provider.dart` | `seriesFeatureFlagsProvider` | Reactive bridge provider exposing `(isModuleEnabled, isFiltersEnabled)` |
| CREATE | `feature_series/presentation/providers` | `packages/features/feature_series/lib/src/presentation/providers/series_slot_entries_provider.dart` | `seriesSlotEntriesProvider` | Family provider injecting `GlassSlotEntry` list for `UiSlotIds.seriesDetail` |
| CREATE | `feature_series/presentation/providers` | `packages/features/feature_series/lib/src/presentation/providers/series_feed_view_state.dart` | `SeriesFeedViewState` | Immutable pagination/loading/error feed slice (`items`, `currentPage`, `hasMore`, `isLoadingInitial`, `isRefreshing`, `isLoadingMore`, `initialError`, `initialErrorStatus`, `paginationError`, `hasLoadedOnce`, `isAuthExpiredError`) |
| CREATE | `feature_series/presentation/providers` | `packages/features/feature_series/lib/src/presentation/providers/series_view_state.dart` | `SeriesViewState` | Immutable root UI state (`libraries`, `isLoadingLibraries`, `selectedLibraryId`, `searchQuery`, `filters`, `genres`, `isLoadingGenres`, `genreLoadFailed`, `feed`, `selectedSeries`) |
| CREATE | `feature_series/presentation/providers` | `packages/features/feature_series/lib/src/presentation/providers/series_notifier.dart` | `SeriesNotifier` + `seriesProvider` | Riverpod notifier orchestrating TV library loading, library switching (handling stale genre IDs gracefully), debounced search, combined server-side filters, generation-guarded concurrent requests, deduplicated infinite scroll, pull-to-refresh, and live flag reactions |
| CREATE | `feature_series/presentation/pages` | `packages/features/feature_series/lib/src/presentation/pages/series_module_page.dart` | `SeriesModulePage` | Root Series page assembling `AdaptiveExpandableDetailScaffold`, live filter-popup dismissal listener, top bar, grid/skeleton/recovery states, and `series.detail` slot |
| CREATE | `feature_series/presentation/widgets/controls` | `packages/features/feature_series/lib/src/presentation/widgets/controls/series_library_selector_widget.dart` | `SeriesLibrarySelectorWidget` | Horizontally scrollable Glass pill strip (`All` + TV libraries) when `>= 2` libraries, or discrete header when `<= 1` library |
| CREATE | `feature_series/presentation/widgets/controls` | `packages/features/feature_series/lib/src/presentation/widgets/controls/series_top_control_bar_widget.dart` | `SeriesTopControlBarWidget` | Single-row top control bar combining `SeriesLibrarySelectorWidget`, feature-flagged circular Filter button with count badge, and circular Search toggle expanding `GlassSearchFieldWidget` |
| CREATE | `feature_series/presentation/widgets/filters` | `packages/features/feature_series/lib/src/presentation/widgets/filters/series_filter_dialog_widget.dart` | `SeriesFilterDialogWidget` | Elevated `GlassModalDialogWidget` with Sort (8 options), Genre (`GlassFilterChipSelectorWidget` + inline Retry), Watched Status, Favorites Only (`GlassSwitchTileWidget`), Reset, and Apply |
| CREATE | `feature_series/presentation/widgets/grid` | `packages/features/feature_series/lib/src/presentation/widgets/grid/series_poster_grid_widget.dart` | `SeriesPosterGridWidget` | Pull-to-refresh infinite-scrolling `2:3` poster grid rendering `FullBleedMediaPosterCardWidget` (rating, `Watched` or compact unplayed episode count badge with ICU-pluralized semantics, title + premiere year, zero resume progress bar) and `GlassPaginationFooterWidget` |
| CREATE | `feature_series/presentation/widgets/detail` | `packages/features/feature_series/lib/src/presentation/widgets/detail/series_detail_slot_container_widget.dart` | `SeriesDetailSlotContainerWidget` | Injectable `UiSlotIds.seriesDetail` host using `GlassSlotHostWidget` with `ModuleErrorBoundaryWidget` fallback to temporary preview |
| CREATE | `feature_series/presentation/widgets/detail` | `packages/features/feature_series/lib/src/presentation/widgets/detail/series_temporary_detail_preview_widget.dart` | `SeriesTemporaryDetailPreviewWidget` | Temporary Jellyfin series preview (poster, title, premiere year or year range, status Continuing/Ended, community rating, genres, watched / ICU-pluralized unplayed episodes summary, overview, preview notice) until Issue #13 |
| CREATE | `feature_series/presentation/widgets/recovery` | `packages/features/feature_series/lib/src/presentation/widgets/recovery/series_connection_recovery_widget.dart` | `SeriesConnectionRecoveryWidget` | Full-bleed `GlassSinglePaneScaffold` recovery panel when Jellyfin is unconfigured with CTA to Settings → Integrations |
| CREATE | `feature_series/presentation/widgets/recovery` | `packages/features/feature_series/lib/src/presentation/widgets/recovery/series_feed_state_panel_widget.dart` | `SeriesFeedStatePanelWidget` | Contextual Glass panel for auth-expired (`401`/`403`), offline/timeout/TLS retry, empty TV library (`Refresh`), and zero search/filter matches (`Clear Filters` / `Clear Search` / both) |

### `packages/features/feature_settings`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `feature_settings/l10n` | `packages/features/feature_settings/lib/src/l10n/app_en.arb` | EN ARB keys | Add `flagSectionSeriesFiltersTitle` & `flagSectionSeriesFiltersDescription` |
| MODIFY | `feature_settings/l10n` | `packages/features/feature_settings/lib/src/l10n/app_fr.arb` | FR ARB keys | Add French translations for `section.series.filters` |
| MODIFY | `feature_settings/l10n` | `packages/features/feature_settings/lib/src/l10n/generated/feature_settings_localizations*.dart` | `FeatureSettingsLocalizations` | Regenerated localizations |
| MODIFY | `feature_settings/l10n` | `packages/features/feature_settings/lib/src/l10n/feature_flag_label_resolver.dart` | `FeatureFlagLabelResolver` | Map `flagSectionSeriesFiltersTitle` & `flagSectionSeriesFiltersDescription` |

### `apps/openfin_mobile` (Wiring & `JellyfinStatusModulePage` Cleanup)
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `openfin_mobile` | `apps/openfin_mobile/pubspec.yaml` | App dependencies | Add `feature_series: any` |
| MODIFY | `openfin_mobile/module` | `apps/openfin_mobile/lib/src/module/mobile_module_catalog.dart` | `MobileModuleCatalog` | Replace inline placeholder Series descriptor with `SeriesModuleManifest.buildDescriptor()`; remove unused `placeholderModuleVersion` constant |
| MODIFY | `openfin_mobile/app` | `apps/openfin_mobile/lib/src/app/openfin_mobile_bootstrap.dart` | `OpenfinMobileBootstrap` | Wire `DioJellyfinSeriesService`, `seriesJellyfinSessionProvider`, and `seriesFeatureFlagsProvider` overrides (with optional injectable `jellyfinSeriesService`) |
| MODIFY | `openfin_mobile/app` | `apps/openfin_mobile/lib/src/app/openfin_mobile_app.dart` | `OpenfinMobileApp` | Register `FeatureSeriesLocalizations.delegate` |
| MODIFY | `openfin_mobile/navigation` | `apps/openfin_mobile/lib/src/navigation/openfin_mobile_router_provider.dart` | `openfinMobileRouterProvider` | Remove `JellyfinStatusModulePage` import and route `/series` to `SeriesModulePage` wrapped in `ModuleErrorBoundaryWidget` |
| DELETE | `openfin_mobile/presentation/pages` | `apps/openfin_mobile/lib/src/presentation/pages/jellyfin_status_module_page.dart` | `JellyfinStatusModulePage` | Remove unused temporary Jellyfin status placeholder (zero remaining consumers) |
| DELETE | `openfin_mobile/test/presentation/pages` | `apps/openfin_mobile/test/presentation/pages/jellyfin_status_module_page_test.dart` | `JellyfinStatusModulePageTest` | Remove test file dedicated exclusively to the deleted placeholder |
| MODIFY | `openfin_mobile/l10n` | `apps/openfin_mobile/lib/src/l10n/app_en.arb` & `app_fr.arb` (+ regenerated `openfin_mobile_localizations*.dart`) | `OpenfinMobileLocalizations` | Remove strictly `JellyfinStatusModulePage`-only `jellyfinConnecting*`, `jellyfinConnected*`, `jellyfinSessionExpired*`, `jellyfinOffline*`, `jellyfinOpenSettingsAction`, `jellyfinVaultError*`, and `jellyfinMetadata*` keys (preserve all `errorJellyfin*` and `dockDestinationSeries` keys) |
| MODIFY | `openfin_mobile` | `apps/openfin_mobile/README.md` | Package README | Reflect `feature_series` + `DioJellyfinSeriesService` integration and removal of `JellyfinStatusModulePage` |

---

## 4. Plugins, Feature Flags & UI Slots
- **Registered Flags (`SeriesModuleManifest`):**
  - `FeatureFlagIds.moduleSeries` (`module.series`, `scope: module`, `lifecycle: permanent`, `defaultEnabled: true`, `requiredIntegrations: {IntegrationType.jellyfin}`, Dock #3 `displayOrder: 30`, route `/series`).
  - `FeatureFlagIds.sectionSeriesFilters` (`section.series.filters`, `scope: section`, `lifecycle: permanent`, `defaultEnabled: true`, `dependsOnFlags: [FeatureFlagIds.moduleSeries]`).
- **UI Slots Used / Exposed:**
  - `UiSlotIds.seriesDetail` (`series.detail`): exposed inside `SeriesDetailSlotContainerWidget` via `seriesSlotEntriesProvider` + `GlassSlotHostWidget`. Falls back cleanly to `SeriesTemporaryDetailPreviewWidget` until Issue #13 injects the full Series Detail view.
- **Error Boundary & Offline Handling:**
  - Root `/series` route is wrapped in `ModuleErrorBoundaryWidget` in `openfinMobileRouterProvider`.
  - `UiSlotIds.seriesDetail` is isolated inside `GlassSlotHostWidget` / `ModuleErrorBoundaryWidget` so a preview or future injected plugin crash never breaks the Series grid or sibling modules.
  - **Live Toggle Reactions:**
    - `module.series` OFF → GoRouter redirects to first active dock destination (or `Settings`), `SeriesModulePage` returns `SizedBox.shrink()`, `SeriesNotifier` cancels timers, increments generation tokens, and fires zero Jellyfin series network calls.
    - `section.series.filters` OFF → `SeriesModulePage` immediately dismisses any open `SeriesFilterDialogWidget`, hides the circular Filter button, and `SeriesNotifier` clears active filters back to `JellyfinSeriesFilterCriteria.defaults` while preserving active library scope and search query.
  - **Integration Isolation:** Missing, offline, or `401`/`403` Jellyfin sessions render dedicated Glass recovery panels with direct navigation to `/settings/integrations` without affecting `Catalogue`, `Movies`, or `Settings`.

---

## 5. Glass Design System, Reusable Components & Localization (EN + FR)
- **Design System Primitives Reused:**
  - `AdaptiveExpandableDetailScaffold`, `GlassSinglePaneScaffold`, `GlassSurfaceWidget`, `GlassModalDialogWidget`, `GlassIconBadgeButtonWidget`, `GlassSearchFieldWidget`, `GlassChipWidget`, `GlassSwitchTileWidget`, `GlassActionButtonWidget`, `GlassEmptyStateWidget`, `GlassStatusBadgeWidget`, `GlassNoticeBannerWidget`, `GlassFilterChipSelectorWidget<T>`, `GlassPaginationFooterWidget`, `FullBleedMediaPosterCardWidget`, `FullBleedMediaPosterSkeletonGridWidget`, `MediaArtworkSurfaceWidget`, `GlassSlotHostWidget`, `ModuleErrorBoundaryWidget`, `OpenfinSpacing`, `OpenfinRadius`, `OpenfinMotion`, `context.openfinDockBottomInset`.
- **Reusable Widgets Updated / Extracted (`>= 3` or Non-Unique Vocation):**
  - Updated in `packages/openfin_design_system`:
    - `FullBleedMediaPosterCardWidget`: add optional `statusBadgeSemanticsLabel` (`String?`) for accessible compact badges (e.g. unplayed episode count `"12"` → `"12 unplayed episodes"` / `"12 épisodes non vus"`).
  - Domain-scoped in `packages/features/feature_series/lib/src/presentation/widgets/`:
    - `SeriesLibrarySelectorWidget`, `SeriesTopControlBarWidget`, `SeriesFilterDialogWidget`, `SeriesPosterGridWidget`, `SeriesDetailSlotContainerWidget`, `SeriesTemporaryDetailPreviewWidget`, `SeriesConnectionRecoveryWidget`, `SeriesFeedStatePanelWidget`.
  - **Zero `Widget _build...()` helper methods** anywhere.
- **Blur Budget Check:**
  - **Browse Grid:** Outer `AdaptiveExpandableDetailScaffold` pane (`Layer 1`) + `FloatingGlassDockWidget` (`Layer 2`) = **2 active `BackdropFilter` layers**. All `FullBleedMediaPosterCardWidget` items, library pills, search field, circular icon buttons, rating/`Watched`/unplayed-count badges, and `GlassPaginationFooterWidget` are strictly **zero-blur** (`enableBlur: false`).
  - **Modal / Compact Detail:** `GlassModalDialogWidget` (Filter Popup) and compact Detail Popup render `GlassSurfaceLevel.elevated` over a dimmed barrier (`<= 2` active blur layers in the same region).
  - **Reduced Transparency & Dock Clearance:** All surfaces inherit `context.isReducedTransparencyActive` via `GlassSurfaceWidget` and `GlassReadabilityScrimWidget`, falling back cleanly to high-contrast opaque surfaces while inner scrollables apply full `context.openfinDockBottomInset` clearance.
- **New l10n Keys (EN + FR):**
  - **`feature_settings` (`app_en.arb` + `app_fr.arb`):**
    - `flagSectionSeriesFiltersTitle`, `flagSectionSeriesFiltersDescription`.
  - **`feature_series` (`app_en.arb` + `app_fr.arb`):**
    - Top bar & library selector: `seriesHeaderTitle` (*Series* / *Séries*), `seriesLibraryAllLabel` (*All* / *Tout*), `seriesFilterButtonTooltip`, `seriesSearchToggleTooltip`, `seriesSearchHint`, `seriesSearchClearTooltip`.
    - Filter Popup: `seriesFilterDialogTitle`, `seriesFilterCloseTooltip`, `seriesFilterSortSectionTitle`, `seriesFilterSortTitleAsc`, `seriesFilterSortTitleDesc`, `seriesFilterSortDateAddedDesc`, `seriesFilterSortDateAddedAsc`, `seriesFilterSortPremiereDateDesc`, `seriesFilterSortPremiereDateAsc`, `seriesFilterSortRatingDesc`, `seriesFilterSortRatingAsc`, `seriesFilterGenreSectionTitle`, `seriesFilterGenreAllOption`, `seriesFilterGenreLoading`, `seriesFilterGenreUnavailable`, `seriesFilterGenreRetryAction`, `seriesFilterWatchedSectionTitle`, `seriesFilterWatchedAll`, `seriesFilterWatchedUnwatched`, `seriesFilterWatchedPlayed`, `seriesFilterFavoritesOnlyTitle`, `seriesFilterFavoritesOnlySubtitle`, `seriesFilterResetAction`, `seriesFilterApplyAction`.
    - Poster cards & semantics (with ICU plurals): `seriesPosterWatchedBadge` (*Watched* / *Vue*), `seriesPosterRatingSemanticLabel` (`{rating}`), `seriesPosterUnplayedEpisodesSemanticLabel` (`{count, plural, =1{1 unplayed episode} other{{count} unplayed episodes}}` / `{count, plural, =1{1 épisode non vu} other{{count} épisodes non vus}}`).
    - Pagination footer: `seriesPaginationLoading`, `seriesPaginationError`, `seriesPaginationRetryAction`.
    - Detail preview (with ICU plurals): `seriesDetailCloseLabel`, `seriesDetailCloseTooltip`, `seriesDetailUnrated`, `seriesDetailNoOverview`, `seriesDetailStatusContinuing` (*Continuing* / *En cours*), `seriesDetailStatusEnded` (*Ended* / *Terminée*), `seriesDetailYearRange` (`{startYear}–{endYear}`), `seriesDetailYearRangeOngoing` (`{startYear}–`), `seriesDetailStatusWatched` (*Watched* / *Vue*), `seriesDetailUnplayedEpisodesSummary` (`{count, plural, =1{1 unplayed episode} other{{count} unplayed episodes}}` / `{count, plural, =1{1 épisode non vu} other{{count} épisodes non vus}}`), `seriesDetailPreviewNotice`.
    - Recovery & empty states: `seriesUnconfiguredTitle`, `seriesUnconfiguredMessage`, `seriesOpenIntegrationsAction`, `seriesAuthExpiredTitle`, `seriesAuthExpiredMessage`, `seriesReauthenticateAction`, `seriesErrorTitle`, `seriesErrorOffline`, `seriesErrorTimeout`, `seriesErrorTls`, `seriesErrorUnexpected`, `seriesRetryAction`, `seriesEmptyLibraryTitle`, `seriesEmptyLibraryMessage`, `seriesRefreshAction`, `seriesEmptyMatchesTitle`, `seriesEmptyMatchesMessage`, `seriesClearFiltersAction`, `seriesClearSearchAction`.

---

## 6. Documentation Plan
- **Package READMEs to create/update:**
  - CREATE `packages/features/feature_series/README.md` (role, public API, `module.series` / `section.series.filters`, `UiSlotIds.seriesDetail`, allowed dependencies, blur budget).
  - UPDATE `packages/openfin_core/README.md`, `packages/openfin_design_system/README.md`, `packages/openfin_connector_jellyfin/README.md`, `apps/openfin_mobile/README.md`.
- **Complex Logic Requiring Detailed Inline Comments:**
  - `SeriesNotifier`: generation-token stale-response cancellation across concurrent library/search/filter/genre fetches, cross-page item deduplication by series `id`, graceful handling of stale `genreId` on library scope switch, live `section.series.filters` OFF reset while preserving library & search, and zero-network guard when `module.series` is OFF.
  - `JellyfinSeriesItemMapper`: ISO-8601 `EndDate` year extraction, case-insensitive `Status` → `JellyfinSeriesStatus` normalization, and suppressing `unplayedEpisodeCount` when `isPlayed == true`.
  - `JellyfinSeriesQueryParametersBuilder`: Jellyfin `IncludeItemTypes=Series`, `SortBy` secondary `SortName` tie-breaker for stable pagination, comma-separated `Filters`, and zero-based `StartIndex` calculation.

---

## 7. Targeted Test Plan
All tests follow `<tested_class_snake_case>_test.dart`, `<TestedClassName>Test` root group, `<method>_[<case>_]<expectedResult>` naming, and explicit `// Context:` + `// Expected result:` comments above every test.

- **Unit Tests:**
  - `packages/openfin_core/test/domain/models/jellyfin/jellyfin_series_filter_criteria_test.dart`:
    - `activeFilterCount_defaults_returnsZero`
    - `activeFilterCount_combinedNonDefaultCriteria_countsEachCriterion`
    - `withoutGenre_clearsGenrePreservingOtherCriteria`
  - `packages/openfin_core/test/domain/requests/jellyfin/get_jellyfin_series_request_test.dart`:
    - `toString_redactsAccessToken`
    - `hasValidPagination_nonPositiveValues_returnsFalse`
  - `packages/openfin_connector_jellyfin/test/data/services/dio_jellyfin_series_service_test.dart` (stubbed `HttpClientAdapter`, zero live network):
    - `getSeriesLibraries_filtersOnlyTvShowsCollectionViews`
    - `getSeriesGenres_scopedToLibrary_passesIncludeItemTypesSeriesAndParentId`
    - `getSeries_combinedSearchAndFilters_sendsExpectedQueryAndMapsPagination`
    - `getSeries_playedUnplayedContinuingAndEndedItems_mapsSeriesMetadataAccurately`
    - `getSeries_unauthorized401_returnsSessionExpiredResult`
    - `getSeries_forbidden403_returnsInsufficientPermissionsResult`
    - `getSeries_timeoutOrConnectionError_returnsOfflineResult`
    - `getSeries_invalidPaginationOrHttpUrl_returnsValidationError`
  - `packages/features/feature_series/test/l10n/series_year_range_formatter_test.dart`:
    - `format_premiereAndEndYear_returnsYearRange`
    - `format_continuingSeriesWithoutEndYear_returnsOngoingRange`
    - `format_singleYearOrEndedSameYear_returnsSingleYear`
    - `format_missingPremiereYear_returnsNull`
  - `packages/features/feature_series/test/presentation/providers/series_notifier_test.dart` (with `StubJellyfinSeriesService`):
    - `build_moduleDisabled_triggersZeroNetworkCalls`
    - `build_configuredSession_loadsLibrariesPageOneAndGenres`
    - `selectLibrary_switchesScopeResetsPageAndRefreshesGenres`
    - `updateSearchQuery_debouncesAndCombinesWithActiveFilters`
    - `loadNextPage_deduplicatesItemsAndAppendsPageTwo`
    - `loadNextPage_failure_preservesExistingItemsAndSetsPaginationError`
    - `concurrentRequests_staleResponse_discardedByGenerationToken`
    - `featureFlagFiltersDisabled_clearsFiltersAndReloadsPreservingLibraryAndSearch`
- **Widget Tests:**
  - `packages/openfin_design_system/test/components/media/full_bleed_media_poster_card_widget_test.dart` (extend existing):
    - `build_statusBadgeSemanticsLabel_appliesCustomSemanticsWithZeroBlur`
  - `packages/features/feature_series/test/presentation/pages/series_module_page_test.dart`:
    - `build_unconfiguredJellyfin_rendersRecoveryPanelWithIntegrationsCta`
    - `build_multipleLibraries_rendersScrollablePillSelectorStartingWithAll`
    - `build_singleLibrary_rendersDiscreteHeaderInsteadOfPillSelector`
    - `build_seriesPosterCards_rendersWatchedAndUnplayedCountBadgesWithZeroProgressBar`
    - `build_offlineInitialLoad_rendersOfflineCardWithRetry`
    - `build_authExpired401_rendersSessionExpiredPrompt`
    - `build_emptyLibraryVsZeroFilterMatches_rendersDistinctEmptyStatesWithClearActions`
    - `selectSeries_compactViewport_opensGlassPopupWithSeriesPreviewAndPreservesScrollOnDismiss`
    - `selectSeries_landscapeViewport_opensSplitDetailPaneAndClosesBackToFullWidth`
    - `toggleSectionSeriesFiltersOff_liveWhileDialogOpen_dismissesDialogAndHidesButton`
    - `build_frenchLocaleAndReducedTransparency_rendersLocalizedCopyAndPluralsWithoutBlur`
    - `detailSlot_throwingInjectedSection_isolatedByModuleErrorBoundary`

---

## 8. Execution Order
1. **Step 1 (`openfin_core`):** Add constants (`FeatureFlagIds.sectionSeriesFilters`, `UiSlotIds.seriesDetail`), Jellyfin series models/enums/filter criteria, `BaseRequest`/`PaginatedRequest` subclasses, `JellyfinSeriesService`, `UnconfiguredJellyfinSeriesService`, barrel exports, and README update.
2. **Step 2 (`openfin_design_system`):** Extend `FullBleedMediaPosterCardWidget` with optional `statusBadgeSemanticsLabel` and update README.
3. **Step 3 (`openfin_connector_jellyfin`):** Create Series DTOs (`JellyfinSeriesUserDataDto`, `JellyfinSeriesItemDto`), mappers (`JellyfinSeriesQueryParametersBuilder`, `JellyfinSeriesLibraryMapper`, `JellyfinSeriesGenreMapper`, `JellyfinSeriesItemMapper`), `DioJellyfinSeriesService`, update barrel exports and README.
4. **Step 4 (`feature_series` & `feature_settings`):** Register `packages/features/feature_series` in root `pubspec.yaml`, scaffold `feature_series` (manifest, EN+FR ARB with ICU plurals + `gen-l10n`, formatters/resolvers, providers/notifier, top control bar, filter dialog, poster grid, detail slot container + temporary preview, recovery/empty panels, root page, README), and add `section.series.filters` labels to `feature_settings` (EN+FR ARB + `gen-l10n` + `FeatureFlagLabelResolver`).
5. **Step 5 (`apps/openfin_mobile` & Cleanup):** Add `feature_series` dependency, replace placeholder Series module in `MobileModuleCatalog`, wire providers in `OpenfinMobileBootstrap`, register `FeatureSeriesLocalizations.delegate` in `OpenfinMobileApp`, route `/series` to `SeriesModulePage` in `openfinMobileRouterProvider`, delete `JellyfinStatusModulePage` + its widget test + its strictly unused l10n keys (`gen-l10n`), and update README.
6. **Step 6 (Tests & Verification):** Run `melos bootstrap`, implement all targeted unit and widget tests, and verify `dart format --output=none --set-exit-if-changed .`, `melos run analyze`, `melos run test`, and `melos run verify:boundaries`.

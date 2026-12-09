# Implementation Plan — Jellyfin Movies Library Grid Page (#11)

- **GitHub Issue:** [#11 — feat(movies): add Jellyfin movies library grid page with infinite scroll and filters](https://github.com/NottarJohnny/Openfin/issues/11)
- **Draft Pull Request:** [#25 — feat(movies): add Jellyfin movies library grid page with infinite scroll and filters](https://github.com/NottarJohnny/Openfin/pull/25)
- **Feature Branch / Worktree:** `feat/11-jellyfin-movies-grid` (`../openfin-worktrees/feat-11-jellyfin-movies-grid`)

---

## 1. Architectural Impact & Dependencies
- **Packages Created / Modified:**
  - **MODIFY** `pubspec.yaml` (workspace root) — register `packages/features/feature_movies` in the Dart/Melos workspace.
  - **MODIFY** `packages/openfin_core` — add Jellyfin movie domain models, filter/sort value objects, `BaseRequest`/`PaginatedRequest` subclasses, `JellyfinMoviesService` interface, `UnconfiguredJellyfinMoviesService` fallback, `FeatureFlagIds.sectionMoviesFilters`, and `UiSlotIds.moviesDetail`.
  - **MODIFY** `packages/openfin_design_system` — extend `FullBleedMediaPosterCardWidget` with an optional subtle Glass resume progress bar (`progressFraction`), and promote three domain-agnostic, cross-feature UI primitives needed by both `feature_movies` and upcoming `feature_series`: `GlassFilterChipSelectorWidget<T>`, `GlassPaginationFooterWidget`, and `FullBleedMediaPosterSkeletonGridWidget`. *(Existing `feature_catalogue` widgets are intentionally left untouched in this PR to avoid unrelated churn outside Issue #11 scope.)*
  - **MODIFY** `packages/openfin_connector_jellyfin` — implement `DioJellyfinMoviesService`, Jellyfin library/genre/movie DTOs, mappers, and `JellyfinImageUrlBuilder` for optimized HTTPS poster URLs.
  - **CREATE** `packages/features/feature_movies` — new feature module package implementing the Movies destination, Top Control Bar (library pill selector / single-library header, Filter button + Glass Filter Popup, debounced Search), infinite-scroll poster grid, Adaptive Expandable Detail container (`UiSlotIds.moviesDetail`) with temporary preview, recovery/empty states, and EN + FR localization.
  - **MODIFY** `packages/features/feature_settings` — add EN + FR l10n entries and `FeatureFlagLabelResolver` mappings for `FeatureFlagIds.sectionMoviesFilters`.
  - **MODIFY** `apps/openfin_mobile` — wire `feature_movies` into `pubspec.yaml`, `MobileModuleCatalog`, `OpenfinMobileBootstrap`, `OpenfinMobileApp` (l10n delegate), and `openfinMobileRouterProvider` (`/movies` → `MoviesModulePage`), while preserving `JellyfinStatusModulePage` for `Series`.
- **Dependency Graph Check:** Confirmed compliant:
  - `openfin_core`: zero internal Openfin dependencies.
  - `openfin_design_system`: zero internal Openfin dependencies (Flutter + UI tokens only).
  - `openfin_connector_jellyfin`: depends only on `openfin_core` (+ `dio`, `meta`).
  - `feature_movies`: depends only on `openfin_core` and `openfin_design_system` (+ `flutter`, `flutter_localizations`, `flutter_riverpod`, `intl`, `material_ui`, `meta`). Zero horizontal imports to `feature_catalogue`, `feature_settings`, or `openfin_connector_jellyfin`.
  - `apps/openfin_mobile`: composition root only — adds `feature_movies: any` in `apps/openfin_mobile/pubspec.yaml`.
  - All cross-package imports remain strictly barrel-only (`package:<pkg>/<pkg>.dart`).
- **ADR Required:** No (strictly follows `ADR-0001` through `ADR-0006` and the established `feature_catalogue` modular pattern).

---

## 2. Core Contracts (Requests & Results)

### Requests (`BaseRequest` / `PaginatedRequest` subclasses in `openfin_core`)
All authenticated requests carry `serverUrl`, `userId`, `deviceId`, and `accessToken`, and **redact `accessToken`** in `toString()` via `JellyfinSessionCredentials.redactedSecretPlaceholder` (`<redacted>`).

1. **`GetJellyfinMovieLibrariesRequest`** (`packages/openfin_core/lib/src/domain/requests/jellyfin/get_jellyfin_movie_libraries_request.dart`, extends `BaseRequest`, `actionType = ResultActionType.fetch`):
   - Fields: `serverUrl` (`String`), `userId` (`String`), `deviceId` (`String`), `accessToken` (`String`), plus `correlationId` / `serverId`.
   - Validation in connector: canonical HTTPS `serverUrl` via `OpenfinServerUrlValidator.tryNormalizeBaseUrl`, non-empty `userId`, `deviceId`, `accessToken`.
2. **`GetJellyfinMovieGenresRequest`** (`packages/openfin_core/lib/src/domain/requests/jellyfin/get_jellyfin_movie_genres_request.dart`, extends `BaseRequest`, `actionType = ResultActionType.fetch`):
   - Fields: `serverUrl` (`String`), `userId` (`String`), `deviceId` (`String`), `accessToken` (`String`), `libraryId` (`String?` — `null` scopes genres across all movie libraries).
   - Validation in connector: canonical HTTPS `serverUrl`, non-empty `userId`, `deviceId`, `accessToken`.
3. **`GetJellyfinMoviesRequest`** (`packages/openfin_core/lib/src/domain/requests/jellyfin/get_jellyfin_movies_request.dart`, extends `PaginatedRequest`, `actionType = ResultActionType.fetch`, default `page = 1`, `pageSize = 30`):
   - Fields: `serverUrl` (`String`), `userId` (`String`), `deviceId` (`String`), `accessToken` (`String`), `libraryId` (`String?`), `searchQuery` (`String?`), `filters` (`JellyfinMovieFilterCriteria`, default `JellyfinMovieFilterCriteria.defaults`), plus inherited `page`, `pageSize`, `correlationId`, `serverId`.
   - Validation in connector: `hasValidPagination` (`page >= 1 && pageSize >= 1`), canonical HTTPS `serverUrl`, non-empty `userId`, `deviceId`, `accessToken`.

### Results & Service Contract (`JellyfinMoviesService` in `openfin_core`)
- `JellyfinMoviesService.getMovieLibraries(GetJellyfinMovieLibrariesRequest request)` → `Future<CollectionResult<JellyfinMovieLibrary>>`
- `JellyfinMoviesService.getMovieGenres(GetJellyfinMovieGenresRequest request)` → `Future<CollectionResult<JellyfinMovieGenre>>`
- `JellyfinMoviesService.getMovies(GetJellyfinMoviesRequest request)` → `Future<CollectionResult<JellyfinMovieItem>>` *(includes `totalCount`, `page`, `pageSize`, and `hasMore`)*

All failures return `CollectionResult.failure` with typed `ResultStatus` (`validationError`, `unauthorized`, `offline`, `cancelled`, `failure`) and `OpenfinError` (`OpenfinErrorCodes.jellyfin*` + `OpenfinErrorLocalizationKeys.jellyfin*`).

---

## 3. Exact File & Class Inventory (1 Class Per File)

### Workspace Root
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | Workspace root | `pubspec.yaml` | `workspace` entry | Register `packages/features/feature_movies` |

### `packages/openfin_core`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/constants/feature_flag_ids.dart` | `FeatureFlagIds` | Add `sectionMoviesFilters = 'section.movies.filters'` |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/constants/ui_slot_ids.dart` | `UiSlotIds` | Add `moviesDetail = 'movies.detail'` |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/jellyfin/jellyfin_movie_library.dart` | `JellyfinMovieLibrary` | Immutable Jellyfin movie library entity (`id`, `name`) |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/jellyfin/jellyfin_movie_genre.dart` | `JellyfinMovieGenre` | Immutable Jellyfin movie genre entity (`id`, `name`) |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/jellyfin/jellyfin_movie_sort_field.dart` | `JellyfinMovieSortField` | Typed enum (`title`, `dateAdded`, `releaseDate`, `communityRating`) |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/jellyfin/jellyfin_watched_filter.dart` | `JellyfinWatchedFilter` | Typed enum (`all`, `unwatched`, `watched`) |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/jellyfin/jellyfin_movie_filter_criteria.dart` | `JellyfinMovieFilterCriteria` | Immutable sort/genre/watched/favorites criteria with `defaults`, `activeFilterCount`, `hasActiveFilters`, `isDefault`, `withoutGenre()`, `copyWith()` |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/jellyfin/jellyfin_movie_item.dart` | `JellyfinMovieItem` | Immutable Jellyfin movie entity (`id`, `title`, `releaseYear`, `runtimeMinutes`, `communityRating`, `overview`, `genres`, `posterUrl`, `isPlayed`, `isFavorite`, `playbackProgressFraction`) |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/jellyfin/get_jellyfin_movie_libraries_request.dart` | `GetJellyfinMovieLibrariesRequest` | Typed `BaseRequest` to fetch user movie libraries |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/jellyfin/get_jellyfin_movie_genres_request.dart` | `GetJellyfinMovieGenresRequest` | Typed `BaseRequest` to fetch movie genres (all or library-scoped) |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/jellyfin/get_jellyfin_movies_request.dart` | `GetJellyfinMoviesRequest` | Typed `PaginatedRequest` for combined library/search/sort/filter movie queries |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/services/jellyfin/jellyfin_movies_service.dart` | `JellyfinMoviesService` | Abstract interface for Jellyfin movies library operations |
| CREATE | `openfin_core/data` | `packages/openfin_core/lib/src/data/services/jellyfin/unconfigured_jellyfin_movies_service.dart` | `UnconfiguredJellyfinMoviesService` | Safe fallback returning `jellyfinConnectorNotConfigured` failures |
| MODIFY | `openfin_core` | `packages/openfin_core/lib/openfin_core.dart` | Public barrel | Export new Jellyfin movie models, requests, service, and fallback |
| MODIFY | `openfin_core` | `packages/openfin_core/README.md` | Package README | Document new Jellyfin movie contracts, `section.movies.filters`, and `movies.detail` |

### `packages/openfin_design_system`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `openfin_design_system/components/media` | `packages/openfin_design_system/lib/src/components/media/full_bleed_media_poster_card_widget.dart` | `FullBleedMediaPosterCardWidget` | Add optional `progressFraction` (`double?`) & `progressSemanticsLabel` (`String?`) rendering `GlassProgressBarWidget` when `0 < progressFraction < 1` |
| CREATE | `openfin_design_system/components/controls` | `packages/openfin_design_system/lib/src/components/controls/glass_filter_chip_selector_widget.dart` | `GlassFilterChipSelectorWidget<T>` | Domain-agnostic titled `Wrap` of `GlassChipWidget` options with optional inline status message and retry action |
| CREATE | `openfin_design_system/components/feedback` | `packages/openfin_design_system/lib/src/components/feedback/glass_pagination_footer_widget.dart` | `GlassPaginationFooterWidget` | Domain-agnostic non-blocking infinite-scroll loading & inline Retry footer |
| CREATE | `openfin_design_system/components/media` | `packages/openfin_design_system/lib/src/components/media/full_bleed_media_poster_skeleton_grid_widget.dart` | `FullBleedMediaPosterSkeletonGridWidget` | Domain-agnostic responsive `2:3` shimmer skeleton grid with dock-aware bottom padding |
| MODIFY | `openfin_design_system` | `packages/openfin_design_system/lib/openfin_design_system.dart` | Public barrel | Export `GlassFilterChipSelectorWidget`, `GlassPaginationFooterWidget`, and `FullBleedMediaPosterSkeletonGridWidget` |
| MODIFY | `openfin_design_system` | `packages/openfin_design_system/README.md` | Package README | Document poster resume progress bar and new promoted primitives |

### `packages/openfin_connector_jellyfin`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `openfin_connector_jellyfin/data/client` | `packages/openfin_connector_jellyfin/lib/src/data/client/jellyfin_api_paths.dart` | `JellyfinApiPaths` | Add relative paths `userViews(userId)`, `genres`, `userItems(userId)`, `itemPrimaryImage(itemId)` |
| CREATE | `openfin_connector_jellyfin/data/dtos` | `packages/openfin_connector_jellyfin/lib/src/data/dtos/jellyfin_items_envelope_dto.dart` | `JellyfinItemsEnvelopeDto` | Parses Jellyfin `{ Items, TotalRecordCount, StartIndex }` envelopes |
| CREATE | `openfin_connector_jellyfin/data/dtos` | `packages/openfin_connector_jellyfin/lib/src/data/dtos/jellyfin_library_view_dto.dart` | `JellyfinLibraryViewDto` | Parses `/Users/{userId}/Views` library items (`Id`, `Name`, `CollectionType`) |
| CREATE | `openfin_connector_jellyfin/data/dtos` | `packages/openfin_connector_jellyfin/lib/src/data/dtos/jellyfin_genre_dto.dart` | `JellyfinGenreDto` | Parses `/Genres` items (`Id`, `Name`) |
| CREATE | `openfin_connector_jellyfin/data/dtos` | `packages/openfin_connector_jellyfin/lib/src/data/dtos/jellyfin_movie_user_data_dto.dart` | `JellyfinMovieUserDataDto` | Parses `UserData` (`Played`, `IsFavorite`, `PlayedPercentage`, `PlaybackPositionTicks`) |
| CREATE | `openfin_connector_jellyfin/data/dtos` | `packages/openfin_connector_jellyfin/lib/src/data/dtos/jellyfin_movie_item_dto.dart` | `JellyfinMovieItemDto` | Parses `/Users/{userId}/Items` Movie DTOs (title, year, ticks, rating, overview, genres, primary image tag, userData) |
| CREATE | `openfin_connector_jellyfin/data/mappers` | `packages/openfin_connector_jellyfin/lib/src/data/mappers/jellyfin_image_url_builder.dart` | `JellyfinImageUrlBuilder` | Builds reverse-proxy-safe optimized HTTPS `/Items/{id}/Images/Primary?maxWidth=...&quality=...&tag=...` URLs |
| CREATE | `openfin_connector_jellyfin/data/mappers` | `packages/openfin_connector_jellyfin/lib/src/data/mappers/jellyfin_movie_query_parameters_builder.dart` | `JellyfinMovieQueryParametersBuilder` | Maps `GetJellyfinMoviesRequest` & `JellyfinMovieFilterCriteria` to Jellyfin query params (`SortBy`, `SortOrder`, `Filters`, `GenreIds`, `SearchTerm`, `ParentId`, `StartIndex`, `Limit`, `Fields`) |
| CREATE | `openfin_connector_jellyfin/data/mappers` | `packages/openfin_connector_jellyfin/lib/src/data/mappers/jellyfin_movie_library_mapper.dart` | `JellyfinMovieLibraryMapper` | Maps `JellyfinLibraryViewDto` (filtered to `CollectionType == 'movies'`) → `JellyfinMovieLibrary` |
| CREATE | `openfin_connector_jellyfin/data/mappers` | `packages/openfin_connector_jellyfin/lib/src/data/mappers/jellyfin_movie_genre_mapper.dart` | `JellyfinMovieGenreMapper` | Maps `JellyfinGenreDto` → `JellyfinMovieGenre` |
| CREATE | `openfin_connector_jellyfin/data/mappers` | `packages/openfin_connector_jellyfin/lib/src/data/mappers/jellyfin_movie_item_mapper.dart` | `JellyfinMovieItemMapper` | Maps `JellyfinMovieItemDto` → `JellyfinMovieItem` (including runtime minutes & strict `0 < progress < 1` calculation) |
| CREATE | `openfin_connector_jellyfin/data/services` | `packages/openfin_connector_jellyfin/lib/src/data/services/dio_jellyfin_movies_service.dart` | `DioJellyfinMoviesService` | `dio`-backed implementation of `JellyfinMoviesService` |
| MODIFY | `openfin_connector_jellyfin` | `packages/openfin_connector_jellyfin/lib/openfin_connector_jellyfin.dart` | Public barrel | Export `DioJellyfinMoviesService` |
| MODIFY | `openfin_connector_jellyfin` | `packages/openfin_connector_jellyfin/README.md` | Package README | Document `DioJellyfinMoviesService` and Jellyfin movie endpoints |

### `packages/features/feature_movies` (New Package)
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `feature_movies` | `packages/features/feature_movies/pubspec.yaml` | Package manifest | Workspace package depending strictly on `openfin_core` + `openfin_design_system` |
| CREATE | `feature_movies` | `packages/features/feature_movies/analysis_options.yaml` | Analyzer config | Inherits root workspace strict analysis options |
| CREATE | `feature_movies` | `packages/features/feature_movies/l10n.yaml` | Localization config | Configures `FeatureMoviesLocalizations` generation |
| CREATE | `feature_movies` | `packages/features/feature_movies/README.md` | Package README | Documents role, public API, flags, slots, and invariants |
| CREATE | `feature_movies` | `packages/features/feature_movies/lib/feature_movies.dart` | Public barrel | Exports manifest, page, providers, state, and localizations |
| CREATE | `feature_movies/module` | `packages/features/feature_movies/lib/src/module/movies_module_manifest.dart` | `MoviesModuleManifest` | Builds `OpenfinModuleDescriptor` for `module.movies` (Dock #2, `/movies`) and `section.movies.filters` |
| CREATE | `feature_movies/l10n` | `packages/features/feature_movies/lib/src/l10n/app_en.arb` | English ARB | Complete EN translations for Movies module |
| CREATE | `feature_movies/l10n` | `packages/features/feature_movies/lib/src/l10n/app_fr.arb` | French ARB | Complete FR translations for Movies module |
| CREATE | `feature_movies/l10n` | `packages/features/feature_movies/lib/src/l10n/generated/feature_movies_localizations*.dart` | `FeatureMoviesLocalizations` | Generated Flutter localizations (`en`, `fr`) |
| CREATE | `feature_movies/l10n` | `packages/features/feature_movies/lib/src/l10n/movies_error_message_resolver.dart` | `MoviesErrorMessageResolver` | Maps `OpenfinError.localizationKey` to localized Movies recovery messages |
| CREATE | `feature_movies/l10n` | `packages/features/feature_movies/lib/src/l10n/movies_runtime_formatter.dart` | `MoviesRuntimeFormatter` | Formats `runtimeMinutes` cleanly using localized hours/minutes patterns (`1h 42m` / `48m`) |
| CREATE | `feature_movies/presentation/providers` | `packages/features/feature_movies/lib/src/presentation/providers/jellyfin_movies_service_provider.dart` | `jellyfinMoviesServiceProvider` | DI provider defaulting to `UnconfiguredJellyfinMoviesService` |
| CREATE | `feature_movies/presentation/providers` | `packages/features/feature_movies/lib/src/presentation/providers/movies_jellyfin_session_state.dart` | `MoviesJellyfinSessionState` | Immutable bridge state carrying active Jellyfin session credentials & restore/expired flags |
| CREATE | `feature_movies/presentation/providers` | `packages/features/feature_movies/lib/src/presentation/providers/movies_jellyfin_session_provider.dart` | `moviesJellyfinSessionProvider` | Reactive bridge provider overridden in app composition root |
| CREATE | `feature_movies/presentation/providers` | `packages/features/feature_movies/lib/src/presentation/providers/movies_feature_flags_provider.dart` | `moviesFeatureFlagsProvider` | Reactive bridge provider exposing `(isModuleEnabled, isFiltersEnabled)` |
| CREATE | `feature_movies/presentation/providers` | `packages/features/feature_movies/lib/src/presentation/providers/movies_slot_entries_provider.dart` | `moviesSlotEntriesProvider` | Family provider injecting `GlassSlotEntry` list for `UiSlotIds.moviesDetail` |
| CREATE | `feature_movies/presentation/providers` | `packages/features/feature_movies/lib/src/presentation/providers/movies_feed_view_state.dart` | `MoviesFeedViewState` | Immutable pagination/loading/error feed slice (`items`, `currentPage`, `hasMore`, `isLoadingInitial`, `isRefreshing`, `isLoadingMore`, `initialError`, `initialErrorStatus`, `paginationError`, `hasLoadedOnce`, `isAuthExpiredError`) |
| CREATE | `feature_movies/presentation/providers` | `packages/features/feature_movies/lib/src/presentation/providers/movies_view_state.dart` | `MoviesViewState` | Immutable root UI state (`libraries`, `isLoadingLibraries`, `selectedLibraryId`, `searchQuery`, `filters`, `genres`, `isLoadingGenres`, `genreLoadFailed`, `feed`, `selectedMovie`) |
| CREATE | `feature_movies/presentation/providers` | `packages/features/feature_movies/lib/src/presentation/providers/movies_notifier.dart` | `MoviesNotifier` + `moviesProvider` | Riverpod notifier orchestrating library loading, debounced search, combined server-side filters, generation-guarded concurrent requests, deduplicated infinite scroll, pull-to-refresh, and live flag reactions |
| CREATE | `feature_movies/presentation/pages` | `packages/features/feature_movies/lib/src/presentation/pages/movies_module_page.dart` | `MoviesModulePage` | Root Movies page assembling `AdaptiveExpandableDetailScaffold`, live filter-popup dismissal listener, top bar, grid/skeleton/recovery states, and `movies.detail` slot |
| CREATE | `feature_movies/presentation/widgets/controls` | `packages/features/feature_movies/lib/src/presentation/widgets/controls/movies_library_selector_widget.dart` | `MoviesLibrarySelectorWidget` | Horizontally scrollable Glass pill strip (`All` + libraries) when `>= 2` libraries, or discrete header when `<= 1` library |
| CREATE | `feature_movies/presentation/widgets/controls` | `packages/features/feature_movies/lib/src/presentation/widgets/controls/movies_top_control_bar_widget.dart` | `MoviesTopControlBarWidget` | Single-row top control bar combining `MoviesLibrarySelectorWidget`, feature-flagged circular Filter button with count badge, and circular Search toggle expanding `GlassSearchFieldWidget` |
| CREATE | `feature_movies/presentation/widgets/filters` | `packages/features/feature_movies/lib/src/presentation/widgets/filters/movies_filter_dialog_widget.dart` | `MoviesFilterDialogWidget` | Elevated `GlassModalDialogWidget` with Sort, Genre (`GlassFilterChipSelectorWidget` + inline retry), Watched Status, Favorites Only (`GlassSwitchTileWidget`), Reset, and Apply |
| CREATE | `feature_movies/presentation/widgets/grid` | `packages/features/feature_movies/lib/src/presentation/widgets/grid/movies_poster_grid_widget.dart` | `MoviesPosterGridWidget` | Pull-to-refresh infinite-scrolling `2:3` poster grid rendering `FullBleedMediaPosterCardWidget` (rating, `Watched` badge, resume progress bar, title + year) and `GlassPaginationFooterWidget` |
| CREATE | `feature_movies/presentation/widgets/detail` | `packages/features/feature_movies/lib/src/presentation/widgets/detail/movies_detail_slot_container_widget.dart` | `MoviesDetailSlotContainerWidget` | Injectable `UiSlotIds.moviesDetail` host using `GlassSlotHostWidget` with `ModuleErrorBoundaryWidget` fallback to temporary preview |
| CREATE | `feature_movies/presentation/widgets/detail` | `packages/features/feature_movies/lib/src/presentation/widgets/detail/movies_temporary_detail_preview_widget.dart` | `MoviesTemporaryDetailPreviewWidget` | Temporary Jellyfin movie preview (poster, title, year, runtime, rating, genres, watched/resume status, overview) until Issue #13 |
| CREATE | `feature_movies/presentation/widgets/recovery` | `packages/features/feature_movies/lib/src/presentation/widgets/recovery/movies_connection_recovery_widget.dart` | `MoviesConnectionRecoveryWidget` | Full-bleed `GlassSinglePaneScaffold` recovery panel when Jellyfin is unconfigured with CTA to Settings → Integrations |
| CREATE | `feature_movies/presentation/widgets/recovery` | `packages/features/feature_movies/lib/src/presentation/widgets/recovery/movies_feed_state_panel_widget.dart` | `MoviesFeedStatePanelWidget` | Contextual Glass panel for auth-expired (`401`/`403`), offline/timeout retry, empty server library (`Refresh`), and zero search/filter matches (`Clear Filters` / `Clear Search` / both) |

### `packages/features/feature_settings`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `feature_settings/l10n` | `packages/features/feature_settings/lib/src/l10n/app_en.arb` | EN ARB keys | Add `flagSectionMoviesFiltersTitle` & `flagSectionMoviesFiltersDescription` |
| MODIFY | `feature_settings/l10n` | `packages/features/feature_settings/lib/src/l10n/app_fr.arb` | FR ARB keys | Add French translations for `section.movies.filters` |
| MODIFY | `feature_settings/l10n` | `packages/features/feature_settings/lib/src/l10n/generated/feature_settings_localizations*.dart` | `FeatureSettingsLocalizations` | Regenerated localizations |
| MODIFY | `feature_settings/l10n` | `packages/features/feature_settings/lib/src/l10n/feature_flag_label_resolver.dart` | `FeatureFlagLabelResolver` | Map `flagSectionMoviesFiltersTitle` & `flagSectionMoviesFiltersDescription` |

### `apps/openfin_mobile`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `openfin_mobile` | `apps/openfin_mobile/pubspec.yaml` | App dependencies | Add `feature_movies: any` |
| MODIFY | `openfin_mobile/module` | `apps/openfin_mobile/lib/src/module/mobile_module_catalog.dart` | `MobileModuleCatalog` | Replace placeholder Movies descriptor with `MoviesModuleManifest.buildDescriptor()` |
| MODIFY | `openfin_mobile/app` | `apps/openfin_mobile/lib/src/app/openfin_mobile_bootstrap.dart` | `OpenfinMobileBootstrap` | Wire `DioJellyfinMoviesService`, `moviesJellyfinSessionProvider`, and `moviesFeatureFlagsProvider` overrides |
| MODIFY | `openfin_mobile/app` | `apps/openfin_mobile/lib/src/app/openfin_mobile_app.dart` | `OpenfinMobileApp` | Register `FeatureMoviesLocalizations.delegate` |
| MODIFY | `openfin_mobile/navigation` | `apps/openfin_mobile/lib/src/navigation/openfin_mobile_router_provider.dart` | `openfinMobileRouterProvider` | Route `/movies` to `MoviesModulePage` wrapped in `ModuleErrorBoundaryWidget` (keep `JellyfinStatusModulePage` for `Series`) |
| MODIFY | `openfin_mobile` | `apps/openfin_mobile/README.md` | Package README | Reflect `feature_movies` integration |

---

## 4. Plugins, Feature Flags & UI Slots
- **Registered Flags (`MoviesModuleManifest`):**
  - `FeatureFlagIds.moduleMovies` (`module.movies`, `scope: module`, `lifecycle: permanent`, `defaultEnabled: true`, `requiredIntegrations: {IntegrationType.jellyfin}`, Dock #2 `displayOrder: 20`, route `/movies`).
  - `FeatureFlagIds.sectionMoviesFilters` (`section.movies.filters`, `scope: section`, `lifecycle: permanent`, `defaultEnabled: true`, `dependsOnFlags: [FeatureFlagIds.moduleMovies]`).
- **UI Slots Used / Exposed:**
  - `UiSlotIds.moviesDetail` (`movies.detail`): exposed inside `MoviesDetailSlotContainerWidget` via `moviesSlotEntriesProvider` + `GlassSlotHostWidget`. Falls back cleanly to `MoviesTemporaryDetailPreviewWidget` until Issue #13 injects the full Movie Detail view.
- **Error Boundary & Offline Handling:**
  - Root `/movies` route is wrapped in `ModuleErrorBoundaryWidget` in `openfinMobileRouterProvider`.
  - `UiSlotIds.moviesDetail` is isolated inside `GlassSlotHostWidget` / `ModuleErrorBoundaryWidget` so a preview or future plugin crash never breaks the Movies grid.
  - **Live Toggle Reactions:**
    - `module.movies` OFF → GoRouter redirects to first active dock destination (or `Settings`), `MoviesModulePage` returns `SizedBox.shrink()`, `MoviesNotifier` cancels timers, increments generation tokens, and fires zero network calls.
    - `section.movies.filters` OFF → `MoviesModulePage` immediately dismisses any open `MoviesFilterDialogWidget`, hides the Filter button, and `MoviesNotifier` clears active filters back to `JellyfinMovieFilterCriteria.defaults` while preserving active library scope and search query.
  - **Integration Isolation:** Missing, offline, or `401`/`403` Jellyfin sessions render dedicated Glass recovery panels with direct navigation to `/settings/integrations` without affecting `Catalogue` or `Settings`.

---

## 5. Glass Design System, Reusable Components & Localization (EN + FR)
- **Design System Primitives Reused:**
  - `AdaptiveExpandableDetailScaffold`, `GlassSinglePaneScaffold`, `GlassSurfaceWidget`, `GlassModalDialogWidget`, `GlassIconBadgeButtonWidget`, `GlassSearchFieldWidget`, `GlassChipWidget`, `GlassSwitchTileWidget`, `GlassActionButtonWidget`, `GlassEmptyStateWidget`, `GlassStatusBadgeWidget`, `GlassNoticeBannerWidget`, `GlassProgressBarWidget`, `FullBleedMediaPosterCardWidget`, `FullBleedMediaPosterSkeletonCardWidget`, `MediaArtworkSurfaceWidget`, `GlassSlotHostWidget`, `ModuleErrorBoundaryWidget`, `OpenfinSpacing`, `OpenfinRadius`, `OpenfinMotion`, `context.openfinDockBottomInset`.
- **New Reusable Widgets Extracted (`>= 3` or Non-Unique Vocation):**
  - Promoted to `packages/openfin_design_system` (domain-agnostic, shared by `feature_movies` now and `feature_series` next):
    - `FullBleedMediaPosterCardWidget` (enhanced with optional `progressFraction` + `progressSemanticsLabel` for Glass resume progress bar).
    - `GlassFilterChipSelectorWidget<T>` (titled chip selector with optional inline status + retry button).
    - `GlassPaginationFooterWidget` (non-blocking bottom loading & inline Retry card).
    - `FullBleedMediaPosterSkeletonGridWidget` (responsive `2:3` shimmer skeleton grid).
  - Domain-scoped in `packages/features/feature_movies/lib/src/presentation/widgets/`:
    - `MoviesLibrarySelectorWidget`, `MoviesTopControlBarWidget`, `MoviesFilterDialogWidget`, `MoviesPosterGridWidget`, `MoviesDetailSlotContainerWidget`, `MoviesTemporaryDetailPreviewWidget`, `MoviesConnectionRecoveryWidget`, `MoviesFeedStatePanelWidget`.
  - **Zero `Widget _build...()` helper methods** anywhere.
- **Blur Budget Check:**
  - **Browse Grid:** Outer `AdaptiveExpandableDetailScaffold` pane (`Layer 1`) + `FloatingGlassDockWidget` (`Layer 2`) = **2 active `BackdropFilter` layers**. All `FullBleedMediaPosterCardWidget` items, library pills, search field, circular icon buttons, badges, progress bars, and `GlassPaginationFooterWidget` are strictly **zero-blur** (`enableBlur: false`).
  - **Modal / Compact Detail:** `GlassModalDialogWidget` (Filter Popup) and compact Detail Popup use `GlassSurfaceLevel.elevated` over a dimmed barrier (`<= 2` active blur layers in the same region).
  - **Reduced Transparency:** All surfaces inherit `context.isReducedTransparencyActive` via `GlassSurfaceWidget`, `GlassReadabilityScrimWidget`, and `GlassProgressBarWidget` to fall back cleanly to high-contrast opaque surfaces with full `context.openfinDockBottomInset` clearance.
- **New l10n Keys (EN + FR):**
  - **`feature_settings` (`app_en.arb` + `app_fr.arb`):**
    - `flagSectionMoviesFiltersTitle`, `flagSectionMoviesFiltersDescription`.
  - **`feature_movies` (`app_en.arb` + `app_fr.arb`):**
    - Top bar & library selector: `moviesHeaderTitle`, `moviesLibraryAllLabel`, `moviesFilterButtonTooltip`, `moviesSearchToggleTooltip`, `moviesSearchHint`, `moviesSearchClearTooltip`.
    - Filter Popup: `moviesFilterDialogTitle`, `moviesFilterCloseTooltip`, `moviesFilterSortSectionTitle`, `moviesFilterSortTitleAsc`, `moviesFilterSortTitleDesc`, `moviesFilterSortDateAddedDesc`, `moviesFilterSortDateAddedAsc`, `moviesFilterSortReleaseDateDesc`, `moviesFilterSortReleaseDateAsc`, `moviesFilterSortRatingDesc`, `moviesFilterSortRatingAsc`, `moviesFilterGenreSectionTitle`, `moviesFilterGenreAllOption`, `moviesFilterGenreLoading`, `moviesFilterGenreUnavailable`, `moviesFilterGenreRetryAction`, `moviesFilterWatchedSectionTitle`, `moviesFilterWatchedAll`, `moviesFilterWatchedUnwatched`, `moviesFilterWatchedPlayed`, `moviesFilterFavoritesOnlyTitle`, `moviesFilterFavoritesOnlySubtitle`, `moviesFilterResetAction`, `moviesFilterApplyAction`.
    - Poster cards & semantics: `moviesPosterWatchedBadge`, `moviesPosterResumeSemanticLabel` (`{percent}`), `moviesPosterRatingSemanticLabel` (`{rating}`).
    - Pagination footer: `moviesPaginationLoading`, `moviesPaginationError`, `moviesPaginationRetryAction`.
    - Detail preview: `moviesDetailCloseLabel`, `moviesDetailCloseTooltip`, `moviesDetailUnrated`, `moviesDetailNoOverview`, `moviesDetailStatusWatched`, `moviesDetailStatusInProgress` (`{percent}`), `moviesDetailRuntimeHoursMinutes` (`{hours}`, `{minutes}`), `moviesDetailRuntimeMinutesOnly` (`{minutes}`), `moviesDetailPreviewNotice`.
    - Recovery & empty states: `moviesUnconfiguredTitle`, `moviesUnconfiguredMessage`, `moviesOpenIntegrationsAction`, `moviesAuthExpiredTitle`, `moviesAuthExpiredMessage`, `moviesReauthenticateAction`, `moviesErrorTitle`, `moviesErrorOffline`, `moviesErrorTimeout`, `moviesErrorTls`, `moviesErrorUnexpected`, `moviesRetryAction`, `moviesEmptyLibraryTitle`, `moviesEmptyLibraryMessage`, `moviesRefreshAction`, `moviesEmptyMatchesTitle`, `moviesEmptyMatchesMessage`, `moviesClearFiltersAction`, `moviesClearSearchAction`.

---

## 6. Documentation Plan
- **Package READMEs to create/update:**
  - CREATE `packages/features/feature_movies/README.md` (role, public API, `module.movies` / `section.movies.filters`, `UiSlotIds.moviesDetail`, allowed dependencies, blur budget).
  - UPDATE `packages/openfin_core/README.md`, `packages/openfin_design_system/README.md`, `packages/openfin_connector_jellyfin/README.md`, `apps/openfin_mobile/README.md`.
- **Complex Logic Requiring Detailed Inline Comments:**
  - `MoviesNotifier`: generation-token stale-response cancellation across concurrent library/search/filter/genre fetches, cross-page item deduplication by movie `id`, live `section.movies.filters` OFF reset while keeping library & search active, and zero-network guard when `module.movies` is OFF.
  - `JellyfinMovieItemMapper`: Jellyfin tick-to-minute conversion (`600,000,000` ticks/min) and strict `0 < progress < 1` resume fraction derivation (suppressing resume bar when `isPlayed == true`).
  - `JellyfinImageUrlBuilder` & `JellyfinMovieQueryParametersBuilder`: reverse-proxy subpath preservation, Jellyfin `SortBy`/`Filters`/`GenreIds`/`StartIndex` parameter rules, and pagination `hasMore` calculation.

---

## 7. Targeted Test Plan
All tests follow `<tested_class_snake_case>_test.dart`, `<TestedClassName>Test` root group, `<method>_[<case>_]<expectedResult>` naming, and explicit `// Context:` + `// Expected result:` comments above every test.

- **Unit Tests:**
  - `packages/openfin_core/test/domain/models/jellyfin/jellyfin_movie_filter_criteria_test.dart`:
    - `activeFilterCount_defaults_returnsZero`
    - `activeFilterCount_combinedNonDefaultCriteria_countsEachCriterion`
    - `withoutGenre_clearsGenrePreservingOtherCriteria`
  - `packages/openfin_core/test/domain/requests/jellyfin/get_jellyfin_movies_request_test.dart`:
    - `toString_redactsAccessToken`
    - `hasValidPagination_nonPositiveValues_returnsFalse`
  - `packages/openfin_connector_jellyfin/test/data/mappers/jellyfin_image_url_builder_test.dart`:
    - `buildPrimaryPosterUrl_withReverseProxySubpathAndTag_buildsOptimizedHttpsUrl`
    - `buildPrimaryPosterUrl_missingTag_returnsNull`
  - `packages/openfin_connector_jellyfin/test/data/services/dio_jellyfin_movies_service_test.dart` (stubbed `HttpClientAdapter`, zero live network):
    - `getMovieLibraries_filtersOnlyMovieCollectionViews`
    - `getMovieGenres_scopedToLibrary_passesParentIdAndMapsGenres`
    - `getMovies_combinedSearchAndFilters_sendsExpectedQueryAndMapsPagination`
    - `getMovies_partialProgressAndPlayedItems_mapsWatchMetadataAccurately`
    - `getMovies_unauthorized401_returnsSessionExpiredResult`
    - `getMovies_forbidden403_returnsInsufficientPermissionsResult`
    - `getMovies_timeoutOrConnectionError_returnsOfflineResult`
    - `getMovies_invalidPaginationOrHttpUrl_returnsValidationError`
  - `packages/features/feature_movies/test/presentation/providers/movies_notifier_test.dart` (with `StubJellyfinMoviesService`):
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
    - `build_partialProgressFraction_rendersGlassProgressBar`
    - `build_zeroOrCompleteProgressFraction_omitsGlassProgressBar`
  - `packages/openfin_design_system/test/components/feedback/glass_pagination_footer_widget_test.dart`:
    - `build_loadingMore_rendersSpinnerAndLabel`
    - `build_errorMessage_rendersRetryActionAndInvokesCallback`
  - `packages/features/feature_movies/test/presentation/pages/movies_module_page_test.dart`:
    - `build_unconfiguredJellyfin_rendersRecoveryPanelWithIntegrationsCta`
    - `build_multipleLibraries_rendersScrollablePillSelectorStartingWithAll`
    - `build_singleLibrary_rendersDiscreteHeaderInsteadOfPillSelector`
    - `build_offlineInitialLoad_rendersOfflineCardWithRetry`
    - `build_authExpired401_rendersSessionExpiredPrompt`
    - `build_emptyLibraryVsZeroFilterMatches_rendersDistinctEmptyStatesWithClearActions`
    - `selectMovie_compactViewport_opensGlassPopupAndPreservesScrollOnDismiss`
    - `selectMovie_landscapeViewport_opensSplitDetailPaneAndClosesBackToFullWidth`
    - `toggleSectionMoviesFiltersOff_liveWhileDialogOpen_dismissesDialogAndHidesButton`
    - `build_frenchLocaleAndReducedTransparency_rendersLocalizedCopyWithoutBlur`
    - `detailSlot_throwingInjectedSection_isolatedByModuleErrorBoundary`

---

## 8. Execution Order
1. **Step 1 (`openfin_core`):** Add constants (`FeatureFlagIds.sectionMoviesFilters`, `UiSlotIds.moviesDetail`), Jellyfin movie models/enums/filter criteria, `BaseRequest`/`PaginatedRequest` subclasses, `JellyfinMoviesService`, `UnconfiguredJellyfinMoviesService`, barrel exports, and README update.
2. **Step 2 (`openfin_design_system`):** Extend `FullBleedMediaPosterCardWidget` with optional `progressFraction`, create `GlassFilterChipSelectorWidget`, `GlassPaginationFooterWidget`, and `FullBleedMediaPosterSkeletonGridWidget`, update barrel exports and README.
3. **Step 3 (`openfin_connector_jellyfin`):** Update `JellyfinApiPaths`, create DTOs, mappers (`JellyfinImageUrlBuilder`, `JellyfinMovieQueryParametersBuilder`, library/genre/movie mappers), `DioJellyfinMoviesService`, update barrel exports and README.
4. **Step 4 (`feature_movies` & `feature_settings`):** Register `packages/features/feature_movies` in root `pubspec.yaml`, scaffold `feature_movies` (manifest, EN+FR ARB + `gen-l10n`, providers/notifier, top control bar, filter dialog, poster grid, detail slot container + temporary preview, recovery/empty panels, root page, README), and add `section.movies.filters` labels to `feature_settings` (EN+FR ARB + `gen-l10n` + `FeatureFlagLabelResolver`).
5. **Step 5 (`apps/openfin_mobile`):** Add `feature_movies` dependency, replace placeholder Movies module in `MobileModuleCatalog`, wire providers in `OpenfinMobileBootstrap`, add `FeatureMoviesLocalizations.delegate` in `OpenfinMobileApp`, route `/movies` to `MoviesModulePage` in `openfinMobileRouterProvider`, and update README.
6. **Step 6 (Tests & Verification):** Run `melos bootstrap`, implement all targeted unit and widget tests, and verify `dart format --output=none --set-exit-if-changed .`, `melos run analyze`, `melos run test`, and `melos run verify:boundaries`.

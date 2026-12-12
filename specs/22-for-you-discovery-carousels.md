# Implementation Plan — Enrich For You Tab with Injectable Discovery Carousels, Wishlist & Personalized Recommendations (#22)

## 1. Architectural Impact & Dependencies
- **Packages Created / Modified:**
  - **Modified:**
    - `packages/openfin_core` (7 new `FeatureFlagIds`, `SeerrMediaDetail.isOnUserWatchlist`, 6 new Seerr `BaseRequest`/`PaginatedRequest` contracts, expanded `SeerrCatalogueService` & `UnconfiguredSeerrCatalogueService`, decoupled `JellyfinRecommendationSeed` model + `GetJellyfinRecommendationSeedsRequest` + `JellyfinRecommendationSeedService` + `UnconfiguredJellyfinRecommendationSeedService`).
    - `packages/openfin_design_system` (`MediaCarouselItemData.backdropImageUrl`, `MediaCarouselContract.scrollStorageId`, `MediaSpotlightBackdropCardWidget` 16:9 backdrop rendering with poster fallback, `ClassicPosterRailCarouselWidget` & `SpotlightBackdropCarouselWidget` scroll-offset preservation via `PageStorageKey` + pagination reset on refresh, and new reusable `GlassInlineErrorCardWidget`).
    - `packages/openfin_connector_seerr` (new `SeerrApiPaths`, watchlist & user-request DTOs, `SeerrMediaMetadataHydrator` for Seerr's minimal request/watchlist payloads, `onUserWatchlist` parsing in `SeerrMediaDetailDto`, and 6 new methods on `DioSeerrCatalogueService`).
    - `packages/openfin_connector_jellyfin` (`JellyfinRecommendationSeedDto`, `JellyfinRecommendationSeedMapper`, and `DioJellyfinRecommendationSeedService`).
    - `packages/features/feature_catalogue` (all 8 Level-2 `OpenfinSectionDescriptor` + `FeatureFlagDefinition` entries in `CatalogueModuleManifest`, independent per-rail Riverpod state/notifiers, reusable `CatalogueForYouCarouselSectionWidget`, updated `CatalogueForYouHubWidget`, Media Detail Wishlist toggle + live sync, `ComponentSlotIds.mediaCarousel` hot-swap bridge, EN + FR localization).
    - `packages/features/feature_settings` (EN + FR titles/descriptions and `FeatureFlagLabelResolver` mappings for all 7 new `section.catalogue.*` flags).
    - `apps/openfin_mobile` (`OpenfinMobileBootstrap` composition-root DI wiring for `DioJellyfinRecommendationSeedService`, `catalogueJellyfinSeedResolverProvider`, `catalogueActiveCarouselVariantProvider`, `catalogueResetCarouselVariantCallbackProvider`, expanded `catalogueFeatureFlagsProvider`, and `userId` fallback from persisted `SeerrSessionCredentials`).
  - **Created:** None (zero new packages).
- **Dependency Graph Check:** Confirmed **100% compliant** with `.agents/rules/architecture.md`:
  - Zero `pubspec.yaml` dependency additions required across any package.
  - `openfin_core` remains pure Dart with zero internal Openfin dependencies.
  - `openfin_design_system` remains Flutter/UI-only with zero `openfin_core` business model imports.
  - `feature_catalogue` depends only on `openfin_core` and `openfin_design_system` — **zero** imports of `openfin_connector_seerr`, `openfin_connector_jellyfin`, `feature_library`, or `feature_settings`. Cross-integration Jellyfin seed fetching and `ComponentSlotIds.mediaCarousel` resolution are bridged strictly at the composition root (`apps/openfin_mobile`).
  - All cross-package imports remain strictly barrel-only (`package:<pkg>/<pkg>.dart`).
- **ADR Required:** No (extends established `BaseRequest`/`BaseResult`, `ComponentSlotIds.mediaCarousel`, and composition-root Jellyfin bridge patterns without altering package boundaries, third-party dependencies, navigation, or state management).

### Seerr REST API Nuances Explicitly Addressed
1. **`GET api/v1/user/{userId}/requests?take={pageSize}&skip={skip}`** (strictly user-scoped even for Seerr admins):
   - Seerr's `MediaRequest` entity returns `pageInfo` + `results[]` where each entry's nested `media` object contains `tmdbId`, `mediaType`, and `status`, and **typically omits `title`, `posterPath`, and `backdropPath`**.
   - **Design:** `DioSeerrCatalogueService.getUserRequests` parses `pageInfo` and `results[]`, deduplicates by `(mediaType, tmdbId)` preserving newest-first order (collapsing multi-season requests for the same series), and invokes `SeerrMediaMetadataHydrator` (bounded parallel batches of 4 via `GET api/v1/movie/{tmdbId}` or `GET api/v1/tv/{tmdbId}` with `language={languageCode}`) whenever `title` or `posterPath` is missing. Individual `404` hydration errors are skipped gracefully rather than failing the rail. Availability status prefers `media.status` (`2`–`5`) and falls back to `request.status` (`1` → `pending`, `2` → `requested`) when `media.status` is unknown.
2. **`GET api/v1/user/{userId}/watchlist?page={page}`**:
   - Returns `{ page, totalPages, totalResults, results: [{ tmdbId, mediaType, title, posterPath?, backdropPath?, mediaInfo? }] }`. Because some Seerr/Jellyseerr builds omit `posterPath`/`backdropPath`/`mediaInfo` on watchlist rows, `DioSeerrCatalogueService.getUserWatchlist` runs the same `SeerrMediaMetadataHydrator` on any item missing `posterPath` or `backdropPath`, ensuring crisp `2:3` posters, `16:9` backdrops, and live availability badges across all Seerr builds.
3. **`POST api/v1/watchlist` & `DELETE api/v1/watchlist/{tmdbId}` + `onUserWatchlist`:**
   - `POST api/v1/watchlist` sends `{ "tmdbId": <int>, "mediaType": "movie"|"tv", "title": "<string>" }`.
   - `DELETE api/v1/watchlist/{tmdbId}` removes the item from the signed-in user's watchlist.
   - `SeerrMediaDetailDto` parses optional `onUserWatchlist` into `SeerrMediaDetail.isOnUserWatchlist`; `CatalogueMediaDetailNotifier` additionally cross-checks the loaded `My Wishlist` rail state so membership stays accurate even on Seerr builds that omit `onUserWatchlist` on detail responses.
4. **Startup `userId` Hydration Guard:**
   - `OpenfinMobileBootstrap` currently derives `CatalogueSeerrSessionState.userId` only from `connectionState.userProfile?.userId`. Updating this to `int.tryParse(connectionState.userProfile?.userId ?? credentials?.userId ?? '')` ensures user-scoped endpoints (`My Wishlist`, `My Recent Requests`) work immediately after vault hydration even before `auth/me` profile revalidation completes.

---

## 2. Core Contracts (Requests & Results)

### Requests (`BaseRequest` / `PaginatedRequest` subclasses in `packages/openfin_core`)
- **`GetSeerrUpcomingMediaRequest`** (`packages/openfin_core/lib/src/domain/requests/seerr/get_seerr_upcoming_media_request.dart`, extends `PaginatedRequest`):
  - Fields: `serverUrl` (`String`), `sessionCredential` (`String`, redacted in `toString()`), `mediaType` (`SeerrMediaType`), `languageCode` (`String`), `page` (default `1`), `pageSize` (default `20`).
  - Validation: HTTPS URL + non-empty `sessionCredential` + positive `page`/`pageSize`.
- **`GetSeerrRecommendationsRequest`** (`packages/openfin_core/lib/src/domain/requests/seerr/get_seerr_recommendations_request.dart`, extends `PaginatedRequest`):
  - Fields: `serverUrl` (`String`), `sessionCredential` (`String`, redacted), `mediaType` (`SeerrMediaType`), `tmdbId` (`int`), `languageCode` (`String`), `page` (default `1`), `pageSize` (default `20`).
  - Validation: HTTPS URL + non-empty `sessionCredential` + `tmdbId > 0`.
- **`GetSeerrUserWatchlistRequest`** (`packages/openfin_core/lib/src/domain/requests/seerr/get_seerr_user_watchlist_request.dart`, extends `PaginatedRequest`):
  - Fields: `serverUrl` (`String`), `sessionCredential` (`String`, redacted), `userId` (`int`), `languageCode` (`String`), `page` (default `1`), `pageSize` (default `20`).
  - Validation: HTTPS URL + non-empty `sessionCredential` + `userId > 0`.
- **`GetSeerrUserRequestsRequest`** (`packages/openfin_core/lib/src/domain/requests/seerr/get_seerr_user_requests_request.dart`, extends `PaginatedRequest`):
  - Fields: `serverUrl` (`String`), `sessionCredential` (`String`, redacted), `userId` (`int`), `languageCode` (`String`), `page` (default `1`), `pageSize` (default `20`).
  - Validation: HTTPS URL + non-empty `sessionCredential` + `userId > 0`.
- **`AddSeerrWatchlistItemRequest`** (`packages/openfin_core/lib/src/domain/requests/seerr/add_seerr_watchlist_item_request.dart`, extends `BaseRequest` with `ResultActionType.create`):
  - Fields: `serverUrl` (`String`), `sessionCredential` (`String`, redacted), `tmdbId` (`int`), `mediaType` (`SeerrMediaType`), `title` (`String`).
  - Validation: HTTPS URL + non-empty `sessionCredential` + `tmdbId > 0` + non-empty `title`.
- **`RemoveSeerrWatchlistItemRequest`** (`packages/openfin_core/lib/src/domain/requests/seerr/remove_seerr_watchlist_item_request.dart`, extends `BaseRequest` with `ResultActionType.delete`):
  - Fields: `serverUrl` (`String`), `sessionCredential` (`String`, redacted), `tmdbId` (`int`), `mediaType` (`SeerrMediaType`).
  - Validation: HTTPS URL + non-empty `sessionCredential` + `tmdbId > 0`.
- **`GetJellyfinRecommendationSeedsRequest`** (`packages/openfin_core/lib/src/domain/requests/jellyfin/get_jellyfin_recommendation_seeds_request.dart`, extends `BaseRequest` with `ResultActionType.fetch`):
  - Fields: `serverUrl` (`String`), `userId` (`String`), `deviceId` (`String`), `accessToken` (`String`, redacted in `toString()`), `limit` (`int`, default `8`).
  - Validation: HTTPS URL + non-empty `userId`/`deviceId`/`accessToken` + `limit > 0`.

### Service Contracts & Results (`BaseResult` / `ActionResult` / `CollectionResult<T>`)
- **`SeerrCatalogueService`** (modified in `openfin_core`):
  - `getUpcomingMedia(GetSeerrUpcomingMediaRequest request)` → `Future<CollectionResult<SeerrCatalogueItem>>`
  - `getRecommendations(GetSeerrRecommendationsRequest request)` → `Future<CollectionResult<SeerrCatalogueItem>>`
  - `getUserWatchlist(GetSeerrUserWatchlistRequest request)` → `Future<CollectionResult<SeerrCatalogueItem>>`
  - `getUserRequests(GetSeerrUserRequestsRequest request)` → `Future<CollectionResult<SeerrCatalogueItem>>`
  - `addToWatchlist(AddSeerrWatchlistItemRequest request)` → `Future<ActionResult>`
  - `removeFromWatchlist(RemoveSeerrWatchlistItemRequest request)` → `Future<ActionResult>`
  - *(Popular Movies & Popular Series reuse existing `discoverMedia(DiscoverSeerrCatalogueRequest)` with `SeerrCatalogueFilterCriteria.defaults`.)*
- **`JellyfinRecommendationSeedService`** (new in `openfin_core`):
  - `getRecommendationSeeds(GetJellyfinRecommendationSeedsRequest request)` → `Future<CollectionResult<JellyfinRecommendationSeed>>`

---

## 3. Exact File & Class Inventory (1 Class Per File)

| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/constants/feature_flag_ids.dart` | `FeatureFlagIds` | Add 7 `section.catalogue.*` flag ID constants |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/seerr/seerr_media_detail.dart` | `SeerrMediaDetail` | Add `isOnUserWatchlist` boolean field |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/jellyfin/jellyfin_recommendation_seed.dart` | `JellyfinRecommendationSeed` | Immutable Jellyfin watch-history/favorite seed (`tmdbId`, `mediaType`, `title`, `jellyfinItemId`, `isFavorite`) |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/seerr/get_seerr_upcoming_media_request.dart` | `GetSeerrUpcomingMediaRequest` | Paginated request for upcoming movies/TV |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/seerr/get_seerr_recommendations_request.dart` | `GetSeerrRecommendationsRequest` | Paginated request for TMDB-seeded recommendations |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/seerr/get_seerr_user_watchlist_request.dart` | `GetSeerrUserWatchlistRequest` | Paginated request for authenticated user's Seerr watchlist |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/seerr/get_seerr_user_requests_request.dart` | `GetSeerrUserRequestsRequest` | Paginated request strictly scoped to signed-in user's Seerr requests |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/seerr/add_seerr_watchlist_item_request.dart` | `AddSeerrWatchlistItemRequest` | Typed request for `POST api/v1/watchlist` |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/seerr/remove_seerr_watchlist_item_request.dart` | `RemoveSeerrWatchlistItemRequest` | Typed request for `DELETE api/v1/watchlist/{tmdbId}` |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/jellyfin/get_jellyfin_recommendation_seeds_request.dart` | `GetJellyfinRecommendationSeedsRequest` | Typed request for Jellyfin played/favorite recommendation seeds |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/services/seerr/seerr_catalogue_service.dart` | `SeerrCatalogueService` | Add upcoming, recommendations, watchlist, user requests, and watchlist mutations |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/services/jellyfin/jellyfin_recommendation_seed_service.dart` | `JellyfinRecommendationSeedService` | Decoupled contract for Jellyfin recommendation seeds |
| MODIFY | `openfin_core/data` | `packages/openfin_core/lib/src/data/services/seerr/unconfigured_seerr_catalogue_service.dart` | `UnconfiguredSeerrCatalogueService` | Implement unconfigured failure fallbacks for all 6 new Seerr methods |
| CREATE | `openfin_core/data` | `packages/openfin_core/lib/src/data/services/jellyfin/unconfigured_jellyfin_recommendation_seed_service.dart` | `UnconfiguredJellyfinRecommendationSeedService` | Safe fallback returning `jellyfinConnectorNotConfigured` |
| MODIFY | `openfin_core` | `packages/openfin_core/lib/openfin_core.dart` | *(barrel)* | Export all new models, requests, service interface, and unconfigured fallback |
| MODIFY | `openfin_design_system/components` | `packages/openfin_design_system/lib/src/components/media/media_carousel_item_data.dart` | `MediaCarouselItemData` | Add optional `backdropImageUrl` + `effectiveBackdropImageUrl` getter |
| MODIFY | `openfin_design_system/components` | `packages/openfin_design_system/lib/src/components/media/media_spotlight_backdrop_card_widget.dart` | `MediaSpotlightBackdropCardWidget` | Use `item.effectiveBackdropImageUrl` for `16:9` backdrops with poster fallback |
| MODIFY | `openfin_design_system/components` | `packages/openfin_design_system/lib/src/components/media/media_carousel_contract.dart` | `MediaCarouselContract` | Add optional `scrollStorageId` for horizontal offset preservation |
| MODIFY | `openfin_design_system/components` | `packages/openfin_design_system/lib/src/components/media/classic_poster_rail_carousel_widget.dart` | `ClassicPosterRailCarouselWidget` | Wire `PageStorageKey` from `scrollStorageId` & reset end-reached guard on refresh |
| MODIFY | `openfin_design_system/components` | `packages/openfin_design_system/lib/src/components/media/spotlight_backdrop_carousel_widget.dart` | `SpotlightBackdropCarouselWidget` | Wire `PageStorageKey` from `scrollStorageId` & reset end-reached guard on refresh |
| CREATE | `openfin_design_system/components` | `packages/openfin_design_system/lib/src/components/feedback/glass_inline_error_card_widget.dart` | `GlassInlineErrorCardWidget` | Reusable zero-blur compact Glass inline error card with Retry + optional secondary CTA |
| MODIFY | `openfin_design_system` | `packages/openfin_design_system/lib/openfin_design_system.dart` | *(barrel)* | Export `GlassInlineErrorCardWidget` |
| MODIFY | `openfin_connector_seerr/data` | `packages/openfin_connector_seerr/lib/src/data/client/seerr_api_paths.dart` | `SeerrApiPaths` | Add upcoming, recommendations, user watchlist, watchlist CRUD, and user requests paths |
| CREATE | `openfin_connector_seerr/data` | `packages/openfin_connector_seerr/lib/src/data/dtos/seerr_watchlist_item_dto.dart` | `SeerrWatchlistItemDto` | Parses a single Seerr watchlist row |
| CREATE | `openfin_connector_seerr/data` | `packages/openfin_connector_seerr/lib/src/data/dtos/seerr_watchlist_response_dto.dart` | `SeerrWatchlistResponseDto` | Parses paginated `GET api/v1/user/{id}/watchlist` envelope |
| CREATE | `openfin_connector_seerr/data` | `packages/openfin_connector_seerr/lib/src/data/dtos/seerr_user_request_entry_dto.dart` | `SeerrUserRequestEntryDto` | Parses a single `MediaRequest` row + nested `media` metadata |
| CREATE | `openfin_connector_seerr/data` | `packages/openfin_connector_seerr/lib/src/data/dtos/seerr_user_requests_response_dto.dart` | `SeerrUserRequestsResponseDto` | Parses `pageInfo` + `results[]` from `GET api/v1/user/{id}/requests` |
| CREATE | `openfin_connector_seerr/data` | `packages/openfin_connector_seerr/lib/src/data/client/seerr_media_metadata_hydrator.dart` | `SeerrMediaMetadataHydrator` | Bounded-concurrency (`4`) metadata hydrator for minimal request/watchlist payloads |
| MODIFY | `openfin_connector_seerr/data` | `packages/openfin_connector_seerr/lib/src/data/dtos/seerr_media_detail_dto.dart` | `SeerrMediaDetailDto` | Parse optional `onUserWatchlist` boolean |
| MODIFY | `openfin_connector_seerr/data` | `packages/openfin_connector_seerr/lib/src/data/mappers/seerr_media_detail_mapper.dart` | `SeerrMediaDetailMapper` | Map `onUserWatchlist` → `SeerrMediaDetail.isOnUserWatchlist` |
| MODIFY | `openfin_connector_seerr/data` | `packages/openfin_connector_seerr/lib/src/data/services/dio_seerr_catalogue_service.dart` | `DioSeerrCatalogueService` | Implement upcoming, recommendations, watchlist, user requests, add/remove watchlist |
| CREATE | `openfin_connector_jellyfin/data` | `packages/openfin_connector_jellyfin/lib/src/data/dtos/jellyfin_recommendation_seed_dto.dart` | `JellyfinRecommendationSeedDto` | Parses Jellyfin item `Id`, `Name`, `Type`, `ProviderIds.Tmdb`, `UserData.IsFavorite` |
| CREATE | `openfin_connector_jellyfin/data` | `packages/openfin_connector_jellyfin/lib/src/data/mappers/jellyfin_recommendation_seed_mapper.dart` | `JellyfinRecommendationSeedMapper` | Validates positive TMDB IDs, maps Movie/Series, deduplicates seeds |
| CREATE | `openfin_connector_jellyfin/data` | `packages/openfin_connector_jellyfin/lib/src/data/services/dio_jellyfin_recommendation_seed_service.dart` | `DioJellyfinRecommendationSeedService` | Queries recent played (`Filters=IsPlayed`, `SortBy=DatePlayed`) with favorites fallback (`Filters=IsFavorite`) |
| MODIFY | `openfin_connector_jellyfin` | `packages/openfin_connector_jellyfin/lib/openfin_connector_jellyfin.dart` | *(barrel)* | Export `DioJellyfinRecommendationSeedService` |
| CREATE | `feature_catalogue/domain` | `packages/features/feature_catalogue/lib/src/domain/catalogue_for_you_rail_id.dart` | `CatalogueForYouRailId` | Typed enum of all 8 `For You` discovery rails |
| CREATE | `feature_catalogue/domain` | `packages/features/feature_catalogue/lib/src/domain/catalogue_recommendation_seed_source.dart` | `CatalogueRecommendationSeedSource` | Enum distinguishing `jellyfin` vs `seerrRequest` recommendation seed origin |
| CREATE | `feature_catalogue/domain` | `packages/features/feature_catalogue/lib/src/domain/catalogue_feature_flags_state.dart` | `CatalogueFeatureFlagsState` | Immutable flags snapshot holding module, filters, cross-link, and all 8 `For You` section flags |
| MODIFY | `feature_catalogue/module` | `packages/features/feature_catalogue/lib/src/module/catalogue_module_manifest.dart` | `CatalogueModuleManifest` | Register all 8 `section.catalogue.*` flags & `OpenfinSectionDescriptor` entries in deterministic priority order (`10..80`) |
| MODIFY | `feature_catalogue/presentation` | `packages/features/feature_catalogue/lib/src/presentation/providers/catalogue_feature_flags_provider.dart` | `catalogueFeatureFlagsProvider` | Expose `CatalogueFeatureFlagsState` |
| CREATE | `feature_catalogue/presentation` | `packages/features/feature_catalogue/lib/src/presentation/providers/catalogue_active_carousel_variant_provider.dart` | `catalogueActiveCarouselVariantProvider` | Bridges active `ComponentSlotIds.mediaCarousel` variant into `feature_catalogue` |
| CREATE | `feature_catalogue/presentation` | `packages/features/feature_catalogue/lib/src/presentation/providers/catalogue_reset_carousel_variant_callback_provider.dart` | `catalogueResetCarouselVariantCallbackProvider` | Bridges one-tap Reset to Default Variant callback for `ComponentSlotIds.mediaCarousel` |
| CREATE | `feature_catalogue/presentation` | `packages/features/feature_catalogue/lib/src/presentation/providers/catalogue_jellyfin_seed_resolver_provider.dart` | `catalogueJellyfinSeedResolverProvider` | Decoupled `CatalogueJellyfinSeedResolver` bridge (null when Jellyfin unconfigured) |
| CREATE | `feature_catalogue/presentation` | `packages/features/feature_catalogue/lib/src/presentation/providers/for_you/catalogue_for_you_rail_state.dart` | `CatalogueForYouRailState` | Immutable per-rail state (items, pagination, loading, error, auth-expired, recommendation seed metadata) |
| CREATE | `feature_catalogue/presentation` | `packages/features/feature_catalogue/lib/src/presentation/providers/for_you/catalogue_for_you_rail_notifier.dart` | `CatalogueForYouRailNotifier` | Family notifier (`catalogueForYouRailProvider`) managing independent fetch, pagination, multi-seed recommendation fallback, live flag gating, and live watchlist mutations |
| MODIFY | `feature_catalogue/presentation` | `packages/features/feature_catalogue/lib/src/presentation/providers/catalogue_notifier.dart` | `CatalogueNotifier` | Stop fetching Trending inside `CatalogueNotifier` on `For You` (delegated to `CatalogueForYouRailNotifier`); preserve cross-media search on `For You` |
| MODIFY | `feature_catalogue/presentation` | `packages/features/feature_catalogue/lib/src/presentation/providers/catalogue_media_detail_view_state.dart` | `CatalogueMediaDetailViewState` | Add `isOnWatchlist` and `isTogglingWatchlist` |
| MODIFY | `feature_catalogue/presentation` | `packages/features/feature_catalogue/lib/src/presentation/providers/catalogue_media_detail_notifier.dart` | `CatalogueMediaDetailNotifier` | Add `toggleWatchlist()` with revert-on-error and live sync into `catalogueForYouRailProvider(CatalogueForYouRailId.watchlist)` |
| CREATE | `feature_catalogue/presentation` | `packages/features/feature_catalogue/lib/src/presentation/widgets/sections/catalogue_media_carousel_item_mapper.dart` | `CatalogueMediaCarouselItemMapper` | Maps `SeerrCatalogueItem` → `MediaCarouselItemData` (`posterUrl`, `backdropUrl`, localized availability badge) |
| CREATE | `feature_catalogue/presentation` | `packages/features/feature_catalogue/lib/src/presentation/widgets/sections/catalogue_for_you_carousel_section_widget.dart` | `CatalogueForYouCarouselSectionWidget` | Reusable section widget for all 8 rails wrapping `ComponentVariantHostWidget` (`ClassicPosterRailCarouselWidget` ↔ `SpotlightBackdropCarouselWidget`), empty-hide, and `GlassInlineErrorCardWidget` |
| MODIFY | `feature_catalogue/presentation` | `packages/features/feature_catalogue/lib/src/presentation/widgets/sections/catalogue_for_you_hub_widget.dart` | `CatalogueForYouHubWidget` | Host all 8 enabled sections in `GlassSlotHostWidget`, parallel `RefreshIndicator`, `PageStorageKey` vertical scroll preservation, and all-flags-disabled empty-hub Glass card |
| MODIFY | `feature_catalogue/presentation` | `packages/features/feature_catalogue/lib/src/presentation/pages/catalogue_module_page.dart` | `CatalogueModulePage` | Pass `onSwitchTab: notifier.selectTab` & `flags` into `CatalogueForYouHubWidget`; use dedicated `_forYouScrollController` so vertical hub scroll position is preserved across tab/detail switches |
| MODIFY | `feature_catalogue/presentation` | `packages/features/feature_catalogue/lib/src/presentation/widgets/detail/catalogue_media_detail_contract_mapper.dart` | `CatalogueMediaDetailContractMapper` | Add Wishlist toggle (`MediaDetailSecondaryActionData`) to Media Detail action bar |
| MODIFY | `feature_catalogue/presentation` | `packages/features/feature_catalogue/lib/src/presentation/widgets/detail/catalogue_media_detail_container_widget.dart` | `CatalogueMediaDetailContainerWidget` | Wire `onToggleWatchlist` and localized watchlist added/removed feedback banners |
| MODIFY | `feature_catalogue/l10n` | `packages/features/feature_catalogue/lib/src/l10n/app_en.arb` & `app_fr.arb` (+ generated) | `FeatureCatalogueLocalizations` | Add EN + FR rail titles, parameterized recommendation headers, See All, Processing badge, Wishlist controls/feedback, and inline error/empty-hub strings |
| MODIFY | `feature_catalogue` | `packages/features/feature_catalogue/lib/feature_catalogue.dart` | *(barrel)* | Export `CatalogueFeatureFlagsState`, `CatalogueForYouRailId`, `CatalogueRecommendationSeedSource`, `catalogueActiveCarouselVariantProvider`, `catalogueResetCarouselVariantCallbackProvider`, `catalogueJellyfinSeedResolverProvider`, `CatalogueForYouRailState`, `catalogueForYouRailProvider` |
| MODIFY | `feature_settings/l10n` | `packages/features/feature_settings/lib/src/l10n/app_en.arb` & `app_fr.arb` (+ generated) | `FeatureSettingsLocalizations` | Add EN + FR titles & descriptions for all 7 new `section.catalogue.*` flags |
| MODIFY | `feature_settings/l10n` | `packages/features/feature_settings/lib/src/l10n/feature_flag_label_resolver.dart` | `FeatureFlagLabelResolver` | Map all 7 new `section.catalogue.*` title & description keys |
| MODIFY | `apps/openfin_mobile` | `apps/openfin_mobile/lib/src/app/openfin_mobile_bootstrap.dart` | `OpenfinMobileBootstrap` | Wire `DioJellyfinRecommendationSeedService`, `catalogueJellyfinSeedResolverProvider`, `catalogueActiveCarouselVariantProvider`, `catalogueResetCarouselVariantCallbackProvider`, all 8 `section.catalogue.*` flags, and `userId` credential fallback |

*(Note: `catalogue_trending_section_widget.dart` can be retired/removed once replaced by `CatalogueForYouCarouselSectionWidget` if no external tests reference it directly; verify test imports before deletion.)*

---

## 4. Plugins, Feature Flags & UI Slots
- **Registered Flags (all `scope: FeatureFlagScope.section`, `lifecycle: FeatureFlagLifecycle.permanent`, `defaultEnabled: true`, `dependsOnFlags: [FeatureFlagIds.moduleCatalogue]`):**
  1. `FeatureFlagIds.sectionCatalogueTrending` (`section.catalogue.trending`) → `catalogue.section.trending` (priority `10`)
  2. `FeatureFlagIds.sectionCatalogueRecommendations` (`section.catalogue.recommendations`) → `catalogue.section.recommendations` (priority `20`)
  3. `FeatureFlagIds.sectionCatalogueWatchlist` (`section.catalogue.watchlist`) → `catalogue.section.watchlist` (priority `30`)
  4. `FeatureFlagIds.sectionCatalogueRecentRequests` (`section.catalogue.recent_requests`) → `catalogue.section.recent_requests` (priority `40`)
  5. `FeatureFlagIds.sectionCataloguePopularMovies` (`section.catalogue.popular_movies`) → `catalogue.section.popular_movies` (priority `50`)
  6. `FeatureFlagIds.sectionCataloguePopularSeries` (`section.catalogue.popular_series`) → `catalogue.section.popular_series` (priority `60`)
  7. `FeatureFlagIds.sectionCatalogueUpcomingMovies` (`section.catalogue.upcoming_movies`) → `catalogue.section.upcoming_movies` (priority `70`)
  8. `FeatureFlagIds.sectionCatalogueUpcomingSeries` (`section.catalogue.upcoming_series`) → `catalogue.section.upcoming_series` (priority `80`)
- **UI Slots Used / Exposed:**
  - `UiSlotIds.catalogueForYouSections` hosted via `GlassSlotHostWidget(spacing: 0)` inside `CatalogueForYouHubWidget`. Each non-empty `CatalogueForYouCarouselSectionWidget` contributes its own bottom spacing (`OpenfinSpacing.medium`) so cleanly hidden empty rails occupy `0dp`.
  - `ComponentSlotIds.mediaCarousel` hosted via `ComponentVariantHostWidget` inside `CatalogueForYouCarouselSectionWidget` — hot-swaps live between `ClassicPosterRailCarouselWidget` (`2:3`) and `SpotlightBackdropCarouselWidget` (`16:9`) with **zero network reload** (state lives in `catalogueForYouRailProvider`, independent of the active variant provider).
- **Error Boundary & Offline Handling:**
  - Every rail is doubly isolated: `GlassSlotHostWidget` wraps each section in `ModuleErrorBoundaryWidget`, and `ComponentVariantHostWidget` wraps the active carousel variant with one-tap **Reset to Default Variant** recovery on non-default crashes.
  - Network/timeout/5xx errors in a single rail render `GlassInlineErrorCardWidget` with a localized **Retry** button while sibling rails continue operating normally.
  - `401`/`403` auth errors render `GlassInlineErrorCardWidget` with a localized **Open Settings** CTA to **Settings → Integrations**.
  - When Seerr is unconfigured, `CatalogueModulePage` renders `CatalogueConnectionRecoveryWidget` and triggers zero network calls.
  - When Jellyfin is unconfigured or offline, `catalogueJellyfinSeedResolverProvider` returns `null` (or fails silently inside `CatalogueForYouRailNotifier`), seamlessly falling back to Seerr request seeds with zero Jellyfin error surfaced.
  - When a rail flag is toggled OFF, `CatalogueForYouRailNotifier` immediately resets to idle and triggers zero network calls; disabling all 8 flags displays the localized empty-hub `GlassEmptyStateWidget` with CTA to **Settings → Modules & Feature Flags**.

---

## 5. Glass Design System, Reusable Components & Localization (EN + FR)
- **Design System Primitives Reused:**
  - `ClassicPosterRailCarouselWidget`, `SpotlightBackdropCarouselWidget`, `MediaCarouselContract`, `MediaCarouselItemData`, `ComponentVariantHostWidget`, `GlassSlotHostWidget`, `ModuleErrorBoundaryWidget`, `GlassEmptyStateWidget`, `GlassNoticeBannerWidget`, `GlassActionButtonWidget`, `GlassSurfaceWidget`, `MediaDetailActionBarWidget`, `MediaDetailSecondaryActionData`, `AdaptiveExpandableDetailScaffold`, `OpenfinSpacing`, `OpenfinRadius`, `GlassStatusTone`.
- **New Reusable Widgets Extracted (`>= 3` or Non-Unique Vocation):**
  - **In `packages/openfin_design_system`:**
    - `GlassInlineErrorCardWidget` (`components/feedback/glass_inline_error_card_widget.dart`) — domain-agnostic, zero-blur Glass inline error card with title, message, tone-tinted icon, **Retry** button, and optional secondary CTA. Reused by all 8 `For You` rails and available to `feature_library` / future modules.
  - **In `packages/features/feature_catalogue/lib/src/presentation/widgets/sections/`:**
    - `CatalogueForYouCarouselSectionWidget` — single parameterized `ConsumerWidget` powering all 8 `For You` rails (zero `Widget _build...()` helper methods, zero duplicated rail boilerplate).
- **Blur Budget Check:**
  - `BackdropFilter` active layer count stays strictly **`<= 2`** (Layer 1: outer `AdaptiveExpandableDetailScaffold` Glass pane extending full-bleed behind the dock; Layer 2: `FloatingGlassDockWidget`).
  - All carousel cards (`MediaPosterCardWidget`, `MediaSpotlightBackdropCardWidget`), skeletons, and `GlassInlineErrorCardWidget` use `GlassSurfaceWidget(enableBlur: false)`.
  - Scrollable `For You` hub applies `context.openfinDockBottomInset` to bottom scroll padding so the final rail and empty-hub CTA clear the Floating Bottom Glass Dock in both normal and Reduced Transparency modes.
- **New l10n Keys (EN + FR):**
  - **`feature_catalogue` (`app_en.arb` / `app_fr.arb`):**
    - `catalogueForYouTrendingTitle`: *"Trending Now"* / *"Tendances"*
    - `catalogueForYouRecommendedWatchedTitle(title)`: *"Because you watched {title}"* / *"Parce que vous avez regardé {title}"*
    - `catalogueForYouRecommendedRequestedTitle(title)`: *"Because you requested {title}"* / *"Parce que vous avez demandé {title}"*
    - `catalogueForYouWatchlistTitle`: *"My Wishlist"* / *"Ma liste d'envies"*
    - `catalogueForYouRecentRequestsTitle`: *"My Recent Requests"* / *"Mes demandes récentes"*
    - `catalogueForYouPopularMoviesTitle`: *"Popular Movies"* / *"Films populaires"*
    - `catalogueForYouPopularSeriesTitle`: *"Popular Series"* / *"Séries populaires"*
    - `catalogueForYouUpcomingMoviesTitle`: *"Upcoming Movies"* / *"Films à venir"*
    - `catalogueForYouUpcomingSeriesTitle`: *"Upcoming Series"* / *"Séries à venir"*
    - `catalogueForYouSeeAllAction`: *"See All"* / *"Voir tout"*
    - `catalogueForYouRailErrorMessage`: *"Could not load this section right now."* / *"Impossible de charger cette section pour le moment."*
    - `catalogueForYouRailAuthExpiredMessage`: *"Your Seerr session expired. Reconnect in Settings → Integrations."* / *"Votre session Seerr a expiré. Reconnectez-vous dans Paramètres → Intégrations."*
    - `catalogueForYouOpenSettingsAction`: *"Open Settings"* / *"Ouvrir les paramètres"*
    - `catalogueForYouEmptyMessage` *(update)*: *"Enable one or more For You sections in Settings → Modules & Feature Flags, or browse Movies and Series."* / *"Activez une ou plusieurs sections Pour vous dans Paramètres → Modules et drapeaux, ou parcourez Films et Séries."*
    - `catalogueStatusProcessing`: *"Processing"* / *"En cours"* *(and `catalogueStatusPartiallyAvailable`: *"Partially Available"* / *"Partiellement disponible"*)*
    - `catalogueDetailTooltipAddToWishlist`: *"Add to Wishlist"* / *"Ajouter à ma liste d'envies"*
    - `catalogueDetailTooltipRemoveFromWishlist`: *"Remove from Wishlist"* / *"Retirer de ma liste d'envies"*
    - `catalogueDetailWishlistAddedSuccess`: *"Added to your Seerr wishlist."* / *"Ajouté à votre liste d'envies Seerr."*
    - `catalogueDetailWishlistRemovedSuccess`: *"Removed from your Seerr wishlist."* / *"Retiré de votre liste d'envies Seerr."*
    - `catalogueDetailWishlistError`: *"Could not update your Seerr wishlist. Please try again."* / *"Impossible de mettre à jour votre liste d'envies Seerr. Veuillez réessayer."*
    - `catalogueForYouResetCarouselVariantAction`: *"Reset Carousel Style"* / *"Réinitialiser le style de carrousel"*
  - **`feature_settings` (`app_en.arb` / `app_fr.arb`):**
    - `flagSectionCatalogueRecommendationsTitle` / `Description`
    - `flagSectionCatalogueWatchlistTitle` / `Description`
    - `flagSectionCatalogueRecentRequestsTitle` / `Description`
    - `flagSectionCataloguePopularMoviesTitle` / `Description`
    - `flagSectionCataloguePopularSeriesTitle` / `Description`
    - `flagSectionCatalogueUpcomingMoviesTitle` / `Description`
    - `flagSectionCatalogueUpcomingSeriesTitle` / `Description`

---

## 6. Documentation Plan
- **Package READMEs to update:**
  - `packages/openfin_core/README.md`
  - `packages/openfin_design_system/README.md`
  - `packages/openfin_connector_seerr/README.md`
  - `packages/openfin_connector_jellyfin/README.md`
  - `packages/features/feature_catalogue/README.md`
- **Complex Logic Requiring Detailed Inline Comments (`// WHY:`):**
  1. `SeerrMediaMetadataHydrator` (bounded concurrency `4`, why request/watchlist rows need hydration, graceful `404` skip).
  2. `DioSeerrCatalogueService.getUserRequests` (newest-first deduplication by `(mediaType, tmdbId)`, `media.status` vs `request.status` fallback).
  3. `DioJellyfinRecommendationSeedService` (played-first + favorites fallback + TMDB ID validation).
  4. `CatalogueForYouRailNotifier` (multi-seed Jellyfin → Seerr fallback resolution).
  5. `CatalogueMediaDetailNotifier.toggleWatchlist` (guarded state update, live sync to watchlist rail, rollback on failure).

---

## 7. Targeted Test Plan
- **Unit Tests:**
  - `packages/openfin_core/test/domain/requests/seerr/seerr_for_you_requests_test.dart`
  - `packages/openfin_core/test/data/services/jellyfin/unconfigured_jellyfin_recommendation_seed_service_test.dart`
  - `packages/openfin_connector_seerr/test/data/services/dio_seerr_catalogue_service_test.dart` (extend)
  - `packages/openfin_connector_seerr/test/data/mappers/seerr_media_detail_mapper_test.dart` (extend)
  - `packages/openfin_connector_jellyfin/test/data/services/dio_jellyfin_recommendation_seed_service_test.dart`
  - `packages/features/feature_catalogue/test/presentation/providers/for_you/catalogue_for_you_rail_notifier_test.dart`
  - `packages/features/feature_catalogue/test/presentation/providers/catalogue_media_detail_notifier_test.dart` (extend)
  - `packages/features/feature_settings/test/l10n/feature_flag_label_resolver_test.dart` (extend)
- **Widget Tests:**
  - `packages/openfin_design_system/test/components/feedback/glass_inline_error_card_widget_test.dart`
  - `packages/openfin_design_system/test/components/media/spotlight_backdrop_carousel_widget_test.dart` (extend)
  - `packages/features/feature_catalogue/test/presentation/widgets/sections/catalogue_for_you_hub_widget_test.dart`
  - `packages/features/feature_catalogue/test/presentation/widgets/detail/catalogue_media_detail_container_widget_test.dart` (extend)

---

## 8. Execution Order
1. `openfin_core` contracts, models, requests, `FeatureFlagIds`, unconfigured stubs, barrel exports.
2. `openfin_design_system` (`backdropImageUrl`, `scrollStorageId`, `GlassInlineErrorCardWidget`).
3. `openfin_connector_seerr` & `openfin_connector_jellyfin` (paths, DTOs, `SeerrMediaMetadataHydrator`, mappers, Dio services).
4. `feature_catalogue` & `feature_settings` (manifest, l10n EN+FR, `FeatureFlagLabelResolver`, notifiers, widgets, Detail Wishlist toggle).
5. `apps/openfin_mobile` (`OpenfinMobileBootstrap` DI wiring & `userId` fallback).
6. Package READMEs + verification (`melos run format:check`, `melos run analyze`, `melos run test`).

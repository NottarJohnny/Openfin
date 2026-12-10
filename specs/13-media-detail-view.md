# Implementation Plan — Unified Injectable Movie & Series Detail Views (#13)

## 1. Architectural Impact & Dependencies
- **Packages Created / Modified:**
  - `packages/openfin_core` *(modified)* — Adds `MediaDetailDisplayPreferences` (10 reactive pill visibility toggles, all defaulting to `true`, hydrated pre-first-frame), `ComponentSlotIds.mediaDetail` + `ComponentVariantIds.detailStandardPoster` registration in `DefaultComponentCatalog`, `FeatureFlagIds.sectionDetailJellyfinCrossLink`, typed Jellyfin & Seerr Media Detail services/models/requests (`JellyfinMediaDetailService`, `SeerrMediaDetailService`), `SeerrPermissionFlags`, and cross-module intent models (`MediaPlaybackIntent`, `JellyfinCrossLinkMatch`).
  - `packages/openfin_design_system` *(modified)* — Adds pure-UI headless `MediaDetailContract`, pure-UI detail data models, the default injectable `StandardPosterMediaDetailWidget` layout variant, and reusable atomic Glass detail widgets (`CollapsibleSynopsisTextWidget`, `GlassIconActionButtonWidget`, `MediaDetailPosterHeaderWidget`, `MediaDetailMetadataPillsRowWidget`, `MediaDetailLanguagePillWidget`, `MediaDetailActionBarWidget`, `MediaDetailSeasonPillRailWidget`, `MediaDetailEpisodeCardWidget`, `MediaDetailEpisodesSkeletonListWidget`, `MediaDetailSkeletonWidget`, `LanguageCodeFlagResolver`).
  - `packages/openfin_connector_jellyfin` *(modified)* — Adds `DioJellyfinMediaDetailService`, Jellyfin detail/seasons/episodes/nextUp/favorite/played/external-ID lookup API paths, DTOs, and mappers (including `JellyfinMediaStreamParser` for video quality, audio quality, audio languages, and subtitle languages).
  - `packages/openfin_connector_seerr` *(modified)* — Adds `DioSeerrMediaDetailService`, Seerr movie/TV detail, season episodes, Radarr/Sonarr servers & profiles (`403` mapped to `ResultStatus.unauthorized`), request create/cancel, admin media/file deletion, and removal-request issue creation API paths, DTOs, and mappers.
  - `packages/features/feature_library` *(modified)* — Replaces temporary Library detail previews with the unified injectable `LibraryMediaDetailContainerWidget` wired into `UiSlotIds.libraryDetail`, `LibraryMediaDetailNotifier`, Jellyfin detail/mutation/NextUp/season-caching orchestration, playback placeholder feedback, deep-link item selection (`openItemId` + `openMediaType`), and EN+FR l10n.
  - `packages/features/feature_catalogue` *(modified)* — Replaces temporary Catalogue detail preview with the unified injectable `CatalogueMediaDetailContainerWidget` wired into `UiSlotIds.catalogueDetail`, `CatalogueMediaDetailNotifier`, Seerr detail/season-caching/request/cancel/adaptive-removal orchestration, Glass modals/dialogs (`SeerrRequestMediaDialogWidget`, `SeerrAdminRemoveMediaDialogWidget`, `SeerrUserRemovalIssueDialogWidget`), cross-module `UiSlotIds.mediaDetailActions` consumption, `FeatureFlagIds.sectionDetailJellyfinCrossLink` manifest registration, and EN+FR l10n.
  - `packages/features/feature_settings` *(modified — minimal wiring only; NO pill-toggle Settings UI, deferred to #30)* — Adds reactive `mediaDetailPreferencesProvider` (`MediaDetailPreferencesNotifier`) hydrated from `startupPreferencesSnapshotProvider`, plus EN+FR label resolution for `section.detail.jellyfin_cross_link`, `ComponentSlotIds.mediaDetail`, and `ComponentVariantIds.detailStandardPoster`.
  - `apps/openfin_mobile` *(modified)* — Composition-root wiring only: instantiates `PersistentMediaDetailPreferencesService`, `DioJellyfinMediaDetailService`, and `DioSeerrMediaDetailService`; bridges `mediaDetailPreferencesProvider`, `resolvedComponentVariantProvider(ComponentSlotIds.mediaDetail)`, Seerr `userId`/`userPermissions`, cross-module Jellyfin lookup & `UiSlotIds.mediaDetailActions` *Open on Jellyfin* navigation (via `/library?openItemId=...&openMediaType=...`) gated by `section.detail.jellyfin_cross_link`.
- **Dependency Graph Check:** Confirmed 100% compliant. Zero new `pubspec.yaml` dependencies required in any package.
  - `openfin_core` retains zero internal Openfin dependencies.
  - `openfin_design_system` remains 100% pure UI (zero `openfin_core` imports).
  - `openfin_connector_jellyfin` and `openfin_connector_seerr` depend solely on `openfin_core`.
  - `feature_library`, `feature_catalogue`, and `feature_settings` depend solely on `openfin_core` and `openfin_design_system` (zero horizontal `feature_*` → `feature_*` imports; zero direct connector imports).
  - External imports remain strictly barrel-only (`package:<pkg>/<pkg>.dart`).
- **ADR Required:** Yes — `docs/adr/0009-unified-media-detail-injection-and-cross-module-enrichment.md` recording:
  1. `ComponentSlotIds.mediaDetail` + headless `MediaDetailContract` injection strategy (`StandardPosterMediaDetailWidget` default).
  2. Persistent pre-first-frame hydrated `MediaDetailDisplayPreferences` (10 toggles, Audio & Subtitle languages kept strictly separate).
  3. Cross-module Seerr → Jellyfin availability matching & navigation via `openfin_core` contracts, `UiSlotIds.mediaDetailActions`, and `apps/openfin_mobile` composition root.
  4. Seerr adaptive removal (Admin/Manage direct delete vs Standard removal-request issue) and `403` quality-profile graceful fallback.

---

## 2. Core Contracts (Requests & Results)

### 2.1 Media Detail Display Preferences (`openfin_core`)
- **Requests (`BaseRequest` subclasses):**
  - `GetMediaDetailPreferencesRequest` (`packages/openfin_core/lib/src/domain/requests/preferences/get_media_detail_preferences_request.dart`) — `ResultActionType.fetch`, optional `correlationId`.
  - `UpdateMediaDetailPreferencesRequest` (`packages/openfin_core/lib/src/domain/requests/preferences/update_media_detail_preferences_request.dart`) — `ResultActionType.update`, 10 optional nullable `bool?` fields (`showReleaseYear`, `showRuntimeOrSeasons`, `showRating`, `showContentRating`, `showStatus`, `showGenres`, `showVideoQuality`, `showAudioQuality`, `showAudioLanguages`, `showSubtitleLanguages`); `hasChanges` getter validated before persisting.
  - `ResetMediaDetailPreferencesRequest` (`packages/openfin_core/lib/src/domain/requests/preferences/reset_media_detail_preferences_request.dart`) — `ResultActionType.update`, resets all 10 toggles to `true`.
- **Service Contract (`MediaDetailPreferencesService`):**
  - `getMediaDetailPreferences(GetMediaDetailPreferencesRequest request)` → `Future<ObjectResult<MediaDetailDisplayPreferences>>`
  - `updateMediaDetailPreferences(UpdateMediaDetailPreferencesRequest request)` → `Future<ObjectResult<MediaDetailDisplayPreferences>>`
  - `resetMediaDetailPreferences(ResetMediaDetailPreferencesRequest request)` → `Future<ObjectResult<MediaDetailDisplayPreferences>>`

### 2.2 Jellyfin Media Detail, Seasons, Episodes, NextUp, Mutations & Cross-Link Lookup (`openfin_core`)
- **Requests (`BaseRequest` subclasses):**
  - `GetJellyfinMediaDetailRequest` (`.../requests/jellyfin/get_jellyfin_media_detail_request.dart`) — `serverUrl`, `userId`, `deviceId`, `accessToken`, `itemId`.
  - `GetJellyfinSeriesSeasonsRequest` (`.../requests/jellyfin/get_jellyfin_series_seasons_request.dart`) — `serverUrl`, `userId`, `deviceId`, `accessToken`, `seriesId`.
  - `GetJellyfinSeasonEpisodesRequest` (`.../requests/jellyfin/get_jellyfin_season_episodes_request.dart`) — `serverUrl`, `userId`, `deviceId`, `accessToken`, `seriesId`, `seasonId`.
  - `GetJellyfinNextUpRequest` (`.../requests/jellyfin/get_jellyfin_next_up_request.dart`) — `serverUrl`, `userId`, `deviceId`, `accessToken`, `seriesId`.
  - `ToggleJellyfinFavoriteRequest` (`.../requests/jellyfin/toggle_jellyfin_favorite_request.dart`) — `serverUrl`, `userId`, `deviceId`, `accessToken`, `itemId`, `isFavorite` (`ResultActionType.update`).
  - `ToggleJellyfinPlayedRequest` (`.../requests/jellyfin/toggle_jellyfin_played_request.dart`) — `serverUrl`, `userId`, `deviceId`, `accessToken`, `itemId`, `isPlayed` (`ResultActionType.update`).
  - `FindJellyfinItemByExternalIdsRequest` (`.../requests/jellyfin/find_jellyfin_item_by_external_ids_request.dart`) — `serverUrl`, `userId`, `deviceId`, `accessToken`, `mediaType` (`SeerrMediaType`), `tmdbId`, optional `imdbId`.
- **Service Contract (`JellyfinMediaDetailService`):**
  - `getMediaDetail(GetJellyfinMediaDetailRequest request)` → `Future<ObjectResult<JellyfinMediaDetail>>`
  - `getSeriesSeasons(GetJellyfinSeriesSeasonsRequest request)` → `Future<CollectionResult<JellyfinSeasonItem>>`
  - `getSeasonEpisodes(GetJellyfinSeasonEpisodesRequest request)` → `Future<CollectionResult<JellyfinEpisodeItem>>`
  - `getNextUpEpisode(GetJellyfinNextUpRequest request)` → `Future<ObjectResult<JellyfinEpisodeItem?>>`
  - `toggleFavorite(ToggleJellyfinFavoriteRequest request)` → `Future<ActionResult>`
  - `togglePlayed(ToggleJellyfinPlayedRequest request)` → `Future<ActionResult>`
  - `findItemByExternalIds(FindJellyfinItemByExternalIdsRequest request)` → `Future<ObjectResult<JellyfinCrossLinkMatch?>>`

### 2.3 Seerr Media Detail, Seasons/Episodes, Quality Profiles, Requests & Adaptive Removal (`openfin_core`)
- **Requests (`BaseRequest` subclasses):**
  - `GetSeerrMovieDetailRequest` (`.../requests/seerr/get_seerr_movie_detail_request.dart`) — `serverUrl`, `sessionCredential`, `tmdbId`, `languageCode`.
  - `GetSeerrTvDetailRequest` (`.../requests/seerr/get_seerr_tv_detail_request.dart`) — `serverUrl`, `sessionCredential`, `tmdbId`, `languageCode`.
  - `GetSeerrTvSeasonEpisodesRequest` (`.../requests/seerr/get_seerr_tv_season_episodes_request.dart`) — `serverUrl`, `sessionCredential`, `tmdbId`, `seasonNumber`, `languageCode`.
  - `GetSeerrArrServersRequest` (`.../requests/seerr/get_seerr_arr_servers_request.dart`) — `serverUrl`, `sessionCredential`, `serverType` (`SeerrArrServerType.radarr | sonarr`).
  - `CreateSeerrMediaRequest` (`.../requests/seerr/create_seerr_media_request.dart`) — `serverUrl`, `sessionCredential`, `mediaType`, `tmdbId`, `is4k`, optional `serverId`, optional `profileId`, optional `rootFolder`, optional `seasons` (`List<int>?`), `ResultActionType.create`.
  - `CancelSeerrMediaRequest` (`.../requests/seerr/cancel_seerr_media_request.dart`) — `serverUrl`, `sessionCredential`, `requestId`, `ResultActionType.delete`.
  - `DeleteSeerrMediaRequest` (`.../requests/seerr/delete_seerr_media_request.dart`) — `serverUrl`, `sessionCredential`, `mediaId`, `deleteFiles` (`bool`, when `true` also calls `DELETE /api/v1/media/{mediaId}/file`), `ResultActionType.delete`.
  - `CreateSeerrIssueRequest` (`.../requests/seerr/create_seerr_issue_request.dart`) — `serverUrl`, `sessionCredential`, `mediaId`, `issueType` (`int`, default `4` = Other), `message`, `ResultActionType.create`.
- **Service Contract (`SeerrMediaDetailService`):**
  - `getMovieDetail(GetSeerrMovieDetailRequest request)` → `Future<ObjectResult<SeerrMediaDetail>>`
  - `getTvDetail(GetSeerrTvDetailRequest request)` → `Future<ObjectResult<SeerrMediaDetail>>`
  - `getTvSeasonEpisodes(GetSeerrTvSeasonEpisodesRequest request)` → `Future<CollectionResult<SeerrEpisodeItem>>`
  - `getArrServers(GetSeerrArrServersRequest request)` → `Future<CollectionResult<SeerrArrServerConfig>>` (maps `403` cleanly to `ResultStatus.unauthorized` with `OpenfinErrorCodes.seerrInsufficientPermissions` for UI fallback)
  - `createMediaRequest(CreateSeerrMediaRequest request)` → `Future<ObjectResult<SeerrMediaRequestSummary>>`
  - `cancelMediaRequest(CancelSeerrMediaRequest request)` → `Future<ActionResult>`
  - `deleteMedia(DeleteSeerrMediaRequest request)` → `Future<ActionResult>`
  - `createIssue(CreateSeerrIssueRequest request)` → `Future<ActionResult>`

---

## 3. Exact File & Class Inventory (1 Class Per File)

### 3.1 `packages/openfin_core`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `openfin_core/domain` | `lib/src/domain/constants/component_variant_ids.dart` | `ComponentVariantIds` | Add `detailStandardPoster = 'detail.standard_poster'` |
| MODIFY | `openfin_core/domain` | `lib/src/domain/constants/feature_flag_ids.dart` | `FeatureFlagIds` | Add `sectionDetailJellyfinCrossLink = 'section.detail.jellyfin_cross_link'` |
| MODIFY | `openfin_core/domain` | `lib/src/domain/constants/openfin_storage_keys.dart` | `OpenfinStorageKeys` | Add `mediaDetailPreferences = 'openfin.media_detail_preferences.v1'` |
| MODIFY | `openfin_core/domain` | `lib/src/domain/constants/openfin_error_codes.dart` | `OpenfinErrorCodes` | Add `emptyMediaDetailPreferencesUpdate`, `jellyfinItemNotFound`, `seerrMediaNotFound` |
| MODIFY | `openfin_core/domain` | `lib/src/domain/constants/openfin_error_localization_keys.dart` | `OpenfinErrorLocalizationKeys` | Add matching localization keys for new error codes |
| MODIFY | `openfin_core/domain` | `lib/src/domain/registry/default_component_catalog.dart` | `DefaultComponentCatalog` | Register `ComponentSlotIds.mediaDetail` + `ComponentVariantIds.detailStandardPoster` (`isDefault: true`) |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/preferences/media_detail_display_preferences.dart` | `MediaDetailDisplayPreferences` | Immutable model holding the 10 pill family visibility booleans (all defaulting to `true`; audio & subtitle languages separate) |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/preferences/get_media_detail_preferences_request.dart` | `GetMediaDetailPreferencesRequest` | Request to read persisted pill visibility preferences |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/preferences/update_media_detail_preferences_request.dart` | `UpdateMediaDetailPreferencesRequest` | Partial update request for the 10 pill visibility toggles |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/preferences/reset_media_detail_preferences_request.dart` | `ResetMediaDetailPreferencesRequest` | Request to reset all 10 pill toggles to `true` |
| CREATE | `openfin_core/domain` | `lib/src/domain/services/preferences/media_detail_preferences_service.dart` | `MediaDetailPreferencesService` | Core service contract for Media Detail pill preferences |
| CREATE | `openfin_core/data` | `lib/src/data/services/preferences/persistent_media_detail_preferences_service.dart` | `PersistentMediaDetailPreferencesService` | JSON-backed `LocalKeyValueStore` implementation with corruption recovery |
| MODIFY | `openfin_core/domain` | `lib/src/domain/models/bootstrap/startup_preferences_snapshot.dart` | `StartupPreferencesSnapshot` | Add `mediaDetailPreferences` & `mediaDetailPreferencesRecoveryError` |
| MODIFY | `openfin_core/data` | `lib/src/data/services/bootstrap/local_startup_preferences_hydration_service.dart` | `LocalStartupPreferencesHydrationService` | Hydrate optional `MediaDetailPreferencesService` in parallel pre-first-frame |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/detail/media_playback_intent.dart` | `MediaPlaybackIntent` | Typed playback handoff model (`itemId`, `title`, `isSeries`, `episodeId`, `seasonNumber`, `episodeNumber`, `resumePositionTicks`, `restartFromBeginning`) |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/jellyfin/jellyfin_external_ids.dart` | `JellyfinExternalIds` | Immutable TMDB/IMDb external ID pair extracted from Jellyfin `ProviderIds` |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/jellyfin/jellyfin_video_quality_info.dart` | `JellyfinVideoQualityInfo` | Parsed video stream badges (`resolutionLabel`, `dynamicRangeLabel`, `codecLabel`) |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/jellyfin/jellyfin_audio_quality_info.dart` | `JellyfinAudioQualityInfo` | Parsed audio stream badges (`formatLabel`, `channelLayoutLabel`) |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/jellyfin/jellyfin_language_track.dart` | `JellyfinLanguageTrack` | Normalized audio or subtitle language track (`languageCode`, `displayTitle`, `isDefault`) |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/jellyfin/jellyfin_media_stream_summary.dart` | `JellyfinMediaStreamSummary` | Aggregated video quality, audio quality, audio languages, and subtitle languages |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/jellyfin/jellyfin_media_detail.dart` | `JellyfinMediaDetail` | Full Jellyfin Movie/Series detail entity (tagline, officialRating, mediaStreams, externalIds, resume ticks, seasonCount, averageEpisodeRuntimeMinutes, watched counts) |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/jellyfin/jellyfin_season_item.dart` | `JellyfinSeasonItem` | Jellyfin series season entity (`id`, `seasonNumber`, `name`, `isPlayed`, `unplayedEpisodeCount`, `episodeCount`) |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/jellyfin/jellyfin_episode_item.dart` | `JellyfinEpisodeItem` | Jellyfin episode entity (`id`, `seriesId`, `seasonId`, `seasonNumber`, `episodeNumber`, `title`, `overview`, `runtimeMinutes`, `premiereDate`, `thumbnailUrl`, `isPlayed`, `playbackProgressFraction`, `playbackPositionTicks`) |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/jellyfin/jellyfin_cross_link_match.dart` | `JellyfinCrossLinkMatch` | Cross-module match result (`jellyfinItemId`, `isSeries`, `title`) |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/jellyfin/get_jellyfin_media_detail_request.dart` | `GetJellyfinMediaDetailRequest` | Request for full Jellyfin Movie/Series detail |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/jellyfin/get_jellyfin_series_seasons_request.dart` | `GetJellyfinSeriesSeasonsRequest` | Request for Jellyfin series seasons |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/jellyfin/get_jellyfin_season_episodes_request.dart` | `GetJellyfinSeasonEpisodesRequest` | Request for Jellyfin season episodes |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/jellyfin/get_jellyfin_next_up_request.dart` | `GetJellyfinNextUpRequest` | Request for Jellyfin series NextUp episode |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/jellyfin/toggle_jellyfin_favorite_request.dart` | `ToggleJellyfinFavoriteRequest` | Request to mark/unmark Jellyfin item favorite |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/jellyfin/toggle_jellyfin_played_request.dart` | `ToggleJellyfinPlayedRequest` | Request to mark/unmark Jellyfin movie/series/episode played |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/jellyfin/find_jellyfin_item_by_external_ids_request.dart` | `FindJellyfinItemByExternalIdsRequest` | Request to lookup Jellyfin item by TMDB/IMDb ID |
| CREATE | `openfin_core/domain` | `lib/src/domain/services/jellyfin/jellyfin_media_detail_service.dart` | `JellyfinMediaDetailService` | Core service interface for Jellyfin detail, seasons, episodes, NextUp, mutations & cross-link |
| CREATE | `openfin_core/data` | `lib/src/data/services/jellyfin/unconfigured_jellyfin_media_detail_service.dart` | `UnconfiguredJellyfinMediaDetailService` | Fallback service returning `jellyfinConnectorNotConfigured` |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/seerr/seerr_permission_flags.dart` | `SeerrPermissionFlags` | Typed Seerr permission bitmask constants & evaluators (`isAdmin`, `canManageRequests`, `canDirectRemoveMedia`, `canRequest4k`, `canRequestAdvanced`) |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/seerr/seerr_arr_server_type.dart` | `SeerrArrServerType` | Enum (`radarr`, `sonarr`) |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/seerr/seerr_quality_profile_option.dart` | `SeerrQualityProfileOption` | Radarr/Sonarr quality profile (`id`, `name`) |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/seerr/seerr_root_folder_option.dart` | `SeerrRootFolderOption` | Radarr/Sonarr root folder (`id`, `path`) |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/seerr/seerr_arr_server_config.dart` | `SeerrArrServerConfig` | Radarr/Sonarr server config (`id`, `name`, `is4k`, `isDefault`, `activeProfileId`, `activeDirectory`, `profiles`, `rootFolders`) |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/seerr/seerr_media_request_summary.dart` | `SeerrMediaRequestSummary` | Pending/active Seerr request summary (`requestId`, `status`, `is4k`, `requestedByUserId`, `seasonNumbers`) |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/seerr/seerr_season_summary.dart` | `SeerrSeasonSummary` | Seerr TV season summary (`seasonNumber`, `name`, `episodeCount`, `airDate`, `availabilityStatus`) |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/seerr/seerr_episode_item.dart` | `SeerrEpisodeItem` | Seerr TV episode entity (`seasonNumber`, `episodeNumber`, `title`, `overview`, `runtimeMinutes`, `airDate`, `stillUrl`) |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/seerr/seerr_media_detail.dart` | `SeerrMediaDetail` | Full Seerr Movie/TV detail entity (`tmdbId`, `imdbId`, `mediaInfoId`, `mediaType`, `title`, `tagline`, `overview`, `posterUrl`, `backdropUrl`, `releaseYear`, `endYear`, `runtimeMinutes`, `averageEpisodeRuntimeMinutes`, `seasonCount`, `voteAverage`, `contentRating`, `seriesStatus`, `genres`, `spokenLanguages`, `availabilityStatus`, `requests`, `seasons`) |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/seerr/get_seerr_movie_detail_request.dart` | `GetSeerrMovieDetailRequest` | Request for `GET /api/v1/movie/{id}` |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/seerr/get_seerr_tv_detail_request.dart` | `GetSeerrTvDetailRequest` | Request for `GET /api/v1/tv/{id}` |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/seerr/get_seerr_tv_season_episodes_request.dart` | `GetSeerrTvSeasonEpisodesRequest` | Request for `GET /api/v1/tv/{id}/season/{seasonNumber}` |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/seerr/get_seerr_arr_servers_request.dart` | `GetSeerrArrServersRequest` | Request for Radarr/Sonarr server configs & quality profiles |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/seerr/create_seerr_media_request.dart` | `CreateSeerrMediaRequest` | Request for `POST /api/v1/request` |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/seerr/cancel_seerr_media_request.dart` | `CancelSeerrMediaRequest` | Request for `DELETE /api/v1/request/{requestId}` |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/seerr/delete_seerr_media_request.dart` | `DeleteSeerrMediaRequest` | Request for `DELETE /api/v1/media/{mediaId}` (+ optional `/file`) |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/seerr/create_seerr_issue_request.dart` | `CreateSeerrIssueRequest` | Request for `POST /api/v1/issue` |
| CREATE | `openfin_core/domain` | `lib/src/domain/services/seerr/seerr_media_detail_service.dart` | `SeerrMediaDetailService` | Core service interface for Seerr detail, seasons, profiles, requests, removal & issues |
| CREATE | `openfin_core/data` | `lib/src/data/services/seerr/unconfigured_seerr_media_detail_service.dart` | `UnconfiguredSeerrMediaDetailService` | Fallback service returning `seerrConnectorNotConfigured` |
| MODIFY | `openfin_core/domain` | `lib/src/domain/models/seerr/seerr_user_profile.dart` | `SeerrUserProfile` | Add convenience getters delegating to `SeerrPermissionFlags` (`canDirectRemoveMedia`, `canManageRequests`, `canRequest4k`) |
| MODIFY | `openfin_core` | `lib/openfin_core.dart` | Barrel exports | Export all new core models, requests, and services |

### 3.2 `packages/openfin_design_system`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `openfin_design_system/controls` | `lib/src/components/controls/glass_icon_action_button_widget.dart` | `GlassIconActionButtonWidget` | Reusable icon-only Glass secondary action button with `Tooltip`, active highlight, loading spinner, 44dp+ hit target, zero `BackdropFilter` |
| CREATE | `openfin_design_system/media_detail` | `lib/src/components/media_detail/language_code_flag_resolver.dart` | `LanguageCodeFlagResolver` | Maps ISO 639-1/639-2 language codes to normalized uppercase code + flag emoji |
| CREATE | `openfin_design_system/media_detail` | `lib/src/components/media_detail/media_detail_pill_data.dart` | `MediaDetailPillData` | Pure-UI pill model (`label`, optional `icon`, `tone`) |
| CREATE | `openfin_design_system/media_detail` | `lib/src/components/media_detail/media_detail_language_pill_data.dart` | `MediaDetailLanguagePillData` | Pure-UI language pill model (`languageCode`, `semanticsLabel`, `isSubtitle`) |
| CREATE | `openfin_design_system/media_detail` | `lib/src/components/media_detail/media_detail_action_data.dart` | `MediaDetailActionData` | Pure-UI primary CTA model (`label`, `icon`, `onPressed`, `variant`, `isLoading`, `isEnabled`) |
| CREATE | `openfin_design_system/media_detail` | `lib/src/components/media_detail/media_detail_secondary_action_data.dart` | `MediaDetailSecondaryActionData` | Pure-UI icon-only secondary action model (`tooltip`, `icon`, `onPressed`, `isActive`, `isLoading`, `tone`) |
| CREATE | `openfin_design_system/media_detail` | `lib/src/components/media_detail/media_detail_season_data.dart` | `MediaDetailSeasonData` | Pure-UI season pill model (`seasonNumber`, `label`, `isSelected`, `isWatched`, `availabilityDotTone`, `onSelected`) |
| CREATE | `openfin_design_system/media_detail` | `lib/src/components/media_detail/media_detail_episode_data.dart` | `MediaDetailEpisodeData` | Pure-UI episode card model (`episodeKey`, `episodeNumberLabel`, `title`, `thumbnailUrl`, `durationLabel`, `airDateLabel`, `upcomingBadgeLabel`, `overview`, `isWatched`, `progressFraction`, `canWatch`, `watchTooltip`, `onWatchPressed`, `watchedTooltip`, `onToggleWatchedPressed`, `isTogglingWatched`) |
| CREATE | `openfin_design_system/media_detail` | `lib/src/components/media_detail/media_detail_episodes_section_data.dart` | `MediaDetailEpisodesSectionData` | Pure-UI bundle for Series section (seasons, selected season quick action, episodes list, loading/empty/error states, retry callback) |
| CREATE | `openfin_design_system/media_detail` | `lib/src/components/media_detail/media_detail_contract.dart` | `MediaDetailContract` | Headless UI contract shared identically across all `ComponentSlotIds.mediaDetail` layout variants |
| CREATE | `openfin_design_system/media_detail` | `lib/src/components/media_detail/collapsible_synopsis_text_widget.dart` | `CollapsibleSynopsisTextWidget` | Reusable collapsible text with *See more* / *See less* toggle when exceeding `collapsedMaxLines` |
| CREATE | `openfin_design_system/media_detail` | `lib/src/components/media_detail/media_detail_language_pill_widget.dart` | `MediaDetailLanguagePillWidget` | Compact Glass pill displaying flag + language code (and subtitle icon when `isSubtitle: true`) |
| CREATE | `openfin_design_system/media_detail` | `lib/src/components/media_detail/media_detail_metadata_pills_row_widget.dart` | `MediaDetailMetadataPillsRowWidget` | Reusable wrapped pill group with optional leading accessibility/section semantics |
| CREATE | `openfin_design_system/media_detail` | `lib/src/components/media_detail/media_detail_poster_header_widget.dart` | `MediaDetailPosterHeaderWidget` | Horizontal `2:3` poster + title + optional tagline + primary metadata pills |
| CREATE | `openfin_design_system/media_detail` | `lib/src/components/media_detail/media_detail_action_bar_widget.dart` | `MediaDetailActionBarWidget` | 1 prominent primary button + icon-only secondary buttons + slot-injected trailing action widgets |
| CREATE | `openfin_design_system/media_detail` | `lib/src/components/media_detail/media_detail_season_pill_rail_widget.dart` | `MediaDetailSeasonPillRailWidget` | Horizontal scrollable season pills with watched check / availability dot + optional selected-season quick CTA |
| CREATE | `openfin_design_system/media_detail` | `lib/src/components/media_detail/media_detail_episode_card_widget.dart` | `MediaDetailEpisodeCardWidget` | Lightweight translucent episode card (`16:9` still + watched check + bottom progress bar + info + collapsible overview + watch/watched controls; zero `BackdropFilter`) |
| CREATE | `openfin_design_system/media_detail` | `lib/src/components/media_detail/media_detail_episodes_skeleton_list_widget.dart` | `MediaDetailEpisodesSkeletonListWidget` | Geometry-matched shimmer skeleton cards for uncached season loads |
| CREATE | `openfin_design_system/media_detail` | `lib/src/components/media_detail/media_detail_skeleton_widget.dart` | `MediaDetailSkeletonWidget` | Geometry-matched shimmer skeleton for initial detail fetch |
| CREATE | `openfin_design_system/media_detail` | `lib/src/components/media_detail/standard_poster_media_detail_widget.dart` | `StandardPosterMediaDetailWidget` | Default clean injectable layout variant (`ComponentVariantIds.detailStandardPoster`) consuming `MediaDetailContract` |
| MODIFY | `openfin_design_system` | `lib/openfin_design_system.dart` | Barrel exports | Export all new `controls/` and `media_detail/` widgets & contracts |

### 3.3 `packages/openfin_connector_jellyfin`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `openfin_connector_jellyfin/data` | `lib/src/data/client/jellyfin_api_paths.dart` | `JellyfinApiPaths` | Add `userItem`, `showSeasons`, `showEpisodes`, `showsNextUp`, `userFavoriteItem`, `userPlayedItem`, `itemBackdropImage` |
| CREATE | `openfin_connector_jellyfin/data` | `lib/src/data/dtos/jellyfin_media_stream_dto.dart` | `JellyfinMediaStreamDto` | DTO for Jellyfin `MediaStreams` entry (`Type`, `Codec`, `Width`, `Height`, `VideoRange`, `VideoRangeType`, `Profile`, `Title`, `Channels`, `ChannelLayout`, `Language`, `DisplayTitle`, `IsDefault`) |
| CREATE | `openfin_connector_jellyfin/data` | `lib/src/data/dtos/jellyfin_media_detail_dto.dart` | `JellyfinMediaDetailDto` | DTO for `GET Users/{userId}/Items/{itemId}` (taglines, officialRating, providerIds, mediaSources/streams, userData, childCount) |
| CREATE | `openfin_connector_jellyfin/data` | `lib/src/data/dtos/jellyfin_season_item_dto.dart` | `JellyfinSeasonItemDto` | DTO for `GET Shows/{seriesId}/Seasons` items |
| CREATE | `openfin_connector_jellyfin/data` | `lib/src/data/dtos/jellyfin_episode_item_dto.dart` | `JellyfinEpisodeItemDto` | DTO for `GET Shows/{seriesId}/Episodes` & `Shows/NextUp` items |
| CREATE | `openfin_connector_jellyfin/data` | `lib/src/data/mappers/jellyfin_media_stream_parser.dart` | `JellyfinMediaStreamParser` | Extracts `JellyfinMediaStreamSummary` (resolution `4K`/`1080p`/`720p`, `DV`/`HDR10`/`HDR`, `HEVC`/`AV1`, `Dolby Atmos`/`TrueHD`/`DTS-HD`/`EAC3`/`AAC`, `7.1`/`5.1`/`2.0`, distinct audio & subtitle language lists) |
| CREATE | `openfin_connector_jellyfin/data` | `lib/src/data/mappers/jellyfin_media_detail_mapper.dart` | `JellyfinMediaDetailMapper` | Maps `JellyfinMediaDetailDto` → `JellyfinMediaDetail` |
| CREATE | `openfin_connector_jellyfin/data` | `lib/src/data/mappers/jellyfin_season_item_mapper.dart` | `JellyfinSeasonItemMapper` | Maps `JellyfinSeasonItemDto` → `JellyfinSeasonItem` (sorting `Specials` / season `0` last) |
| CREATE | `openfin_connector_jellyfin/data` | `lib/src/data/mappers/jellyfin_episode_item_mapper.dart` | `JellyfinEpisodeItemMapper` | Maps `JellyfinEpisodeItemDto` → `JellyfinEpisodeItem` |
| CREATE | `openfin_connector_jellyfin/data` | `lib/src/data/services/dio_jellyfin_media_detail_service.dart` | `DioJellyfinMediaDetailService` | Concrete Dio implementation of `JellyfinMediaDetailService` |
| MODIFY | `openfin_connector_jellyfin` | `lib/openfin_connector_jellyfin.dart` | Barrel exports | Export `DioJellyfinMediaDetailService` |

### 3.4 `packages/openfin_connector_seerr`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `openfin_connector_seerr/data` | `lib/src/data/client/seerr_api_paths.dart` | `SeerrApiPaths` | Add `movieDetail`, `tvDetail`, `tvSeasonDetail`, `radarrServers`, `radarrServerDetail`, `sonarrServers`, `sonarrServerDetail`, `request`, `requestById`, `mediaById`, `mediaFilesById`, `issue` |
| CREATE | `openfin_connector_seerr/data` | `lib/src/data/dtos/seerr_media_request_dto.dart` | `SeerrMediaRequestDto` | DTO for Seerr `mediaInfo.requests[]` entries |
| CREATE | `openfin_connector_seerr/data` | `lib/src/data/dtos/seerr_season_summary_dto.dart` | `SeerrSeasonSummaryDto` | DTO for TV `seasons[]` + `mediaInfo.seasons[]` status merge |
| CREATE | `openfin_connector_seerr/data` | `lib/src/data/dtos/seerr_media_detail_dto.dart` | `SeerrMediaDetailDto` | DTO for `/api/v1/movie/{id}` and `/api/v1/tv/{id}` |
| CREATE | `openfin_connector_seerr/data` | `lib/src/data/dtos/seerr_episode_item_dto.dart` | `SeerrEpisodeItemDto` | DTO for `/api/v1/tv/{id}/season/{seasonNumber}` episodes |
| CREATE | `openfin_connector_seerr/data` | `lib/src/data/dtos/seerr_arr_server_dto.dart` | `SeerrArrServerDto` | DTO for Radarr/Sonarr server list & detail (`profiles`, `rootFolders`) |
| CREATE | `openfin_connector_seerr/data` | `lib/src/data/mappers/seerr_media_detail_mapper.dart` | `SeerrMediaDetailMapper` | Maps `SeerrMediaDetailDto` → `SeerrMediaDetail` (extracting content rating, spoken languages, season availability, requests, sorting season 0 last) |
| CREATE | `openfin_connector_seerr/data` | `lib/src/data/mappers/seerr_episode_item_mapper.dart` | `SeerrEpisodeItemMapper` | Maps `SeerrEpisodeItemDto` → `SeerrEpisodeItem` |
| CREATE | `openfin_connector_seerr/data` | `lib/src/data/mappers/seerr_arr_server_mapper.dart` | `SeerrArrServerMapper` | Maps `SeerrArrServerDto` → `SeerrArrServerConfig` |
| CREATE | `openfin_connector_seerr/data` | `lib/src/data/services/dio_seerr_media_detail_service.dart` | `DioSeerrMediaDetailService` | Concrete Dio implementation of `SeerrMediaDetailService` |
| MODIFY | `openfin_connector_seerr` | `lib/openfin_connector_seerr.dart` | Barrel exports | Export `DioSeerrMediaDetailService` |

### 3.5 `packages/features/feature_library`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `feature_library/domain` | `lib/src/domain/library_detail_target.dart` | `LibraryDetailTarget` | Immutable key `(itemId, isSeries)` for detail provider family |
| CREATE | `feature_library/domain` | `lib/src/domain/library_default_season_resolver.dart` | `LibraryDefaultSeasonResolver` | Pure-Dart resolver selecting default Jellyfin season (NextUp → first unwatched non-special → first non-special → first season) and ordering `Specials` (`0`) last |
| CREATE | `feature_library/presentation` | `lib/src/presentation/providers/jellyfin_media_detail_service_provider.dart` | `jellyfinMediaDetailServiceProvider` | Overridable Riverpod provider for `JellyfinMediaDetailService` |
| CREATE | `feature_library/presentation` | `lib/src/presentation/providers/library_media_detail_preferences_provider.dart` | `libraryMediaDetailPreferencesProvider` | Overridable provider bridging reactive `MediaDetailDisplayPreferences` |
| CREATE | `feature_library/presentation` | `lib/src/presentation/providers/library_active_detail_variant_provider.dart` | `libraryActiveDetailVariantProvider` | Overridable provider bridging active `ComponentVariantDescriptor` for `ComponentSlotIds.mediaDetail` |
| CREATE | `feature_library/presentation` | `lib/src/presentation/providers/library_reset_detail_variant_callback_provider.dart` | `libraryResetDetailVariantCallbackProvider` | Overridable callback resetting `ComponentSlotIds.mediaDetail` to default on crash |
| CREATE | `feature_library/presentation` | `lib/src/presentation/providers/library_playback_callback_provider.dart` | `libraryPlaybackCallbackProvider` | Overridable typed callback `ValueChanged<MediaPlaybackIntent>?` (default triggers placeholder feedback until #24) |
| CREATE | `feature_library/presentation` | `lib/src/presentation/providers/library_media_detail_view_state.dart` | `LibraryMediaDetailViewState` | Immutable state (detail, seasons, selectedSeasonNumber, cached episodes map, NextUp episode, loading/error/authExpired/mutation states, feedback notice) |
| CREATE | `feature_library/presentation` | `lib/src/presentation/providers/library_media_detail_notifier.dart` | `LibraryMediaDetailNotifier` | Riverpod family notifier fetching Jellyfin detail/seasons/NextUp/episodes with per-season cache and optimistic Favorite/Played/Episode-Played mutations with rollback |
| CREATE | `feature_library/presentation` | `lib/src/presentation/widgets/detail/library_media_detail_contract_mapper.dart` | `LibraryMediaDetailContractMapper` | Maps `LibraryMediaDetailViewState` + `MediaDetailDisplayPreferences` + `FeatureLibraryLocalizations` → `MediaDetailContract` |
| CREATE | `feature_library/presentation` | `lib/src/presentation/widgets/detail/library_media_detail_container_widget.dart` | `LibraryMediaDetailContainerWidget` | Connects `LibraryMediaDetailNotifier`, `ComponentVariantHostWidget`, and `StandardPosterMediaDetailWidget` (plus error/401/offline states & playback feedback) |
| MODIFY | `feature_library/presentation` | `lib/src/presentation/widgets/detail/library_detail_slot_container_widget.dart` | `LibraryDetailSlotContainerWidget` | Mount `LibraryMediaDetailContainerWidget` as default inside `UiSlotIds.libraryDetail` |
| MODIFY | `feature_library/presentation` | `lib/src/presentation/pages/library_module_page.dart` | `LibraryModulePage` | Support optional deep-link `initialOpenItemId` / `initialOpenIsSeries` (for *Open on Jellyfin*) and sync favorite/watched changes back to grid state |
| MODIFY | `feature_library/presentation` | `lib/src/presentation/providers/library_notifier.dart` | `LibraryNotifier` | Add `selectExternalItem(itemId, isSeries)` and `applyDetailItemMutation(...)` so grid badges stay in sync with detail mutations |
| MODIFY | `feature_library/l10n` | `lib/src/l10n/app_en.arb` & `app_fr.arb` (+ generated) | `FeatureLibraryLocalizations` | Add all Detail EN+FR strings |
| MODIFY | `feature_library` | `lib/feature_library.dart` | Barrel exports | Export new providers & `LibraryDetailTarget` |

### 3.6 `packages/features/feature_catalogue`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `feature_catalogue/module` | `lib/src/module/catalogue_module_manifest.dart` | `CatalogueModuleManifest` | Register `FeatureFlagIds.sectionDetailJellyfinCrossLink` (`dependsOnFlags: [moduleCatalogue, moduleLibrary]`) and `OpenfinSectionDescriptor` targeting `UiSlotIds.mediaDetailActions` |
| MODIFY | `feature_catalogue/presentation` | `lib/src/presentation/providers/catalogue_seerr_session_state.dart` | `CatalogueSeerrSessionState` | Add optional `userId` & `userPermissions` (`int`, default `0`) |
| MODIFY | `feature_catalogue/presentation` | `lib/src/presentation/providers/catalogue_feature_flags_provider.dart` | `catalogueFeatureFlagsProvider` | Include `isJellyfinCrossLinkEnabled` flag in record |
| CREATE | `feature_catalogue/domain` | `lib/src/domain/catalogue_detail_target.dart` | `CatalogueDetailTarget` | Immutable key `(tmdbId, mediaType)` for detail provider family |
| CREATE | `feature_catalogue/domain` | `lib/src/domain/catalogue_default_season_resolver.dart` | `CatalogueDefaultSeasonResolver` | Pure-Dart resolver selecting `Season 1` (first non-special season) by default and sorting `Specials` (`0`) last |
| CREATE | `feature_catalogue/presentation` | `lib/src/presentation/providers/seerr_media_detail_service_provider.dart` | `seerrMediaDetailServiceProvider` | Overridable Riverpod provider for `SeerrMediaDetailService` |
| CREATE | `feature_catalogue/presentation` | `lib/src/presentation/providers/catalogue_media_detail_preferences_provider.dart` | `catalogueMediaDetailPreferencesProvider` | Overridable provider bridging reactive `MediaDetailDisplayPreferences` |
| CREATE | `feature_catalogue/presentation` | `lib/src/presentation/providers/catalogue_active_detail_variant_provider.dart` | `catalogueActiveDetailVariantProvider` | Overridable provider bridging active `ComponentVariantDescriptor` for `ComponentSlotIds.mediaDetail` |
| CREATE | `feature_catalogue/presentation` | `lib/src/presentation/providers/catalogue_reset_detail_variant_callback_provider.dart` | `catalogueResetDetailVariantCallbackProvider` | Overridable callback resetting `ComponentSlotIds.mediaDetail` to default |
| CREATE | `feature_catalogue/presentation` | `lib/src/presentation/providers/catalogue_jellyfin_cross_link_resolver_provider.dart` | `catalogueJellyfinCrossLinkResolverProvider` | Overridable async lookup callback `Future<ObjectResult<JellyfinCrossLinkMatch?>> Function({required SeerrMediaType mediaType, required int tmdbId, String? imdbId})?` wired by app shell when Jellyfin is connected & `section.detail.jellyfin_cross_link` is enabled |
| CREATE | `feature_catalogue/presentation` | `lib/src/presentation/providers/catalogue_open_on_jellyfin_callback_provider.dart` | `catalogueOpenOnJellyfinCallbackProvider` | Overridable navigation callback `ValueChanged<JellyfinCrossLinkMatch>?` wired by app shell |
| CREATE | `feature_catalogue/presentation` | `lib/src/presentation/providers/catalogue_media_detail_view_state.dart` | `CatalogueMediaDetailViewState` | Immutable state (detail, selectedSeasonNumber, cached episodes map, Jellyfin cross-link match, loading/error/authExpired/mutation states, feedback notice) |
| CREATE | `feature_catalogue/presentation` | `lib/src/presentation/providers/catalogue_media_detail_notifier.dart` | `CatalogueMediaDetailNotifier` | Riverpod family notifier fetching Seerr detail, season episodes (cached), optional Jellyfin cross-link (reacting live to `section.detail.jellyfin_cross_link`), Arr profiles (with `403` fallback), Request, Cancel, Admin Delete, and User Removal Issue |
| CREATE | `feature_catalogue/presentation` | `lib/src/presentation/widgets/detail/catalogue_media_detail_contract_mapper.dart` | `CatalogueMediaDetailContractMapper` | Maps `CatalogueMediaDetailViewState` + `MediaDetailDisplayPreferences` + `CatalogueSeerrSessionState` + `FeatureCatalogueLocalizations` → `MediaDetailContract` |
| CREATE | `feature_catalogue/presentation` | `lib/src/presentation/widgets/detail/seerr_request_media_dialog_widget.dart` | `SeerrRequestMediaDialogWidget` | Glass Request modal loading Radarr/Sonarr profiles, server/rootFolder when >1, Standard vs 4K, season checkboxes for TV, and seamless `403` default-profile fallback |
| CREATE | `feature_catalogue/presentation` | `lib/src/presentation/widgets/detail/seerr_admin_remove_media_dialog_widget.dart` | `SeerrAdminRemoveMediaDialogWidget` | Glass confirmation dialog for Admin/Manage direct media removal with optional Radarr/Sonarr file deletion checkbox |
| CREATE | `feature_catalogue/presentation` | `lib/src/presentation/widgets/detail/seerr_user_removal_issue_dialog_widget.dart` | `SeerrUserRemovalIssueDialogWidget` | Glass confirmation dialog for standard users submitting a pre-filled *"Removal request"* Seerr issue with optional note |
| CREATE | `feature_catalogue/presentation` | `lib/src/presentation/widgets/detail/catalogue_media_detail_container_widget.dart` | `CatalogueMediaDetailContainerWidget` | Connects `CatalogueMediaDetailNotifier`, `UiSlotIds.mediaDetailActions` (`GlassSlotHostWidget`), `ComponentVariantHostWidget`, and `StandardPosterMediaDetailWidget` |
| MODIFY | `feature_catalogue/presentation` | `lib/src/presentation/widgets/detail/catalogue_detail_slot_container_widget.dart` | `CatalogueDetailSlotContainerWidget` | Mount `CatalogueMediaDetailContainerWidget` inside `UiSlotIds.catalogueDetail` |
| MODIFY | `feature_catalogue/l10n` | `lib/src/l10n/app_en.arb` & `app_fr.arb` (+ generated) | `FeatureCatalogueLocalizations` | Add all Seerr Detail, Request modal, Adaptive Removal & Cross-Link EN+FR strings |
| MODIFY | `feature_catalogue` | `lib/feature_catalogue.dart` | Barrel exports | Export new providers & `CatalogueDetailTarget` |

### 3.7 `packages/features/feature_settings` (Minimal Provider & Label Wiring Only)
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `feature_settings/presentation` | `lib/src/presentation/providers/preferences/media_detail_preferences_service_provider.dart` | `mediaDetailPreferencesServiceProvider` | Riverpod provider for `MediaDetailPreferencesService` |
| CREATE | `feature_settings/presentation` | `lib/src/presentation/state/media_detail_preferences_view_state.dart` | `MediaDetailPreferencesViewState` | Immutable state wrapping `MediaDetailDisplayPreferences` + recovery/mutation error |
| CREATE | `feature_settings/presentation` | `lib/src/presentation/providers/preferences/media_detail_preferences_notifier.dart` | `MediaDetailPreferencesNotifier` | Reactive notifier seeded synchronously from `startupPreferencesSnapshotProvider` (consumed live by Detail views; UI toggles deferred to #30) |
| MODIFY | `feature_settings/l10n` | `lib/src/l10n/feature_flag_label_resolver.dart` | `FeatureFlagLabelResolver` | Resolve `flagSectionDetailJellyfinCrossLinkTitle` & `Description` |
| MODIFY | `feature_settings/l10n` | `lib/src/l10n/component_variant_label_resolver.dart` | `ComponentVariantLabelResolver` | Resolve `componentSlotMediaDetailTitle`/`Description` & `componentVariantDetailStandardPosterTitle`/`Description`/`RatioBadge` |
| MODIFY | `feature_settings/l10n` | `lib/src/l10n/app_en.arb` & `app_fr.arb` (+ generated) | `FeatureSettingsLocalizations` | Add EN+FR strings for the new flag and component slot/variant |
| MODIFY | `feature_settings` | `lib/feature_settings.dart` | Barrel exports | Export `mediaDetailPreferencesServiceProvider`, `mediaDetailPreferencesProvider`, `MediaDetailPreferencesViewState` |

### 3.8 `apps/openfin_mobile` & `docs/adr/`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `apps/openfin_mobile` | `lib/src/app/openfin_mobile_bootstrap.dart` | `OpenfinMobileBootstrap` | Wire `PersistentMediaDetailPreferencesService`, `DioJellyfinMediaDetailService`, `DioSeerrMediaDetailService`, Seerr `userId`/`userPermissions`, `mediaDetailPreferencesProvider`, `resolvedComponentVariantProvider(ComponentSlotIds.mediaDetail)`, and Jellyfin cross-link resolver |
| MODIFY | `apps/openfin_mobile` | `lib/src/navigation/openfin_mobile_router_provider.dart` | `openfinMobileRouterProvider` | Forward `/library` query params (`openItemId`, `openMediaType`) to `LibraryModulePage` and wire `catalogueOpenOnJellyfinCallbackProvider` to navigate cleanly |
| CREATE | `docs/adr` | `docs/adr/0009-unified-media-detail-injection-and-cross-module-enrichment.md` | ADR-0009 | Document unified injectable detail contract, 10 pill preferences, cross-module enrichment, and Seerr adaptive removal |

*(Note: `catalogue_temporary_detail_preview_widget.dart`, `library_detail_scaffold_widget.dart`, `library_movie_detail_section_widget.dart`, and `library_series_detail_section_widget.dart` will be removed or superseded cleanly once replaced by the new detail containers, updating any stale references.)*

---

## 4. Plugins, Feature Flags & UI Slots
- **Registered Flags:**
  - `FeatureFlagIds.moduleLibrary` *(existing)* — gates Library module & Jellyfin detail views.
  - `FeatureFlagIds.moduleCatalogue` *(existing)* — gates Catalogue module & Seerr detail views.
  - `FeatureFlagIds.settingsSectionComponentVariants` *(existing)* — when disabled, `ComponentSlotIds.mediaDetail` resolves strictly to `ComponentVariantIds.detailStandardPoster`.
  - `FeatureFlagIds.sectionDetailJellyfinCrossLink` *(new, `scope: section`, `lifecycle: permanent`, `defaultEnabled: true`, `dependsOnFlags: [moduleCatalogue, moduleLibrary]`)* — registered in `CatalogueModuleManifest`. Toggling OFF live immediately hides the Jellyfin cross-check badge & *Open on Jellyfin* action and skips/cancels Jellyfin cross-link lookups; toggling ON live immediately restores them.
- **UI Slots Used / Exposed:**
  - `UiSlotIds.libraryDetail` *(existing)* — hosts `LibraryMediaDetailContainerWidget` wrapped in `ModuleErrorBoundaryWidget` + `ComponentVariantHostWidget(slotId: ComponentSlotIds.mediaDetail)`.
  - `UiSlotIds.catalogueDetail` *(existing)* — hosts `CatalogueMediaDetailContainerWidget` wrapped in `ModuleErrorBoundaryWidget` + `ComponentVariantHostWidget(slotId: ComponentSlotIds.mediaDetail)`.
  - `UiSlotIds.mediaDetailActions` *(existing)* — hosts extensible cross-module actions inside `MediaDetailActionBarWidget` via `GlassSlotHostWidget` (each entry isolated by `ModuleErrorBoundaryWidget`).
  - `ComponentSlotIds.mediaDetail` *(now registered in `DefaultComponentCatalog`)* — hosts `ComponentVariantIds.detailStandardPoster` (`StandardPosterMediaDetailWidget`).
- **Error Boundary & Offline Handling:**
  - Every detail container, injected layout variant (`ComponentVariantHostWidget`), and `UiSlotIds.mediaDetailActions` entry is wrapped in `ModuleErrorBoundaryWidget`.
  - Initial detail offline/timeout → localized Glass error panel with **Retry** button inside the detail pane (Master & Dock remain usable).
  - Season episodes offline/timeout → inline Glass error panel inside Episodes section with **Retry** button (Header & Season pills remain interactive).
  - `401 Unauthorized` → localized session-expired Glass panel with CTA to **Settings → Integrations**.
  - Mutation failures → revert optimistic state + display non-blocking localized `GlassNoticeBannerWidget`.

---

## 5. Glass Design System, Reusable Components & Localization (EN + FR)
- **Design System Primitives Reused:**
  - `AdaptiveExpandableDetailScaffold`, `GlassSurfaceWidget`, `GlassCardWidget`, `GlassActionButtonWidget`, `GlassStatusBadgeWidget`, `GlassProgressBarWidget`, `GlassShimmerBoxWidget`, `GlassNoticeBannerWidget`, `GlassEmptyStateWidget`, `GlassModalDialogWidget`, `GlassConfirmationDialogWidget`, `GlassSwitchTileWidget`, `GlassTextFieldWidget`, `GlassSectionHeaderWidget`, `MediaArtworkSurfaceWidget`, `ComponentVariantHostWidget`, `GlassSlotHostWidget`, `ModuleErrorBoundaryWidget`, `OpenfinSpacing`, `OpenfinRadius`, `OpenfinMotion`, `OpenfinTypography`, `GlassDockInsetScope` (`context.openfinDockBottomInset`).
- **New Reusable Widgets Extracted (`>= 3` or Non-Unique Vocation — zero `Widget _build...()` helpers):**
  - **In `packages/openfin_design_system` (domain-agnostic, cross-feature):**
    - `GlassIconActionButtonWidget` (reused for Favorite, Watched, Restart, Cancel Request, Remove Media, Episode Watch, Episode Watched — `>= 3`!).
    - `CollapsibleSynopsisTextWidget` (reused for main synopsis AND every episode card description).
    - `MediaDetailLanguagePillWidget` (reused for every Audio Language pill and every Subtitle Language pill — `>= 3`!).
    - `MediaDetailMetadataPillsRowWidget` (reused for primary pills, genres, technical specs, audio languages, subtitle languages — `>= 3`!).
    - `MediaDetailPosterHeaderWidget`, `MediaDetailActionBarWidget`, `MediaDetailSeasonPillRailWidget`, `MediaDetailEpisodeCardWidget`, `MediaDetailEpisodesSkeletonListWidget`, `MediaDetailSkeletonWidget`, `StandardPosterMediaDetailWidget`.
  - **In `packages/features/feature_catalogue/lib/src/presentation/widgets/detail/` (Seerr-specific):**
    - `SeerrRequestMediaDialogWidget`, `SeerrAdminRemoveMediaDialogWidget`, `SeerrUserRemovalIssueDialogWidget`.
- **Blur Budget Check:**
  - **Strictly `<= 2` active `BackdropFilter` layers**: Outer `AdaptiveExpandableDetailScaffold` pane (`Layer 1`) + `FloatingGlassDockWidget` or active modal dialog (`Layer 2`).
  - **Zero `BackdropFilter`** inside `MediaDetailEpisodeCardWidget`, `MediaDetailSeasonPillRailWidget`, `MediaDetailLanguagePillWidget`, `GlassIconActionButtonWidget`, or metadata pills (lightweight translucent tinted `DecoratedBox`/`Container` with 1px luminous border tokens only).
  - Full Reduced Transparency support via `context.isReducedTransparencyActive` and `OpenfinGlassThemeExtension`.
  - Internal `context.openfinDockBottomInset` applied strictly inside the `SingleChildScrollView` / `ListView` bottom padding inside `StandardPosterMediaDetailWidget`.
- **New l10n Keys (EN + FR):**
  - **`feature_library` (`app_en.arb` + `app_fr.arb`):** `libraryDetailActionWatch`, `libraryDetailActionResume`, `libraryDetailActionResumeWithRemaining`, `libraryDetailActionWatchEpisode`, `libraryDetailActionResumeEpisode`, `libraryDetailTooltipFavoriteAdd`, `libraryDetailTooltipFavoriteRemove`, `libraryDetailTooltipMarkWatched`, `libraryDetailTooltipMarkUnwatched`, `libraryDetailTooltipRestart`, `libraryDetailTooltipWatchEpisode`, `libraryDetailPlaybackComingSoon`, `libraryDetailSeeMore`, `libraryDetailSeeLess`, `libraryDetailSeasonLabel`, `libraryDetailSpecialsLabel`, `libraryDetailSeasonsCount`, `libraryDetailAvgEpisodeDuration`, `libraryDetailUpcomingBadge`, `libraryDetailAudioLanguagesLabel`, `libraryDetailSubtitleLanguagesLabel`, `libraryDetailNoSeasons`, `libraryDetailNoEpisodes`, `libraryDetailMutationFailed`, `libraryDetailEpisodesErrorTitle`, `libraryDetailSessionExpiredTitle`, `libraryDetailSessionExpiredAction`.
  - **`feature_catalogue` (`app_en.arb` + `app_fr.arb`):** `catalogueDetailActionRequest`, `catalogueDetailActionRequested`, `catalogueDetailActionPending`, `catalogueDetailActionRequestMissingSeasons`, `catalogueDetailActionRequestSeason`, `catalogueDetailActionAvailable`, `catalogueDetailActionOpenOnJellyfin`, `catalogueDetailBadgeOnJellyfin`, `catalogueDetailTooltipCancelRequest`, `catalogueDetailTooltipRemoveMedia`, `catalogueDetailTooltipRequestRemoval`, `catalogueDetailSeeMore`, `catalogueDetailSeeLess`, `catalogueDetailSeasonLabel`, `catalogueDetailSpecialsLabel`, `catalogueDetailSeasonsCount`, `catalogueDetailAvgEpisodeDuration`, `catalogueDetailUpcomingBadge`, `catalogueDetailNoSeasons`, `catalogueDetailNoEpisodes`, `catalogueDetailRequestDialogTitle`, `catalogueDetailRequestProfileLabel`, `catalogueDetailRequestServerLabel`, `catalogueDetailRequestRootFolderLabel`, `catalogueDetailRequest4kToggle`, `catalogueDetailRequestSeasonsLabel`, `catalogueDetailRequestDefaultProfileHint`, `catalogueDetailRequestSubmit`, `catalogueDetailRequestSuccess`, `catalogueDetailCancelRequestTitle`, `catalogueDetailCancelRequestMessage`, `catalogueDetailCancelRequestConfirm`, `catalogueDetailCancelRequestSuccess`, `catalogueDetailAdminRemoveTitle`, `catalogueDetailAdminRemoveMessage`, `catalogueDetailAdminRemoveDeleteFilesToggle`, `catalogueDetailAdminRemoveConfirm`, `catalogueDetailAdminRemoveSuccess`, `catalogueDetailUserRemovalTitle`, `catalogueDetailUserRemovalMessage`, `catalogueDetailUserRemovalNoteHint`, `catalogueDetailUserRemovalIssuePrefix`, `catalogueDetailUserRemovalSubmit`, `catalogueDetailUserRemovalSuccess`, `catalogueDetailPermissionDenied`, `catalogueDetailSessionExpiredTitle`, `catalogueDetailSessionExpiredAction`, `catalogueDetailEpisodesErrorTitle`.
  - **`feature_settings` (`app_en.arb` + `app_fr.arb`):** `flagSectionDetailJellyfinCrossLinkTitle`, `flagSectionDetailJellyfinCrossLinkDescription`, `componentSlotMediaDetailTitle`, `componentSlotMediaDetailDescription`, `componentVariantDetailStandardPosterTitle`, `componentVariantDetailStandardPosterDescription`, `componentVariantDetailStandardPosterRatioBadge`.

---

## 6. Documentation Plan
- **Package READMEs to update:**
  - `packages/openfin_core/README.md` (document `MediaDetailDisplayPreferences`, `JellyfinMediaDetailService`, `SeerrMediaDetailService`, `ComponentSlotIds.mediaDetail`, `FeatureFlagIds.sectionDetailJellyfinCrossLink`).
  - `packages/openfin_design_system/README.md` (document `MediaDetailContract`, `StandardPosterMediaDetailWidget`, and new atomic `media_detail/` + `GlassIconActionButtonWidget` components).
  - `packages/openfin_connector_jellyfin/README.md` (document `DioJellyfinMediaDetailService` and stream parsing).
  - `packages/openfin_connector_seerr/README.md` (document `DioSeerrMediaDetailService`, `403` fallback, and adaptive removal).
  - `packages/features/feature_library/README.md` (document unified injectable Library Detail view & deep-link support).
  - `packages/features/feature_catalogue/README.md` (document unified injectable Catalogue Detail view, Seerr Request/Removal modals, and Jellyfin cross-link flag).
  - `packages/features/feature_settings/README.md` (document `mediaDetailPreferencesProvider`).
- **Complex Logic Requiring Detailed Inline Comments:**
  - `JellyfinMediaStreamParser`: WHY video dynamic range prioritizes `DV` > `HDR10+` > `HDR10` > `HDR`, WHY audio prefers Atmos/TrueHD/DTS-HD primary track, and how audio vs subtitle language codes are deduplicated independently.
  - `LibraryDefaultSeasonResolver`: WHY NextUp season takes precedence over first unwatched non-special season, and WHY `Specials` (`seasonNumber == 0`) is always sorted last.
  - `LibraryMediaDetailNotifier`: Optimistic Favorite / Played / Episode-Played update & exact rollback invariant on server failure, plus generation counter discarding stale async responses on rapid item switching.
  - `CatalogueMediaDetailNotifier` & `SeerrRequestMediaDialogWidget`: WHY `403` on `/service/radarr` or `/service/sonarr` gracefully degrades to default-profile submission (with 4K toggle if permitted) instead of surfacing an error; adaptive removal branching (`SeerrPermissionFlags.canDirectRemoveMedia`) and optional `/file` deletion ordering.
  - `OpenfinMobileBootstrap`: Cross-module Jellyfin cross-link bridging without horizontal `feature_catalogue` → `feature_library` coupling, reacting live to `section.detail.jellyfin_cross_link`.

---

## 7. Targeted Test Plan
- **Unit Tests (with `Context` / `Expected result` comments & `<method>_[<case>_]<expectedResult>` naming):**
  - `packages/openfin_core/test/data/services/preferences/persistent_media_detail_preferences_service_test.dart`:
    - `getMediaDetailPreferences_emptyStore_returnsAllEnabledDefaults`
    - `updateMediaDetailPreferences_audioAndSubtitleIndependent_persistsSeparately`
    - `updateMediaDetailPreferences_noChanges_returnsValidationFailure`
    - `getMediaDetailPreferences_corruptedJson_recoversDefaultsWithError`
    - `resetMediaDetailPreferences_restoresAllTenTogglesTrue`
  - `packages/openfin_core/test/domain/models/seerr/seerr_permission_flags_test.dart`:
    - `canDirectRemoveMedia_adminBitSet_returnsTrue`
    - `canDirectRemoveMedia_manageRequestsBitSet_returnsTrue`
    - `canDirectRemoveMedia_standardUser_returnsFalse`
    - `canRequest4k_movieOrTv4kBitSet_returnsTrue`
  - `packages/openfin_core/test/domain/registry/default_component_catalog_test.dart` (extend existing):
    - `buildRegistry_resolvesMediaDetailDefaultVariant`
  - `packages/openfin_connector_jellyfin/test/data/mappers/jellyfin_media_stream_parser_test.dart`:
    - `parseStreams_4kDolbyVisionAtmosAndLanguages_extractsAllBadgesSeparately`
    - `parseStreams_emptyStreams_returnsEmptySummary`
  - `packages/openfin_connector_jellyfin/test/data/services/dio_jellyfin_media_detail_service_test.dart`:
    - `getMediaDetail_validResponse_returnsMappedDetail`
    - `getSeriesSeasons_withSpecials_sortsSeasonZeroLast`
    - `toggleFavorite_offlineServer_returnsOfflineActionResult`
    - `togglePlayed_unauthorized_returnsSessionExpiredResult`
    - `findItemByExternalIds_matchingTmdbId_returnsCrossLinkMatch`
  - `packages/openfin_connector_seerr/test/data/services/dio_seerr_media_detail_service_test.dart`:
    - `getMovieDetail_validResponse_returnsMappedDetail`
    - `getArrServers_forbidden403_returnsUnauthorizedResult`
    - `createMediaRequest_validPayload_returnsCreatedRequest`
    - `deleteMedia_withDeleteFilesTrue_deletesFilesThenMediaRecord`
    - `createIssue_removalRequest_returnsSuccessActionResult`
  - `packages/features/feature_library/test/domain/library_default_season_resolver_test.dart`:
    - `resolveDefaultSeason_withNextUp_selectsNextUpSeason`
    - `resolveDefaultSeason_noNextUp_selectsFirstUnwatchedNonSpecialSeason`
    - `sortSeasons_placesSpecialsLast`
  - `packages/features/feature_catalogue/test/domain/catalogue_default_season_resolver_test.dart`:
    - `resolveDefaultSeason_withSpecialsAndSeasonOne_selectsSeasonOne`
- **Widget Tests (with `Context` / `Expected result` comments):**
  - `packages/openfin_design_system/test/components/media_detail/standard_poster_media_detail_widget_test.dart`:
    - `build_fullContract_rendersPosterPillsSynopsisActionBarAndEpisodes`
    - `build_reducedTransparencyEnabled_rendersWithoutBackdropFilter`
    - `collapsibleSynopsis_longText_togglesSeeMoreAndSeeLess`
    - `episodeCard_unreleasedEpisode_disablesWatchButtonAndShowsUpcoming`
  - `packages/features/feature_library/test/presentation/widgets/detail/library_media_detail_container_widget_test.dart`:
    - `build_pillPreferencesToggledLive_hidesAndShowsAudioAndSubtitlePillsIndependently`
    - `tapWatchAction_triggersPlaybackPlaceholderFeedback`
    - `tapFavoriteAndWatched_failureRevertsOptimisticStateAndShowsBanner`
    - `offlineError_rendersRetryPanelAndRecoversOnTap`
  - `packages/features/feature_catalogue/test/presentation/widgets/detail/catalogue_media_detail_container_widget_test.dart`:
    - `requestModal_arrServers403_fallsBackToDefaultProfileWithoutError`
    - `removeAction_adminUser_opensDirectDeleteDialogWithFileToggle`
    - `removeAction_standardUser_opensRemovalRequestIssueDialogWithNote`
    - `crossLinkFlag_toggledOffLive_hidesJellyfinBadgeAndOpenActionImmediately`
    - `detailErrorBoundary_throwingVariant_rendersFallbackWithoutCrashingShell`

---

## 8. Execution Order
1. **Step 1 (`openfin_core`):** Add constants, `MediaDetailDisplayPreferences` + service + startup hydration, `DefaultComponentCatalog` registration for `ComponentSlotIds.mediaDetail`, Jellyfin & Seerr Media Detail models/requests/services/unconfigured fallbacks, `SeerrPermissionFlags`, and barrel exports.
2. **Step 2 (`openfin_design_system`):** Add `GlassIconActionButtonWidget`, `LanguageCodeFlagResolver`, headless `MediaDetailContract` + pure-UI data models, atomic `media_detail/` widgets, `StandardPosterMediaDetailWidget`, and barrel exports.
3. **Step 3 (`openfin_connector_jellyfin` & `openfin_connector_seerr`):** Implement `DioJellyfinMediaDetailService` (with `JellyfinMediaStreamParser`) and `DioSeerrMediaDetailService` (with `403` handling, Arr profiles, request/cancel, adaptive removal/issue) + DTOs + mappers + barrel exports.
4. **Step 4 (`feature_settings`, `feature_library`, `feature_catalogue`):**
   - Add `mediaDetailPreferencesProvider` and flag/component labels in `feature_settings`.
   - Implement `LibraryMediaDetailNotifier`, `LibraryMediaDetailContractMapper`, `LibraryMediaDetailContainerWidget`, deep-link selection, and EN+FR l10n in `feature_library`.
   - Implement `CatalogueMediaDetailNotifier`, `CatalogueMediaDetailContractMapper`, `CatalogueMediaDetailContainerWidget`, Request/Admin-Delete/User-Removal dialogs, `section.detail.jellyfin_cross_link` manifest registration, and EN+FR l10n in `feature_catalogue`.
5. **Step 5 (`apps/openfin_mobile` & `docs/adr/`):** Wire services, preferences, active detail variant, Seerr user permissions, and cross-module Jellyfin lookup + *Open on Jellyfin* navigation in `OpenfinMobileBootstrap` & `openfinMobileRouterProvider`; author `docs/adr/0009-unified-media-detail-injection-and-cross-module-enrichment.md` and update all touched package `README.md` files.
6. **Step 6 (Tests & Quality Gate):** Write and execute all targeted unit & widget tests, verify `dart format`, `melos run analyze` (0 errors/warnings), and dependency boundaries.

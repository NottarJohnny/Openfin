# Implementation Plan — Media Detail Trailers: Ambient Background Preview & Fullscreen Watch Trailer (#39)

- **GitHub Issue:** [#39](https://github.com/NottarJohnny/Openfin/issues/39) *(spec fonctionnelle mise à jour)*
- **Draft PR:** [#44](https://github.com/NottarJohnny/Openfin/pull/44)
- **Branch / Worktree:** `feat/39-detail-media-trailers` → `../openfin-worktrees/feat-39-detail-media-trailers`

---

## 1. Architectural Impact & Dependencies

### Packages Created / Modified
No new workspace packages are required. The feature spans the following existing packages while preserving every strict Openfin layer boundary:

1. **`packages/openfin_core`** — Pure-Dart trailer domain models, Seerr trailer prioritization logic, `TrailerStreamResolverService`, `ExternalUrlLauncherService`, `AmbientTrailerPlaybackController` (shared pure-Dart state machine & lifecycle coordinator), `AmbientTrailerFocusCoordinator`, `OpenfinPlayerEngine.setVolume(...)` + `OpenPlayerMediaRequest` looping/volume/external-audio fields, `JellyfinMediaDetailService.getLocalTrailers(...)`, `SeerrMediaDetail` / `JellyfinMediaDetail` trailer fields, new `FeatureFlagIds`, `OpenfinRoutePaths.trailerPlayer`, `OpenfinErrorCodes`, and `OpenfinErrorLocalizationKeys`.
2. **`packages/openfin_connector_seerr`** — Parse `relatedVideos` in `SeerrMediaDetailDto` and map filtered `Trailer`/`Teaser` entries to `List<MediaTrailerSource>` in `SeerrMediaDetailMapper`.
3. **`packages/openfin_connector_jellyfin`** — Request `RemoteTrailers` in `DioJellyfinMediaDetailService.getMediaDetail`, parse `LocalTrailerCount` & `RemoteTrailers` in `JellyfinMediaDetailDto` / `JellyfinMediaDetailMapper`, add `JellyfinApiPaths.userItemLocalTrailers(...)`, and implement `DioJellyfinMediaDetailService.getLocalTrailers(...)` (read-only direct stream resolution with zero playback reporting).
4. **`packages/openfin_player`** — Add `youtube_explode_dart: ^2.3.10`; implement `YoutubeExplodeTrailerStreamResolverService` behind `openfin_core`'s `TrailerStreamResolverService`; extend `MediaKitPlayerEngine` with `setVolume(...)`, `PlaylistMode.single` looping, initial volume (`0.0`–`100.0`), and `externalAudioUrl` (`libmpv` `audio-file`) support for adaptive HD YouTube streams.
5. **`packages/openfin_design_system`** — Add pure-UI `MediaDetailAmbientHeaderWidget`, `MediaDetailMuteToggleWidget`, `MediaDetailAmbientHeaderData`; extend `MediaDetailContract`, `StandardPosterMediaDetailWidget` (header scroll-visibility notification & ambient header integration), `MediaDetailActionBarWidget` (optional labeled secondary CTA slot for **Watch Trailer**), and `PlayerHudContract` / `LiquidGlassPlayerHudWidget` / `PlayerTopBarWidget` / `PlayerBottomBarWidget` (trailer-mode subtitle badge + mute/unmute toggle). **Zero new dependencies; 100% decoupled from `openfin_player`, `media_kit`, and `openfin_core`.**
6. **`packages/features/feature_catalogue`** — Prioritize Seerr trailers by active app locale (`fr`/`en`), wire `CatalogueAmbientTrailerHostWidget` (thin Riverpod/lifecycle bridge over `openfin_core`'s `AmbientTrailerPlaybackController`), and expose the **Watch Trailer** action in `CatalogueMediaDetailContractMapper`.
7. **`packages/features/feature_library`** — Resolve Jellyfin trailers (Local Trailers first → Remote YouTube Trailers fallback) in `LibraryMediaDetailNotifier`, wire `LibraryAmbientTrailerHostWidget`, and expose the **Watch Trailer** action in `LibraryMediaDetailContractMapper`.
8. **`packages/features/feature_player`** — Add fullscreen `/trailer` experience (`TrailerPlayerPage`, `TrailerPlayerSessionNotifier`, `TrailerPlayerViewState`, `TrailerPlayerErrorRecoveryWidget`) reusing `LiquidGlassPlayerHudWidget` with audio enabled, landscape immersion, live `capability.detail.trailers` dismissal, and localized **Retry** / **Open Externally** / **Close** fallback.
9. **`packages/features/feature_settings`** — Register `capability.detail.trailers` and `detail.feature.background_trailer_autoplay` in `SettingsModuleManifest`, update `FeatureFlagLabelResolver` and EN/FR ARB strings, and add `MediaDetailTrailerSettingsSectionWidget` inside `SettingsComponentsMediaDetailTabWidget` (`Settings → UI Components → Media Detail`).
10. **`apps/openfin_mobile`** — Add `url_launcher: ^6.3.1`; implement `UrlLauncherExternalUrlService`; wire `YoutubeExplodeTrailerStreamResolverService`, `AmbientTrailerFocusCoordinator`, ambient video surface builders, and `/trailer` top-level `GoRoute` outside `ShellRoute` in `OpenfinMobileBootstrap` and `openfinMobileRouterProvider`; pause ambient trailers on Dock tab switch in `OpenfinModularShellPage` and prior to launching `/player` or `/trailer`.

### Dependency Graph Check
Confirmed **100% compliant** with `.agents/rules/architecture.md` and `tool/verify_dependency_boundaries.dart`:
- `openfin_core` → **0 internal deps**, **0 Flutter deps** (pure Dart).
- `openfin_design_system` → **0 internal deps** (`flutter`, `material_ui` only).
- `openfin_connector_seerr` / `openfin_connector_jellyfin` → `openfin_core` only.
- `openfin_player` → `openfin_core` only + `youtube_explode_dart: ^2.3.10`.
- `feature_catalogue`, `feature_library`, `feature_player`, `feature_settings` → `openfin_core` + `openfin_design_system` only (**zero** `feature_*` → `feature_*`, **zero** concrete `openfin_connector_*` or `openfin_player` imports).
- `apps/openfin_mobile` → Composition Root only + `url_launcher: ^6.3.1`.
- All cross-package imports remain strictly barrel-only (`package:<pkg>/<pkg>.dart`).

### ADR Required
- **Yes** — Create the next sequential ADR (`docs/adr/NNNN-hybrid-media-trailer-playback.md`) documenting:
  1. Why hybrid native stream extraction (`youtube_explode_dart` + `media_kit`) was chosen over embedded WebView/YouTube iframe chrome.
  2. Adaptive HD YouTube playback (`videoOnly` + `audioOnly` via `libmpv` `audio-file` vs `muxed` fallback) and tiered failure fallbacks (silent backdrop fallback in ambient header; **Retry** + **Open Externally** via `url_launcher` in fullscreen).
  3. Structural Jellyfin watch-status invariance (compile-time exclusion of `JellyfinPlaybackService` from all trailer controllers).

---

## 2. Core Contracts (Requests & Results)

### Requests (`BaseRequest` subclasses in `packages/openfin_core`)
1. **`GetJellyfinLocalTrailersRequest`** (`packages/openfin_core/lib/src/domain/requests/jellyfin/get_jellyfin_local_trailers_request.dart`)
   - Extends `BaseRequest` (`actionType: ResultActionType.fetch`).
   - Fields: `serverUrl`, `userId`, `deviceId`, `accessToken`, `itemId`, optional `correlationId`, `serverId`.
   - Validation: HTTPS-only via `OpenfinServerUrlValidator`, non-empty credentials, safe non-empty `itemId`.
2. **`ResolveTrailerStreamRequest`** (`packages/openfin_core/lib/src/domain/requests/trailer/resolve_trailer_stream_request.dart`)
   - Extends `BaseRequest` (`actionType: ResultActionType.fetch`).
   - Fields: `trailer` (`MediaTrailerSource`), `preferAudioStream` (`bool`, default `true`), `maxVideoHeight` (`int`, default `720` for ambient / `1080` for fullscreen), optional `correlationId`, `serverId`.
   - Validation: non-empty stream/video key and valid HTTPS URL when `origin == MediaTrailerOrigin.jellyfinLocal`.
3. **`LaunchExternalUrlRequest`** (`packages/openfin_core/lib/src/domain/requests/platform/launch_external_url_request.dart`)
   - Extends `BaseRequest` (`actionType: ResultActionType.command`).
   - Fields: `url` (`String`), optional `correlationId`, `serverId`.
   - Validation: must parse as an `https://` URI.
4. **`SetPlayerEngineVolumeRequest`** (`packages/openfin_core/lib/src/domain/requests/player/set_player_engine_volume_request.dart`)
   - Extends `BaseRequest` (`actionType: ResultActionType.command`).
   - Fields: `volume` (`double`, valid range `0.0`–`100.0` where `0.0` = muted, `100.0` = full engine gain).
5. **`OpenPlayerMediaRequest` (Modified)** (`packages/openfin_core/lib/src/domain/requests/player/open_player_media_request.dart`)
   - Adds backwards-compatible optional fields: `initialVolume` (`100.0`), `loop` (`false`), `externalAudioUrl` (`String?`).

### Service Contracts & Return Results (`BaseResult` subclasses)
- `JellyfinMediaDetailService.getLocalTrailers(GetJellyfinLocalTrailersRequest request)` → `Future<CollectionResult<MediaTrailerSource>>`
- `TrailerStreamResolverService.resolveTrailerStream(ResolveTrailerStreamRequest request)` → `Future<ObjectResult<ResolvedTrailerStream>>`
- `ExternalUrlLauncherService.launchExternalUrl(LaunchExternalUrlRequest request)` → `Future<ActionResult>`
- `OpenfinPlayerEngine.setVolume(SetPlayerEngineVolumeRequest request)` → `Future<ActionResult>`

### Jellyfin Watch-Status Invariance Guarantee
- `DioJellyfinMediaDetailService.getLocalTrailers` queries `GET Users/{userId}/Items/{itemId}/LocalTrailers` and builds a read-only Direct Play URL (`Videos/{trailerItemId}/stream?Static=true&MediaSourceId={sourceId}&api_key={accessToken}` with `Authorization` header).
- Neither `AmbientTrailerPlaybackController` nor `TrailerPlayerSessionNotifier` injects, imports, or invokes `JellyfinPlaybackService`.
- Consequently, `POST Sessions/Playing`, `POST Sessions/Playing/Progress`, and `POST Sessions/Playing/Stopped` are **never called** for any trailer playback.

---

## 3. Exact File & Class Inventory (1 Class Per File)

### `packages/openfin_core`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/trailer/media_trailer_origin.dart` | `MediaTrailerOrigin` | Enum distinguishing `jellyfinLocal` vs `youtube`. |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/trailer/media_trailer_kind.dart` | `MediaTrailerKind` | Enum distinguishing `trailer` vs `teaser`. |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/trailer/media_trailer_source.dart` | `MediaTrailerSource` | Immutable trailer candidate entity (`id`, `origin`, `kind`, `name`, `isOfficial`, `languageCode`, `youtubeVideoKey`, `directStreamUrl`, `httpHeaders`, `externalLaunchUrl`). |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/trailer/resolved_trailer_stream.dart` | `ResolvedTrailerStream` | Immutable resolved playable stream (`videoStreamUrl`, optional `audioStreamUrl`, `httpHeaders`, `externalLaunchUrl`, `origin`). |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/trailer/trailer_playback_intent.dart` | `TrailerPlaybackIntent` | Typed navigation handoff payload passed to `/trailer` (`mediaTitle`, `trailer`, optional `backdropUrl`). |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/trailer/seerr_trailer_prioritizer.dart` | `SeerrTrailerPrioritizer` | Pure-Dart 8-tier prioritizer (Official `Trailer` active locale → Any `Trailer` active locale → Official `Trailer` generic → Any `Trailer` generic → Official `Teaser` active locale → Any `Teaser` active locale → Official `Teaser` generic → Any `Teaser` generic). |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/trailer/ambient_trailer_playback_status.dart` | `AmbientTrailerPlaybackStatus` | Enum (`idle`, `settling`, `resolving`, `playing`, `paused`, `failed`). |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/trailer/ambient_trailer_playback_state.dart` | `AmbientTrailerPlaybackState` | Immutable snapshot of active ambient trailer playback (`status`, `isVideoReady`, `isMuted`, `activeTrailerKey`). |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/jellyfin/get_jellyfin_local_trailers_request.dart` | `GetJellyfinLocalTrailersRequest` | Typed `BaseRequest` for `GET Users/{userId}/Items/{itemId}/LocalTrailers`. |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/trailer/resolve_trailer_stream_request.dart` | `ResolveTrailerStreamRequest` | Typed `BaseRequest` for resolving a `MediaTrailerSource` into direct stream URL(s). |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/platform/launch_external_url_request.dart` | `LaunchExternalUrlRequest` | Typed `BaseRequest` for launching an HTTPS external URL (`url_launcher`). |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/player/set_player_engine_volume_request.dart` | `SetPlayerEngineVolumeRequest` | Typed `BaseRequest` for setting `OpenfinPlayerEngine` volume (`0.0`–`100.0`). |
| CREATE | `openfin_core/domain` | `lib/src/domain/services/trailer/trailer_stream_resolver_service.dart` | `TrailerStreamResolverService` | Pure-Dart service interface resolving `MediaTrailerSource` → `ObjectResult<ResolvedTrailerStream>`. |
| CREATE | `openfin_core/domain` | `lib/src/domain/services/platform/external_url_launcher_service.dart` | `ExternalUrlLauncherService` | Pure-Dart service interface launching external HTTPS URLs → `ActionResult`. |
| CREATE | `openfin_core/data` | `lib/src/data/services/trailer/unconfigured_trailer_stream_resolver_service.dart` | `UnconfiguredTrailerStreamResolverService` | Safe fallback returning `trailerResolverNotConfigured` failure. |
| CREATE | `openfin_core/data` | `lib/src/data/services/platform/noop_external_url_launcher_service.dart` | `NoopExternalUrlLauncherService` | Safe fallback returning `externalUrlLaunchUnsupported` failure. |
| CREATE | `openfin_core/data` | `lib/src/data/services/trailer/ambient_trailer_focus_coordinator.dart` | `AmbientTrailerFocusCoordinator` | Pure-Dart broadcast bus allowing Dock tab switches, `/player`, and `/trailer` launches to immediately suspend all active ambient trailers. |
| CREATE | `openfin_core/data` | `lib/src/data/services/trailer/ambient_trailer_playback_controller.dart` | `AmbientTrailerPlaybackController` | Shared pure-Dart state machine managing `900 ms` settle timer, generation-guarded rapid item switching, mute reset on item change, viewport visibility pause/resume, app lifecycle pause/resume, Reduced Motion suppression, live flag hot-toggling, and silent backdrop fallback on error. |
| MODIFY | `openfin_core/domain` | `lib/src/domain/constants/feature_flag_ids.dart` | `FeatureFlagIds` | Add `capabilityDetailTrailers = 'capability.detail.trailers'` and `detailFeatureBackgroundTrailerAutoplay = 'detail.feature.background_trailer_autoplay'`. |
| MODIFY | `openfin_core/domain` | `lib/src/domain/constants/openfin_route_paths.dart` | `OpenfinRoutePaths` | Add `trailerPlayer = '/trailer'`. |
| MODIFY | `openfin_core/domain` | `lib/src/domain/constants/openfin_error_codes.dart` | `OpenfinErrorCodes` | Add `trailerResolverNotConfigured`, `trailerStreamResolutionFailed`, `trailerStreamRestricted`, `externalUrlLaunchFailed`, `externalUrlLaunchUnsupported`, `playerInvalidVolume`. |
| MODIFY | `openfin_core/domain` | `lib/src/domain/constants/openfin_error_localization_keys.dart` | `OpenfinErrorLocalizationKeys` | Add matching localization keys for all 6 new error codes. |
| MODIFY | `openfin_core/domain` | `lib/src/domain/models/seerr/seerr_media_detail.dart` | `SeerrMediaDetail` | Add unmodifiable `List<MediaTrailerSource> trailers` field (default empty). |
| MODIFY | `openfin_core/domain` | `lib/src/domain/models/jellyfin/jellyfin_media_detail.dart` | `JellyfinMediaDetail` | Add `int localTrailerCount` (default `0`) and unmodifiable `List<MediaTrailerSource> remoteTrailers` (default empty). |
| MODIFY | `openfin_core/domain` | `lib/src/domain/services/jellyfin/jellyfin_media_detail_service.dart` | `JellyfinMediaDetailService` | Add `getLocalTrailers(GetJellyfinLocalTrailersRequest request)`. |
| MODIFY | `openfin_core/data` | `lib/src/data/services/jellyfin/unconfigured_jellyfin_media_detail_service.dart` | `UnconfiguredJellyfinMediaDetailService` | Implement `getLocalTrailers` returning `_notConfiguredError`. |
| MODIFY | `openfin_core/domain` | `lib/src/domain/requests/player/open_player_media_request.dart` | `OpenPlayerMediaRequest` | Add optional `initialVolume` (`100.0`), `loop` (`false`), `externalAudioUrl` (`null`). |
| MODIFY | `openfin_core/domain` | `lib/src/domain/services/player/openfin_player_engine.dart` | `OpenfinPlayerEngine` | Add `setVolume(SetPlayerEngineVolumeRequest request)`. |
| MODIFY | `openfin_core/data` | `lib/src/data/services/player/unconfigured_openfin_player_engine.dart` | `UnconfiguredOpenfinPlayerEngine` | Implement `setVolume` returning `_notConfiguredError`. |
| MODIFY | `openfin_core` | `lib/openfin_core.dart` | Barrel export | Export all newly created public symbols. |

### `packages/openfin_connector_seerr`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `openfin_connector_seerr/data` | `lib/src/data/dtos/seerr_related_video_dto.dart` | `SeerrRelatedVideoDto` | Parses a single entry from Seerr `relatedVideos[]` (`url`, `key`, `name`, `type`, `site`, `official`, `iso_639_1`). |
| CREATE | `openfin_connector_seerr/data` | `lib/src/data/mappers/seerr_related_video_mapper.dart` | `SeerrRelatedVideoMapper` | Filters to YouTube `Trailer`/`Teaser` entries, extracts canonical video keys and watch URLs, and maps to `List<MediaTrailerSource>`. |
| MODIFY | `openfin_connector_seerr/data` | `lib/src/data/dtos/seerr_media_detail_dto.dart` | `SeerrMediaDetailDto` | Parse `relatedVideos` into `List<SeerrRelatedVideoDto>`. |
| MODIFY | `openfin_connector_seerr/data` | `lib/src/data/mappers/seerr_media_detail_mapper.dart` | `SeerrMediaDetailMapper` | Populate `SeerrMediaDetail.trailers` via `SeerrRelatedVideoMapper`. |

### `packages/openfin_connector_jellyfin`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `openfin_connector_jellyfin/data` | `lib/src/data/dtos/jellyfin_remote_trailer_dto.dart` | `JellyfinRemoteTrailerDto` | Parses a `RemoteTrailers[]` entry (`Url`, `Name`). |
| CREATE | `openfin_connector_jellyfin/data` | `lib/src/data/dtos/jellyfin_local_trailer_dto.dart` | `JellyfinLocalTrailerDto` | Parses an item from `GET Users/{userId}/Items/{itemId}/LocalTrailers` (`Id`, `Name`, `MediaSources`). |
| CREATE | `openfin_connector_jellyfin/data` | `lib/src/data/mappers/jellyfin_trailer_mapper.dart` | `JellyfinTrailerMapper` | Maps `JellyfinLocalTrailerDto` to Direct Play `MediaTrailerSource` (with subpath-safe `Videos/{id}/stream?Static=true` URL + auth headers) and `JellyfinRemoteTrailerDto` to YouTube `MediaTrailerSource`. |
| MODIFY | `openfin_connector_jellyfin/data` | `lib/src/data/client/jellyfin_api_paths.dart` | `JellyfinApiPaths` | Add `userItemLocalTrailers(String userId, String itemId)`. |
| MODIFY | `openfin_connector_jellyfin/data` | `lib/src/data/dtos/jellyfin_media_detail_dto.dart` | `JellyfinMediaDetailDto` | Parse `LocalTrailerCount` and `RemoteTrailers[]`. |
| MODIFY | `openfin_connector_jellyfin/data` | `lib/src/data/mappers/jellyfin_media_detail_mapper.dart` | `JellyfinMediaDetailMapper` | Populate `localTrailerCount` and `remoteTrailers` on `JellyfinMediaDetail`. |
| MODIFY | `openfin_connector_jellyfin/data` | `lib/src/data/services/dio_jellyfin_media_detail_service.dart` | `DioJellyfinMediaDetailService` | Append `RemoteTrailers` to `_detailFields`; implement `getLocalTrailers(...)`. |

### `packages/openfin_player`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `openfin_player/data` | `lib/src/data/youtube_stream_manifest_gateway.dart` | `YoutubeStreamManifestGateway` | Thin injectable wrapper interface around `YoutubeExplode` manifest fetching for 100% deterministic unit testing. |
| CREATE | `openfin_player/data` | `lib/src/data/youtube_explode_manifest_gateway.dart` | `YoutubeExplodeManifestGateway` | Concrete `youtube_explode_dart` implementation fetching `StreamManifest` and closing client cleanly. |
| CREATE | `openfin_player/data` | `lib/src/data/youtube_explode_trailer_stream_resolver_service.dart` | `YoutubeExplodeTrailerStreamResolverService` | Implements `TrailerStreamResolverService`: passes through `jellyfinLocal` directly; resolves YouTube streams (preferring `>= 720p` muxed, else adaptive `<= maxVideoHeight` `videoOnly` + best `audioOnly`, else best `muxed`), mapping age-restriction/unavailability/timeout into structured `OpenfinError`. |
| MODIFY | `openfin_player/data` | `lib/src/data/media_kit_player_engine.dart` | `MediaKitPlayerEngine` | Apply `request.loop` (`PlaylistMode.single`/`none`), `request.initialVolume`, `request.externalAudioUrl` (`audio-file` property, cleared on normal opens), and implement `setVolume(SetPlayerEngineVolumeRequest)`. |
| MODIFY | `openfin_player` | `lib/openfin_player.dart` | Barrel export | Export `YoutubeExplodeTrailerStreamResolverService`, `YoutubeStreamManifestGateway`, `YoutubeExplodeManifestGateway`. |
| MODIFY | `openfin_player` | `pubspec.yaml` | Dependencies | Add `youtube_explode_dart: ^2.3.10`. |

### `packages/openfin_design_system`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `openfin_design_system/components` | `lib/src/components/media_detail/media_detail_ambient_header_data.dart` | `MediaDetailAmbientHeaderData` | Pure-UI immutable contract for the ambient trailer header (`ambientVideoWidget`, `isVideoVisible`, `isMuted`, `showMuteToggle`, `muteTooltip`, `unmuteTooltip`, `onToggleMute`, `onHeaderVisibilityChanged`). |
| CREATE | `openfin_design_system/components` | `lib/src/components/media_detail/media_detail_mute_toggle_widget.dart` | `MediaDetailMuteToggleWidget` | Reusable compact circular Glass Mute/Unmute toggle (**0 `BackdropFilter` layers** over video; calibrated translucent fill + luminous rim; high-contrast opaque fallback under Reduced Transparency; `>= 44dp` touch target; WCAG AA contrast). |
| CREATE | `openfin_design_system/components` | `lib/src/components/media_detail/media_detail_ambient_header_widget.dart` | `MediaDetailAmbientHeaderWidget` | Reusable `16:9` cinematic header rendering static `backdropUrl` with `AnimatedOpacity` crossfade into injected `ambientVideoWidget`, clipped cleanly to pane/header `BorderRadius`, overlaid with `GlassReadabilityScrimWidget` (0 blur) and `MediaDetailMuteToggleWidget`. |
| MODIFY | `openfin_design_system/components` | `lib/src/components/media_detail/media_detail_contract.dart` | `MediaDetailContract` | Add optional `ambientTrailerHeader` (`MediaDetailAmbientHeaderData?`) and `secondaryLabeledActions` (`List<MediaDetailActionData>`, used for **Watch Trailer**). |
| MODIFY | `openfin_design_system/components` | `lib/src/components/media_detail/media_detail_action_bar_widget.dart` | `MediaDetailActionBarWidget` | Render `secondaryLabeledActions` (`GlassActionButtonWidget(variant: GlassButtonVariant.secondary)`) cleanly beside `primaryAction` and icon buttons. |
| MODIFY | `openfin_design_system/components` | `lib/src/components/media_detail/standard_poster_media_detail_widget.dart` | `StandardPosterMediaDetailWidget` | Render `MediaDetailAmbientHeaderWidget` above/behind header when `backdropUrl != null || ambientTrailerHeader != null`; attach `NotificationListener<ScrollNotification>` emitting `onHeaderVisibilityChanged(bool)`. |
| MODIFY | `openfin_design_system/components` | `lib/src/components/player/player_hud_contract.dart` | `PlayerHudContract` | Add optional `subtitleBadgeLabel`, `isMinimalTrailerMode` (`false`), `isMuted` (`false`), `muteTooltip`, `unmuteTooltip`, `onToggleMute`. |
| MODIFY | `openfin_design_system/components` | `lib/src/components/player/player_top_bar_widget.dart` | `PlayerTopBarWidget` | Render optional compact `GlassStatusBadgeWidget` (`Trailer` / `Bande-annonce`) beside title and hide Lock/PiP when `isMinimalTrailerMode == true`. |
| MODIFY | `openfin_design_system/components` | `lib/src/components/player/player_bottom_bar_widget.dart` | `PlayerBottomBarWidget` | In `isMinimalTrailerMode`, render compact Mute/Unmute round button instead of Quality/Audio/Subtitles/More popovers. |
| MODIFY | `openfin_design_system/components` | `lib/src/components/player/liquid_glass_player_hud_widget.dart` | `LiquidGlassPlayerHudWidget` | Forward trailer-mode fields from `PlayerHudContract` to `PlayerTopBarWidget` and `PlayerBottomBarWidget`. |
| MODIFY | `openfin_design_system` | `lib/openfin_design_system.dart` | Barrel export | Export `MediaDetailAmbientHeaderData`, `MediaDetailAmbientHeaderWidget`, `MediaDetailMuteToggleWidget`. |

### `packages/features/feature_catalogue`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `feature_catalogue/presentation` | `lib/src/presentation/providers/catalogue_open_trailer_callback_provider.dart` | `catalogueOpenTrailerCallbackProvider` | Overridable Riverpod callback launching fullscreen `/trailer` with `TrailerPlaybackIntent`. |
| CREATE | `feature_catalogue/presentation` | `lib/src/presentation/providers/catalogue_ambient_trailer_dependencies_provider.dart` | `catalogueAmbientTrailerDependenciesProvider` | Overridable Riverpod record injecting `TrailerStreamResolverService`, `OpenfinPlayerEngineFactory`, `AmbientTrailerFocusCoordinator`, and ambient video surface builder. |
| CREATE | `feature_catalogue/presentation` | `lib/src/presentation/widgets/detail/catalogue_ambient_trailer_host_widget.dart` | `CatalogueAmbientTrailerHostWidget` | Thin stateful lifecycle bridge owning `AmbientTrailerPlaybackController`, observing `WidgetsBindingObserver`, `context.isReducedMotionActive`, live trailer flags, and emitting `MediaDetailAmbientHeaderData`. |
| MODIFY | `feature_catalogue/domain` | `lib/src/domain/catalogue_feature_flags_state.dart` | `CatalogueFeatureFlagsState` | Add `isDetailTrailersEnabled` and `isBackgroundTrailerAutoplayEnabled`. |
| MODIFY | `feature_catalogue/presentation` | `lib/src/presentation/widgets/detail/catalogue_media_detail_contract_mapper.dart` | `CatalogueMediaDetailContractMapper` | Add **Watch Trailer** action to `secondaryLabeledActions` when a prioritized trailer exists and `capability.detail.trailers` is enabled; attach `ambientTrailerHeader`. |
| MODIFY | `feature_catalogue/presentation` | `lib/src/presentation/widgets/detail/catalogue_media_detail_container_widget.dart` | `CatalogueMediaDetailContainerWidget` | Resolve prioritized trailer via `SeerrTrailerPrioritizer`, wrap detail with `CatalogueAmbientTrailerHostWidget`, pause ambient playback before launching fullscreen trailer. |
| MODIFY | `feature_catalogue/l10n` | `lib/src/l10n/feature_catalogue_en.arb` & `_fr.arb` | Localizations | Add **Watch Trailer** button label and Mute/Unmute tooltips (EN + FR). |
| MODIFY | `feature_catalogue` | `lib/feature_catalogue.dart` | Barrel export | Export new providers. |

### `packages/features/feature_library`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `feature_library/presentation` | `lib/src/presentation/providers/library_open_trailer_callback_provider.dart` | `libraryOpenTrailerCallbackProvider` | Overridable Riverpod callback launching fullscreen `/trailer` with `TrailerPlaybackIntent`. |
| CREATE | `feature_library/presentation` | `lib/src/presentation/providers/library_ambient_trailer_dependencies_provider.dart` | `libraryAmbientTrailerDependenciesProvider` | Overridable Riverpod record injecting `TrailerStreamResolverService`, `OpenfinPlayerEngineFactory`, `AmbientTrailerFocusCoordinator`, and ambient video surface builder. |
| CREATE | `feature_library/presentation` | `lib/src/presentation/widgets/detail/library_ambient_trailer_host_widget.dart` | `LibraryAmbientTrailerHostWidget` | Thin stateful lifecycle bridge owning `AmbientTrailerPlaybackController` for Jellyfin detail views. |
| MODIFY | `feature_library/presentation` | `lib/src/presentation/providers/library_feature_flags_provider.dart` | `libraryFeatureFlagsProvider` | Add `isDetailTrailersEnabled` and `isBackgroundTrailerAutoplayEnabled`. |
| MODIFY | `feature_library/presentation` | `lib/src/presentation/providers/library_media_detail_view_state.dart` | `LibraryMediaDetailViewState` | Add `MediaTrailerSource? resolvedTrailer`. |
| MODIFY | `feature_library/presentation` | `lib/src/presentation/providers/library_media_detail_notifier.dart` | `LibraryMediaDetailNotifier` | Resolve Jellyfin trailer when `isDetailTrailersEnabled` is true: fetch `getLocalTrailers` when `localTrailerCount > 0` (falling back silently to `remoteTrailers.firstOrNull` on empty/error), and react live when `capability.detail.trailers` toggles ON/OFF. |
| MODIFY | `feature_library/presentation` | `lib/src/presentation/widgets/detail/library_media_detail_contract_mapper.dart` | `LibraryMediaDetailContractMapper` | Add **Watch Trailer** action to `secondaryLabeledActions` when `resolvedTrailer != null` and `isDetailTrailersEnabled`; attach `ambientTrailerHeader`. |
| MODIFY | `feature_library/presentation` | `lib/src/presentation/widgets/detail/library_media_detail_container_widget.dart` | `LibraryMediaDetailContainerWidget` | Wire `LibraryAmbientTrailerHostWidget` and pause ambient trailer before launching main playback or fullscreen trailer. |
| MODIFY | `feature_library/l10n` | `lib/src/l10n/feature_library_en.arb` & `_fr.arb` | Localizations | Add **Watch Trailer** button label and Mute/Unmute tooltips (EN + FR). |
| MODIFY | `feature_library` | `lib/feature_library.dart` | Barrel export | Export new providers. |

### `packages/features/feature_player`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `feature_player/domain` | `lib/src/domain/trailer_player_error_kind.dart` | `TrailerPlayerErrorKind` | Enum (`streamUnavailable`, `restricted`, `networkUnavailable`, `unauthorized`). |
| CREATE | `feature_player/presentation` | `lib/src/presentation/providers/trailer_stream_resolver_service_provider.dart` | `trailerStreamResolverServiceProvider` | Overridable provider for `TrailerStreamResolverService`. |
| CREATE | `feature_player/presentation` | `lib/src/presentation/providers/external_url_launcher_service_provider.dart` | `externalUrlLauncherServiceProvider` | Overridable provider for `ExternalUrlLauncherService`. |
| CREATE | `feature_player/presentation` | `lib/src/presentation/providers/trailer_capability_enabled_provider.dart` | `trailerCapabilityEnabledProvider` | Overridable boolean provider reflecting live `capability.detail.trailers` state. |
| CREATE | `feature_player/presentation` | `lib/src/presentation/state/trailer_player_view_state.dart` | `TrailerPlayerViewState` | Immutable state for fullscreen trailer playback. |
| CREATE | `feature_player/presentation` | `lib/src/presentation/providers/trailer_player_session_notifier.dart` | `TrailerPlayerSessionNotifier` | Orchestrates fullscreen trailer stream resolution, audio-enabled playback, play/pause/seek/mute, 5s HUD auto-hide, wakelock, app lifecycle background-pause, retry, and external URL fallback. **Zero reference to `JellyfinPlaybackService`.** |
| CREATE | `feature_player/presentation` | `lib/src/presentation/widgets/trailer_player_error_recovery_widget.dart` | `TrailerPlayerErrorRecoveryWidget` | Reusable localized Liquid Glass error notice for fullscreen trailer failures with **Retry**, conditional **Open Externally**, conditional **Open Settings**, **Close**, and inline feedback if external launch fails. |
| CREATE | `feature_player/presentation` | `lib/src/presentation/pages/trailer_player_page.dart` | `TrailerPlayerPage` | Fullscreen trailer player page supporting landscape rotation, immersive chrome restoration on exit, live `capability.detail.trailers` auto-close, `LiquidGlassPlayerHudWidget` in trailer mode, and `TrailerPlayerErrorRecoveryWidget`. |
| MODIFY | `feature_player/l10n` | `lib/src/l10n/feature_player_en.arb` & `_fr.arb` | Localizations | Add trailer badge, mute/unmute tooltips, trailer error titles/messages, **Open Externally** button, and external-launch failure notice (EN + FR). |
| MODIFY | `feature_player` | `lib/feature_player.dart` | Barrel export | Export `TrailerPlayerPage`, `TrailerPlayerSessionNotifier`, `TrailerPlayerViewState`, `TrailerPlayerErrorKind`, and new providers. |

### `packages/features/feature_settings`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `feature_settings/presentation` | `lib/src/presentation/widgets/components/media_detail_trailer_settings_section_widget.dart` | `MediaDetailTrailerSettingsSectionWidget` | Reusable Settings section rendered inside **Settings → UI Components → Media Detail** exposing the live `detail.feature.background_trailer_autoplay` switch (locked/unavailable when `capability.detail.trailers` is OFF). |
| MODIFY | `feature_settings/module` | `lib/src/module/settings_module_manifest.dart` | `SettingsModuleManifest` | Register `FeatureFlagIds.capabilityDetailTrailers` and `FeatureFlagIds.detailFeatureBackgroundTrailerAutoplay` (`dependsOnFlags: [capabilityDetailTrailers]`). |
| MODIFY | `feature_settings/l10n` | `lib/src/l10n/feature_flag_label_resolver.dart` | `FeatureFlagLabelResolver` | Map title & description keys for both new trailer feature flags. |
| MODIFY | `feature_settings/presentation` | `lib/src/presentation/widgets/components/settings_components_media_detail_tab_widget.dart` | `SettingsComponentsMediaDetailTabWidget` | Mount `MediaDetailTrailerSettingsSectionWidget` in the Media Detail tab and reset `detail.feature.background_trailer_autoplay` on Reset to Defaults. |
| MODIFY | `feature_settings/l10n` | `lib/src/l10n/feature_settings_en.arb` & `_fr.arb` | Localizations | Add EN + FR titles, descriptions, and section headers for both trailer flags. |

### `apps/openfin_mobile`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `openfin_mobile/data` | `lib/src/data/url_launcher_external_url_service.dart` | `UrlLauncherExternalUrlService` | Concrete `ExternalUrlLauncherService` backed by `url_launcher` (`LaunchMode.externalApplication`), validating HTTPS URLs and returning structured `ActionResult`. |
| CREATE | `openfin_mobile/providers` | `lib/src/presentation/providers/ambient_trailer_focus_coordinator_provider.dart` | `ambientTrailerFocusCoordinatorProvider` | Composition-root Riverpod provider owning the shared `AmbientTrailerFocusCoordinator` instance. |
| MODIFY | `openfin_mobile/app` | `lib/src/app/openfin_mobile_bootstrap.dart` | `OpenfinMobileBootstrap` | Wire `YoutubeExplodeTrailerStreamResolverService`, `UrlLauncherExternalUrlService`, `AmbientTrailerFocusCoordinator`, ambient video surface builders, trailer open callbacks, and live trailer flag bridges. |
| MODIFY | `openfin_mobile/navigation` | `lib/src/navigation/openfin_mobile_router_provider.dart` | `openfinMobileRouterProvider` | Register top-level `/trailer` `GoRoute` outside `ShellRoute` guarded by `capability.detail.trailers` and wrapped in `ModuleErrorBoundaryWidget`. |
| MODIFY | `openfin_mobile/presentation` | `lib/src/presentation/pages/openfin_modular_shell_page.dart` | `OpenfinModularShellPage` | Call `ambientTrailerFocusCoordinator.notifyFocusLost()` whenever the user switches Floating Glass Dock tabs. |
| MODIFY | `openfin_mobile` | `pubspec.yaml` | Dependencies | Add `url_launcher: ^6.3.1`. |

---

## 4. Plugins, Feature Flags & UI Slots

1. **`capability.detail.trailers`** (`FeatureFlagScope.capability`, `permanent`, default `true`)
   - **ON → OFF:** Stops & disposes ambient trailers, cancels timers, hides Mute/Unmute & **Watch Trailer** CTA, suppresses trailer network calls, locks `detail.feature.background_trailer_autoplay` in Settings, and closes any open fullscreen `TrailerPlayerPage`.
   - **OFF → ON:** Restores trailer discovery, **Watch Trailer** CTA, Settings toggle, and ambient settle-and-play flow.
2. **`detail.feature.background_trailer_autoplay`** (`FeatureFlagScope.capability`, `permanent`, default `true`, `dependsOnFlags: [capability.detail.trailers]`)
   - Surfaced in **Settings → Modules & Feature Flags** AND **Settings → UI Components → Media Detail**.
   - **ON → OFF:** Stops ambient playback, releases resources, hides Mute/Unmute toggle, reverts to static `16:9` backdrop; **Watch Trailer** CTA remains active.
   - **OFF → ON:** Starts the `900 ms` settle delay and crossfades into muted looping playback (if OS Reduced Motion is off).

---

## 5. Glass Design System, Reusable Components & Localization (EN + FR)

- **Glass Blur Budget (`<= 2` active `BackdropFilter` layers):**
  - Detail view: Detail Glass pane (1) + Floating Glass Dock (2) + **0 extra blur layers over ambient video** (`GlassReadabilityScrimWidget` is a GPU-cheap `LinearGradient`; `MediaDetailMuteToggleWidget` uses `enableBlur: false`).
  - Fullscreen trailer player: `0` blur when HUD hidden; `1` disjoint HUD layer when visible.
- **Lifecycle & Accessibility:** `900 ms` settle delay, monotonic `_generation` counter for rapid Master-Detail switching, mute always resets to `true` on item change, `ClipRRect` pane clipping, scroll-visibility pause/resume, `WidgetsBindingObserver` background pause, `AmbientTrailerFocusCoordinator` on Dock switch / `/player` / `/trailer`, Reduced Motion suppression, Reduced Transparency opaque high-contrast surfaces.
- **Localization (`en` + `fr`):** 22 new keys across `feature_catalogue`, `feature_library`, `feature_player`, and `feature_settings` (zero hardcoded strings).

---

## 6. Documentation Plan
- Update `README.md` in all 9 modified packages (`openfin_core`, `openfin_connector_seerr`, `openfin_connector_jellyfin`, `openfin_player`, `openfin_design_system`, `feature_catalogue`, `feature_library`, `feature_player`, `feature_settings`).
- Create ADR `docs/adr/NNNN-hybrid-media-trailer-playback.md`.
- Detailed inline `WHY` + flow comments on: `SeerrTrailerPrioritizer`, `YoutubeExplodeTrailerStreamResolverService`, `AmbientTrailerPlaybackController`, `MediaKitPlayerEngine.openMedia`, and `TrailerPlayerSessionNotifier`.

---

## 7. Targeted Test Plan

### Unit Tests
1. `packages/openfin_core/test/domain/models/trailer/seerr_trailer_prioritizer_test.dart` (8-tier priority, locale match, generic fallback, teaser fallback, empty list).
2. `packages/openfin_core/test/data/services/trailer/ambient_trailer_playback_controller_test.dart` (settle delay, rapid switch timer cancellation + mute reset, mute toggle, Reduced Motion, live autoplay toggle OFF, scroll visibility pause/resume, silent error fallback, focus coordinator pause).
3. `packages/openfin_connector_seerr/test/data/mappers/seerr_related_video_mapper_test.dart` (filtering non-trailer clips, watch/short YouTube URL key extraction).
4. `packages/openfin_connector_jellyfin/test/data/services/dio_jellyfin_media_detail_service_test.dart` (`getLocalTrailers` direct stream resolution without playback reporting; `LocalTrailerCount` & `RemoteTrailers` parsing).
5. `packages/openfin_player/test/data/youtube_explode_trailer_stream_resolver_service_test.dart` (Jellyfin pass-through, muxed HD, adaptive `videoOnly + audioOnly`, restricted error mapping).
6. `packages/features/feature_library/test/presentation/providers/library_media_detail_notifier_test.dart` (local-over-remote priority, silent fallback on local error, skipping fetch when flag disabled).
7. `packages/features/feature_player/test/presentation/providers/trailer_player_session_notifier_test.dart` (audio-enabled playback without Jellyfin progress reporting, restricted error with external URL, launcher failure notice).

### Widget Tests
1. `packages/openfin_design_system/test/components/media_detail/media_detail_ambient_header_widget_test.dart` (static backdrop when hidden, Mute/Unmute toggle + 0 extra `BackdropFilter`s when visible, Reduced Transparency opaque style).
2. `packages/features/feature_player/test/presentation/pages/trailer_player_page_test.dart` (Retry/Open Externally/Close on YouTube error, no Open Externally on Jellyfin local error, live auto-close when `capability.detail.trailers` toggled OFF).
3. `packages/features/feature_settings/test/presentation/widgets/components/settings_components_media_detail_tab_widget_test.dart` (interactive switch when capability ON, locked when capability OFF).
4. `packages/features/feature_catalogue/test/presentation/widgets/detail/catalogue_media_detail_container_widget_test.dart` (**Watch Trailer** visible when trailer exists, hidden when `capability.detail.trailers` disabled).

---

## 8. Execution Order
1. `packages/openfin_core` (models, prioritizer, requests, services, `AmbientTrailerPlaybackController`, `AmbientTrailerFocusCoordinator`, flags, route, error codes).
2. `packages/openfin_connector_seerr` & `packages/openfin_connector_jellyfin` (`relatedVideos`, `LocalTrailers`, `RemoteTrailers`).
3. `packages/openfin_player` (`youtube_explode_dart`, `YoutubeExplodeTrailerStreamResolverService`, `MediaKitPlayerEngine` volume/loop/external-audio).
4. `packages/openfin_design_system` (`MediaDetailAmbientHeaderWidget`, `MediaDetailMuteToggleWidget`, `StandardPosterMediaDetailWidget`, `MediaDetailActionBarWidget`, `LiquidGlassPlayerHudWidget` trailer mode).
5. `packages/features/feature_settings` (manifest flags, label resolver, `MediaDetailTrailerSettingsSectionWidget`, EN + FR ARB).
6. `packages/features/feature_player` (`TrailerPlayerPage`, `TrailerPlayerSessionNotifier`, `TrailerPlayerErrorRecoveryWidget`, EN + FR ARB).
7. `packages/features/feature_catalogue` & `packages/features/feature_library` (trailer hosts, **Watch Trailer** CTA, live flag reactivity, EN + FR ARB).
8. `apps/openfin_mobile` (`url_launcher`, `UrlLauncherExternalUrlService`, DI wiring, `/trailer` route, Dock tab focus pause).
9. Docs (ADR + READMEs), targeted unit & widget tests, `dart format`, `melos run analyze`, `melos run test`, and `melos run verify:boundaries`.

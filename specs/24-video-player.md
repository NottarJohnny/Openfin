# Implementation Plan — Video Player (`media_kit`), Jellyfin Sync, Liquid Glass HUD & Smart Controls (#24)

> **GitHub Issue:** [#24](https://github.com/NottarJohnny/Openfin/issues/24)  
> **Draft Pull Request:** [#37](https://github.com/NottarJohnny/Openfin/pull/37)  
> **Feature Worktree:** `../openfin-worktrees/feat-24-video-player` (`feat/24-video-player`)  
> **Related Follow-ups:** [#35](https://github.com/NottarJohnny/Openfin/issues/35) *(Dynamic Quality & Multi-Version)*, [#36](https://github.com/NottarJohnny/Openfin/issues/36) *(Series Episode Management)*

---

## 1. Architectural Impact & Dependencies

### Packages Created / Modified
- **Created:**
  1. `packages/openfin_player` — Pure playback engine adapter package wrapping `media_kit` / `media_kit_video` (`libmpv`) behind `openfin_core`'s pure-Dart `OpenfinPlayerEngine` contract, plus `MediaKitVideoSurfaceWidget` and `OpenfinPlayerBootstrap`.
  2. `packages/features/feature_player` — Fullscreen video player UI module, Riverpod playback session state machine, touch gesture controller, Jellyfin sync orchestration, Skip Segments & Up Next continuity, error recovery overlays, and EN/FR localization.
- **Modified:**
  1. `pubspec.yaml` (workspace root) — Add `packages/openfin_player` and `packages/features/feature_player` to `workspace:`.
  2. `packages/openfin_core` — Add pure-Dart player engine contracts, Jellyfin playback/segments/next-episode contracts, subtitle appearance preferences model & service, device control service contract, startup hydration extension, and typed constants (`ModuleIds.player`, `OpenfinRoutePaths.player`, `FeatureFlagIds.*`, `ComponentSlotIds.videoPlayerHud`, `ComponentVariantIds.playerHudLiquidGlass`, `UiSlotIds.settingsComponentsPlayer`, `OpenfinStorageKeys.subtitlePreferences`, `OpenfinErrorCodes.*`).
  3. `packages/openfin_connector_jellyfin` — Add `DioJellyfinPlaybackService` implementing `JellyfinPlaybackService` (`PlaybackInfo` with `libmpv` `DeviceProfile`, `Sessions/Playing` lifecycle pings, `MediaSegments` with silent `404`/`501` degradation, cross-season next-episode resolution skipping `S00` and unreleased items).
  4. `packages/openfin_design_system` — Add pure-UI `PlayerHudContract`, default `LiquidGlassPlayerHudWidget`, reusable Liquid Glass HUD primitives (round icon buttons, unified anchored popover menu, vertical gesture level bar, skip segment pill, Up Next card, timeline scrubber, feedback pill, subtitle live preview).
  5. `packages/features/feature_settings` — Add `SettingsComponentsTab.player` tab under **Settings → UI Components** (Player HUD component slot + Subtitle Appearance customization with live preview + scoped reset), `SubtitlePreferencesNotifier`, and EN/FR labels for the 3 player feature flags and HUD slot/variant.
  6. `packages/features/feature_library` — Gate Play/Resume/Restart actions behind `capability.player.enabled` via `libraryFeatureFlagsProvider` and refresh active Library + Media Detail state upon returning from the player.
  7. `apps/openfin_mobile` — Composition root wiring (`MediaKit.ensureInitialized()`, `openfin_player` engine & surface builder injection, Android PiP `AndroidManifest.xml` + `MainActivity.kt` `MethodChannel`, `MobilePlayerDeviceControlService` for wakelock/brightness/volume/PiP, top-level `/player` GoRouter route outside `ShellRoute`, `libraryPlaybackCallbackProvider` navigation & return refresh, `FeaturePlayerLocalizations.delegate`).

### Dependency Graph Check (100% Compliant with `tool/verify_dependency_boundaries.dart`)
| Package | Internal Openfin Dependencies | New External Dependencies | Compliance |
| :--- | :--- | :--- | :--- |
| `openfin_core` | **None** (100% pure Dart, zero `dart:ui` / `package:flutter/`) | None | Verified |
| `openfin_design_system` | **None** | None | Verified |
| `openfin_player` | `openfin_core` **only** | `flutter`, `media_kit: ^1.2.0`, `media_kit_video: ^1.3.0`, `media_kit_libs_video: ^1.0.5` | Verified |
| `openfin_connector_jellyfin` | `openfin_core` **only** | None | Verified |
| `feature_player` | `openfin_core`, `openfin_design_system` **only** | `flutter`, `flutter_localizations`, `flutter_riverpod: ^3.0.0`, `intl: any`, `material_ui: ^1.1.0` | Verified |
| `feature_library` | `openfin_core`, `openfin_design_system` **only** | None | Verified |
| `feature_settings` | `openfin_core`, `openfin_design_system` **only** | None | Verified |
| `apps/openfin_mobile` | Composition root (`openfin_player`, `feature_player`, plus existing) | `wakelock_plus: ^1.2.8`, `screen_brightness: ^2.1.2`, `flutter_volume_controller: ^1.3.3` | Verified |

### How the Video Surface `Widget` Crosses `openfin_player` → `apps/openfin_mobile` → `feature_player`
1. `openfin_core` stays **100% pure Dart** by defining `abstract interface class OpenfinPlayerEngine` and `abstract interface class OpenfinPlayerEngineFactory` (zero Flutter imports).
2. `openfin_player` implements `MediaKitPlayerEngine implements OpenfinPlayerEngine` (wrapping `media_kit.Player` + `media_kit_video.VideoController`) and `MediaKitVideoSurfaceWidget` (a Flutter `StatelessWidget` rendering `Video(controller: engine.videoController, controls: NoVideoControls, ...)`).
3. `feature_player` never imports `openfin_player`. It declares two overridable Riverpod providers:
   - `playerEngineFactoryProvider` (`Provider<OpenfinPlayerEngineFactory>`, defaults to `UnconfiguredOpenfinPlayerEngineFactory`),
   - `playerVideoSurfaceBuilderProvider` (`Provider<PlayerVideoSurfaceBuilder>`, where `typedef PlayerVideoSurfaceBuilder = Widget Function(BuildContext context, OpenfinPlayerEngine engine, PlayerVideoFitMode videoFit, SubtitleAppearancePreferences subtitlePreferences);`, defaulting to a dark `ColoredBox` placeholder for unit/widget tests).
4. `apps/openfin_mobile` (the sole composition root allowed to import both `openfin_player` and `feature_player`) overrides `playerEngineFactoryProvider` with `MediaKitPlayerEngineFactory()` and `playerVideoSurfaceBuilderProvider` with a builder that renders `MediaKitVideoSurfaceWidget(engine: engine as MediaKitPlayerEngine, videoFit: videoFit, subtitlePreferences: subtitlePreferences)`.

### ADR Required
- **Yes:** `docs/adr/0010-video-player-architecture-media-kit-and-injectable-hud.md` — Documents:
  1. Pure-Dart `OpenfinPlayerEngine` + composition-root `PlayerVideoSurfaceBuilder` bridge keeping `openfin_core` pure Dart and `feature_player` decoupled from `openfin_player`.
  2. `media_kit` (`libmpv`) backend selection with Direct Play → automatic Jellyfin HLS transcoding fallback and `#35` extensibility hooks.
  3. Injectable `ComponentSlotIds.videoPlayerHud` pure-UI `PlayerHudContract` architecture.
  4. Platform-adapter isolation (`PlayerDeviceControlService` implemented in `apps/openfin_mobile` for wakelock, session brightness, media volume, and Android API 26+/12+ PiP).

---

## 2. Core Contracts (Requests & Results)

All service methods accept a single `BaseRequest` subclass and return `ActionResult`, `ObjectResult<T>`, or `CollectionResult<T>`.

### A. Jellyfin Playback & Continuity (`JellyfinPlaybackService` in `openfin_core`)
- **Requests (`packages/openfin_core/lib/src/domain/requests/jellyfin/`):**
  - `GetJellyfinPlaybackInfoRequest` — `serverUrl`, `userId`, `deviceId`, `accessToken`, `itemId`, `startTimeTicks` (default `0`), `audioStreamIndex` (nullable), `subtitleStreamIndex` (nullable), `mediaSourceId` (nullable, prepared for `#35`), `maxStreamingBitrate` (nullable, prepared for `#35`), `forceTranscoding` (default `false`).
  - `ReportJellyfinPlaybackStartRequest` — `serverUrl`, `userId`, `deviceId`, `accessToken`, `itemId`, `mediaSourceId`, `playSessionId`, `positionTicks`, `playMethod`, `audioStreamIndex`, `subtitleStreamIndex`, `isPaused`, `canSeek`.
  - `ReportJellyfinPlaybackProgressRequest` — `serverUrl`, `userId`, `deviceId`, `accessToken`, `itemId`, `mediaSourceId`, `playSessionId`, `positionTicks`, `playMethod`, `eventName` (`JellyfinPlaybackProgressEvent`), `audioStreamIndex`, `subtitleStreamIndex`, `isPaused`, `canSeek`.
  - `ReportJellyfinPlaybackStoppedRequest` — `serverUrl`, `userId`, `deviceId`, `accessToken`, `itemId`, `mediaSourceId`, `playSessionId`, `positionTicks`.
  - `GetJellyfinMediaSegmentsRequest` — `serverUrl`, `userId`, `deviceId`, `accessToken`, `itemId`.
  - `GetJellyfinNextEpisodeRequest` — `serverUrl`, `userId`, `deviceId`, `accessToken`, `seriesId`, `currentEpisodeId`, `currentSeasonNumber`, `currentEpisodeNumber`.
- **Service Signatures:**
  - `JellyfinPlaybackService.getPlaybackInfo(GetJellyfinPlaybackInfoRequest request)` → `Future<ObjectResult<JellyfinPlaybackInfo>>`
  - `JellyfinPlaybackService.reportPlaybackStart(ReportJellyfinPlaybackStartRequest request)` → `Future<ActionResult>`
  - `JellyfinPlaybackService.reportPlaybackProgress(ReportJellyfinPlaybackProgressRequest request)` → `Future<ActionResult>`
  - `JellyfinPlaybackService.reportPlaybackStopped(ReportJellyfinPlaybackStoppedRequest request)` → `Future<ActionResult>`
  - `JellyfinPlaybackService.getMediaSegments(GetJellyfinMediaSegmentsRequest request)` → `Future<CollectionResult<JellyfinMediaSegment>>` *(returns empty `CollectionResult.success` on `404`/`501`)*
  - `JellyfinPlaybackService.getNextEpisode(GetJellyfinNextEpisodeRequest request)` → `Future<ObjectResult<JellyfinNextEpisodeTarget?>>` *(cross-season `S(N+1)E01`, skips Specials `S00` and unreleased/virtual episodes)*

### B. Player Engine (`OpenfinPlayerEngine` in `openfin_core`)
- **Requests (`packages/openfin_core/lib/src/domain/requests/player/`):**
  - `OpenPlayerMediaRequest` — `streamUrl`, `httpHeaders`, `startPosition`, `externalSubtitles` (`List<PlayerExternalSubtitleSource>`), `initialPlaybackSpeed`, `initialVideoFit`, `initialSubtitleStyle`.
  - `PlayerPlaybackCommandRequest` — `actionType` (for `play`, `pause`, `stop`, `dispose`).
  - `SeekPlayerRequest` — `targetPosition` (`Duration`).
  - `SetPlayerAudioTrackRequest` — `trackId` (`String`).
  - `SetPlayerSubtitleTrackRequest` — `trackId` (`String?`, `null` = Off), `externalSubtitleUrl` (`String?`), `isTextSubtitle` (`bool`).
  - `SetPlayerPlaybackSpeedRequest` — `speed` (`double`, validated `0.5..2.0`).
  - `SetPlayerVideoFitRequest` — `fitMode` (`PlayerVideoFitMode`).
  - `ApplyPlayerSubtitleStyleRequest` — `style` (`PlayerSubtitleRenderStyle`).
- **Service Signatures:**
  - `Stream<PlayerEngineState> get stateStream` / `PlayerEngineState get currentState`
  - `OpenfinPlayerEngine.openMedia(OpenPlayerMediaRequest request)` → `Future<ActionResult>`
  - `OpenfinPlayerEngine.play(PlayerPlaybackCommandRequest request)` → `Future<ActionResult>`
  - `OpenfinPlayerEngine.pause(PlayerPlaybackCommandRequest request)` → `Future<ActionResult>`
  - `OpenfinPlayerEngine.seek(SeekPlayerRequest request)` → `Future<ActionResult>`
  - `OpenfinPlayerEngine.setAudioTrack(SetPlayerAudioTrackRequest request)` → `Future<ActionResult>`
  - `OpenfinPlayerEngine.setSubtitleTrack(SetPlayerSubtitleTrackRequest request)` → `Future<ActionResult>`
  - `OpenfinPlayerEngine.setPlaybackSpeed(SetPlayerPlaybackSpeedRequest request)` → `Future<ActionResult>`
  - `OpenfinPlayerEngine.setVideoFit(SetPlayerVideoFitRequest request)` → `Future<ActionResult>`
  - `OpenfinPlayerEngine.applySubtitleStyle(ApplyPlayerSubtitleStyleRequest request)` → `Future<ActionResult>`
  - `OpenfinPlayerEngine.stop(PlayerPlaybackCommandRequest request)` → `Future<ActionResult>`
  - `OpenfinPlayerEngine.disposeEngine(PlayerPlaybackCommandRequest request)` → `Future<ActionResult>`

### C. Subtitle Appearance Preferences (`SubtitlePreferencesService` in `openfin_core`)
- **Requests (`packages/openfin_core/lib/src/domain/requests/preferences/`):**
  - `GetSubtitlePreferencesRequest`
  - `UpdateSubtitlePreferencesRequest` — optional `showBackground`, `backgroundOpacity` (`0.0..1.0`), `fontSize` (`14.0..40.0`); rejects empty update with `OpenfinErrorCodes.emptySubtitlePreferencesUpdate`.
  - `ResetSubtitlePreferencesRequest`
- **Service Signatures:**
  - `SubtitlePreferencesService.getSubtitlePreferences(GetSubtitlePreferencesRequest request)` → `Future<ObjectResult<SubtitleAppearancePreferences>>`
  - `SubtitlePreferencesService.updateSubtitlePreferences(UpdateSubtitlePreferencesRequest request)` → `Future<ObjectResult<SubtitleAppearancePreferences>>`
  - `SubtitlePreferencesService.resetSubtitlePreferences(ResetSubtitlePreferencesRequest request)` → `Future<ObjectResult<SubtitleAppearancePreferences>>`

### D. Platform Device Controls (`PlayerDeviceControlService` in `openfin_core`)
- **Requests (`packages/openfin_core/lib/src/domain/requests/player/`):**
  - `SetPlayerWakelockRequest` (`isEnabled`)
  - `SetPlayerBrightnessRequest` (`brightness` `0.0..1.0`)
  - `RestorePlayerBrightnessRequest`
  - `SetPlayerVolumeRequest` (`volume` `0.0..1.0`)
  - `EnterPlayerPipRequest` (`aspectRatioNumerator`, `aspectRatioDenominator`)
  - `ConfigurePlayerAutoPipRequest` (`isEnabled`, `aspectRatioNumerator`, `aspectRatioDenominator`)
- **Service Signatures:**
  - `Stream<bool> get isInPipModeStream` / `Future<ObjectResult<bool>> isPipSupported()`
  - `Future<ActionResult> setWakelock(SetPlayerWakelockRequest request)`
  - `Future<ObjectResult<double>> getCurrentBrightness()` / `Future<ActionResult> setSessionBrightness(SetPlayerBrightnessRequest request)` / `Future<ActionResult> restoreSystemBrightness(RestorePlayerBrightnessRequest request)`
  - `Future<ObjectResult<double>> getCurrentVolume()` / `Future<ActionResult> setDeviceVolume(SetPlayerVolumeRequest request)`
  - `Future<ActionResult> enterPictureInPicture(EnterPlayerPipRequest request)`
  - `Future<ActionResult> configureAutoPictureInPicture(ConfigurePlayerAutoPipRequest request)`

---

## 3. Exact File & Class Inventory (1 Class Per File)

### 3.1 Workspace Root & Documentation
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | workspace | `pubspec.yaml` | workspace config | Register `packages/openfin_player` and `packages/features/feature_player` |
| CREATE | docs/adr | `docs/adr/0010-video-player-architecture-media-kit-and-injectable-hud.md` | ADR-0010 | Document `media_kit` adapter, pure-Dart engine contract, injectable HUD, and PiP/platform isolation |

### 3.2 `packages/openfin_core`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `openfin_core/domain` | `lib/src/domain/constants/module_ids.dart` | `ModuleIds` | Add `ModuleIds.player = 'player'` |
| MODIFY | `openfin_core/domain` | `lib/src/domain/constants/openfin_route_paths.dart` | `OpenfinRoutePaths` | Add `OpenfinRoutePaths.player = '/player'` |
| MODIFY | `openfin_core/domain` | `lib/src/domain/constants/feature_flag_ids.dart` | `FeatureFlagIds` | Add `capabilityPlayerEnabled`, `playerFeatureSkipSegments`, `playerFeatureAutoplayNextEpisode` |
| MODIFY | `openfin_core/domain` | `lib/src/domain/constants/component_slot_ids.dart` | `ComponentSlotIds` | Add `ComponentSlotIds.videoPlayerHud = 'video.player.hud'` |
| MODIFY | `openfin_core/domain` | `lib/src/domain/constants/component_variant_ids.dart` | `ComponentVariantIds` | Add `ComponentVariantIds.playerHudLiquidGlass = 'player.hud.liquid_glass'` |
| MODIFY | `openfin_core/domain` | `lib/src/domain/constants/ui_slot_ids.dart` | `UiSlotIds` | Add `UiSlotIds.settingsComponentsPlayer = 'settings.components.player'` |
| MODIFY | `openfin_core/domain` | `lib/src/domain/constants/openfin_storage_keys.dart` | `OpenfinStorageKeys` | Add `OpenfinStorageKeys.subtitlePreferences` |
| MODIFY | `openfin_core/domain` | `lib/src/domain/constants/openfin_error_codes.dart` | `OpenfinErrorCodes` | Add player & subtitle preference error codes |
| MODIFY | `openfin_core/domain` | `lib/src/domain/constants/openfin_error_localization_keys.dart` | `OpenfinErrorLocalizationKeys` | Add player & subtitle preference localization keys |
| MODIFY | `openfin_core/domain` | `lib/src/domain/registry/default_component_catalog.dart` | `DefaultComponentCatalog` | Register `ComponentSlotIds.videoPlayerHud` and `ComponentVariantIds.playerHudLiquidGlass` |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/jellyfin/jellyfin_playback_method.dart` | `JellyfinPlaybackMethod` | Enum (`directPlay`, `directStream`, `transcode`) |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/jellyfin/jellyfin_media_stream_track.dart` | `JellyfinMediaStreamTrack` | Audio/subtitle stream metadata from `PlaybackInfo` |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/jellyfin/jellyfin_playback_source.dart` | `JellyfinPlaybackSource` | Negotiated media source (URLs, tracks, capabilities, runtime) |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/jellyfin/jellyfin_playback_info.dart` | `JellyfinPlaybackInfo` | Top-level `PlaybackInfo` payload (`playSessionId`, `sources`) |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/jellyfin/jellyfin_media_segment_type.dart` | `JellyfinMediaSegmentType` | Enum (`intro`, `outro`, `recap`, `commercial`, `preview`, `unknown`) |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/jellyfin/jellyfin_media_segment.dart` | `JellyfinMediaSegment` | Segment bounds (`startTicks`, `endTicks`, `type`) |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/jellyfin/jellyfin_playback_progress_event.dart` | `JellyfinPlaybackProgressEvent` | Enum for Jellyfin `EventName` (`timeUpdate`, `pause`, `unpause`, `seek`, etc.) |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/jellyfin/jellyfin_next_episode_target.dart` | `JellyfinNextEpisodeTarget` | Next eligible episode metadata for Up Next & in-place transition |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/player/player_video_fit_mode.dart` | `PlayerVideoFitMode` | Enum (`contain`, `cover`, `stretch`) |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/player/player_engine_status.dart` | `PlayerEngineStatus` | Enum (`idle`, `loading`, `buffering`, `playing`, `paused`, `completed`, `error`) |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/player/player_engine_track.dart` | `PlayerEngineTrack` | Engine-level audio/subtitle track descriptor |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/player/player_external_subtitle_source.dart` | `PlayerExternalSubtitleSource` | External subtitle URL + metadata passed to engine |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/player/player_subtitle_render_style.dart` | `PlayerSubtitleRenderStyle` | Pure-Dart subtitle render styling contract |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/player/player_engine_state.dart` | `PlayerEngineState` | Immutable engine playback snapshot |
| CREATE | `openfin_core/domain` | `lib/src/domain/models/preferences/subtitle_appearance_preferences.dart` | `SubtitleAppearancePreferences` | Persisted subtitle styling (`showBackground`, `backgroundOpacity`, `fontSize`) |
| MODIFY | `openfin_core/domain` | `lib/src/domain/models/bootstrap/startup_preferences_snapshot.dart` | `StartupPreferencesSnapshot` | Add `subtitlePreferences` and `subtitlePreferencesRecoveryError` |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/jellyfin/get_jellyfin_playback_info_request.dart` | `GetJellyfinPlaybackInfoRequest` | Typed request for `POST /Items/{itemId}/PlaybackInfo` |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/jellyfin/report_jellyfin_playback_start_request.dart` | `ReportJellyfinPlaybackStartRequest` | Typed request for `POST /Sessions/Playing` |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/jellyfin/report_jellyfin_playback_progress_request.dart` | `ReportJellyfinPlaybackProgressRequest` | Typed request for `POST /Sessions/Playing/Progress` |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/jellyfin/report_jellyfin_playback_stopped_request.dart` | `ReportJellyfinPlaybackStoppedRequest` | Typed request for `POST /Sessions/Playing/Stopped` |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/jellyfin/get_jellyfin_media_segments_request.dart` | `GetJellyfinMediaSegmentsRequest` | Typed request for `GET /MediaSegments/{itemId}` |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/jellyfin/get_jellyfin_next_episode_request.dart` | `GetJellyfinNextEpisodeRequest` | Typed request for resolving next eligible episode |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/player/open_player_media_request.dart` | `OpenPlayerMediaRequest` | Typed request to open a stream in `OpenfinPlayerEngine` |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/player/player_playback_command_request.dart` | `PlayerPlaybackCommandRequest` | Typed request for play/pause/stop/dispose commands |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/player/seek_player_request.dart` | `SeekPlayerRequest` | Typed seek request |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/player/set_player_audio_track_request.dart` | `SetPlayerAudioTrackRequest` | Typed audio track selection request |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/player/set_player_subtitle_track_request.dart` | `SetPlayerSubtitleTrackRequest` | Typed subtitle track selection request |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/player/set_player_playback_speed_request.dart` | `SetPlayerPlaybackSpeedRequest` | Typed playback speed request |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/player/set_player_video_fit_request.dart` | `SetPlayerVideoFitRequest` | Typed video fit mode request |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/player/apply_player_subtitle_style_request.dart` | `ApplyPlayerSubtitleStyleRequest` | Typed subtitle style update request |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/player/set_player_wakelock_request.dart` | `SetPlayerWakelockRequest` | Typed wakelock toggle request |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/player/set_player_brightness_request.dart` | `SetPlayerBrightnessRequest` | Typed session brightness update request |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/player/restore_player_brightness_request.dart` | `RestorePlayerBrightnessRequest` | Typed system brightness restore request |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/player/set_player_volume_request.dart` | `SetPlayerVolumeRequest` | Typed device volume update request |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/player/enter_player_pip_request.dart` | `EnterPlayerPipRequest` | Typed manual PiP request |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/player/configure_player_auto_pip_request.dart` | `ConfigurePlayerAutoPipRequest` | Typed Android 12+ auto-PiP configuration request |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/preferences/get_subtitle_preferences_request.dart` | `GetSubtitlePreferencesRequest` | Typed request to read subtitle preferences |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/preferences/update_subtitle_preferences_request.dart` | `UpdateSubtitlePreferencesRequest` | Typed request to update subtitle preferences |
| CREATE | `openfin_core/domain` | `lib/src/domain/requests/preferences/reset_subtitle_preferences_request.dart` | `ResetSubtitlePreferencesRequest` | Typed request to reset subtitle preferences |
| CREATE | `openfin_core/domain` | `lib/src/domain/services/jellyfin/jellyfin_playback_service.dart` | `JellyfinPlaybackService` | Core contract for Jellyfin playback, sync, segments, next episode |
| CREATE | `openfin_core/domain` | `lib/src/domain/services/player/openfin_player_engine.dart` | `OpenfinPlayerEngine` | Pure-Dart playback engine contract |
| CREATE | `openfin_core/domain` | `lib/src/domain/services/player/openfin_player_engine_factory.dart` | `OpenfinPlayerEngineFactory` | Factory interface creating per-session `OpenfinPlayerEngine` |
| CREATE | `openfin_core/domain` | `lib/src/domain/services/player/player_device_control_service.dart` | `PlayerDeviceControlService` | Pure-Dart wakelock, brightness, volume, and PiP contract |
| CREATE | `openfin_core/domain` | `lib/src/domain/services/preferences/subtitle_preferences_service.dart` | `SubtitlePreferencesService` | Core contract for persistent subtitle appearance preferences |
| CREATE | `openfin_core/data` | `lib/src/data/services/jellyfin/unconfigured_jellyfin_playback_service.dart` | `UnconfiguredJellyfinPlaybackService` | Safe fallback returning `jellyfinConnectorNotConfigured` |
| CREATE | `openfin_core/data` | `lib/src/data/services/player/unconfigured_openfin_player_engine.dart` | `UnconfiguredOpenfinPlayerEngine` | Safe fallback engine returning `playerEngineNotConfigured` |
| CREATE | `openfin_core/data` | `lib/src/data/services/player/unconfigured_openfin_player_engine_factory.dart` | `UnconfiguredOpenfinPlayerEngineFactory` | Default factory returning `UnconfiguredOpenfinPlayerEngine` |
| CREATE | `openfin_core/data` | `lib/src/data/services/player/noop_player_device_control_service.dart` | `NoopPlayerDeviceControlService` | Safe fallback/test implementation (PiP unsupported, no-op controls) |
| CREATE | `openfin_core/data` | `lib/src/data/services/preferences/persistent_subtitle_preferences_service.dart` | `PersistentSubtitlePreferencesService` | `LocalKeyValueStore`-backed subtitle preferences with corruption recovery |
| MODIFY | `openfin_core/data` | `lib/src/data/services/bootstrap/local_startup_preferences_hydration_service.dart` | `LocalStartupPreferencesHydrationService` | Hydrate `SubtitlePreferencesService` in parallel before Frame 1 |
| MODIFY | `openfin_core` | `lib/openfin_core.dart` | public barrel | Export all new contracts, models, requests, and services |

### 3.3 `packages/openfin_connector_jellyfin`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `openfin_connector_jellyfin/data` | `lib/src/data/client/jellyfin_api_paths.dart` | `JellyfinApiPaths` | Add `itemPlaybackInfo`, `sessionsPlaying`, `sessionsPlayingProgress`, `sessionsPlayingStopped`, `mediaSegments`, `videoStream` |
| CREATE | `openfin_connector_jellyfin/data` | `lib/src/data/mappers/jellyfin_libmpv_device_profile_builder.dart` | `JellyfinLibmpvDeviceProfileBuilder` | Builds comprehensive `libmpv` Direct Play + HLS transcoding `DeviceProfile` JSON |
| CREATE | `openfin_connector_jellyfin/data` | `lib/src/data/dtos/jellyfin_playback_info_dto.dart` | `JellyfinPlaybackInfoDto` | Parses `PlaybackInfo` JSON (`PlaySessionId`, `MediaSources`) |
| CREATE | `openfin_connector_jellyfin/data` | `lib/src/data/dtos/jellyfin_media_source_dto.dart` | `JellyfinMediaSourceDto` | Parses individual `MediaSourceInfo` entry |
| CREATE | `openfin_connector_jellyfin/data` | `lib/src/data/dtos/jellyfin_media_segment_dto.dart` | `JellyfinMediaSegmentDto` | Parses `MediaSegments` API item (`Id`, `Type`, `StartTicks`, `EndTicks`) |
| CREATE | `openfin_connector_jellyfin/data` | `lib/src/data/mappers/jellyfin_playback_info_mapper.dart` | `JellyfinPlaybackInfoMapper` | Maps `JellyfinPlaybackInfoDto` → `JellyfinPlaybackInfo` with subpath-safe Direct Play / HLS URLs |
| CREATE | `openfin_connector_jellyfin/data` | `lib/src/data/mappers/jellyfin_media_segment_mapper.dart` | `JellyfinMediaSegmentMapper` | Maps `JellyfinMediaSegmentDto` → `JellyfinMediaSegment` |
| CREATE | `openfin_connector_jellyfin/data` | `lib/src/data/mappers/jellyfin_next_episode_resolver.dart` | `JellyfinNextEpisodeResolver` | Resolves next eligible episode across seasons (`S(N+1)E01`), skipping `S00` Specials and unreleased/virtual items |
| CREATE | `openfin_connector_jellyfin/data` | `lib/src/data/services/dio_jellyfin_playback_service.dart` | `DioJellyfinPlaybackService` | Implements `JellyfinPlaybackService` over mandatory HTTPS |
| MODIFY | `openfin_connector_jellyfin` | `lib/openfin_connector_jellyfin.dart` | public barrel | Export `DioJellyfinPlaybackService` |

### 3.4 `packages/openfin_player` (New Package)
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `openfin_player` | `pubspec.yaml` | package manifest | Depends only on `openfin_core`, `flutter`, `media_kit`, `media_kit_video`, `media_kit_libs_video` |
| CREATE | `openfin_player` | `README.md` | package docs | Responsibility, public API, allowed deps, invariants |
| CREATE | `openfin_player` | `lib/openfin_player.dart` | public barrel | Export bootstrap, factory, engine, and video surface widget |
| CREATE | `openfin_player/data` | `lib/src/data/openfin_player_bootstrap.dart` | `OpenfinPlayerBootstrap` | Wraps `MediaKit.ensureInitialized()` |
| CREATE | `openfin_player/data` | `lib/src/data/media_kit_player_engine.dart` | `MediaKitPlayerEngine` | Implements `OpenfinPlayerEngine` using `media_kit.Player` + `VideoController` |
| CREATE | `openfin_player/data` | `lib/src/data/media_kit_player_engine_factory.dart` | `MediaKitPlayerEngineFactory` | Implements `OpenfinPlayerEngineFactory` |
| CREATE | `openfin_player/data` | `lib/src/data/media_kit_track_mapper.dart` | `MediaKitTrackMapper` | Maps `media_kit` `AudioTrack` / `SubtitleTrack` ↔ `PlayerEngineTrack` |
| CREATE | `openfin_player/presentation` | `lib/src/presentation/media_kit_video_fit_mapper.dart` | `MediaKitVideoFitMapper` | Maps `PlayerVideoFitMode` → Flutter `BoxFit` |
| CREATE | `openfin_player/presentation` | `lib/src/presentation/media_kit_subtitle_configuration_mapper.dart` | `MediaKitSubtitleConfigurationMapper` | Maps `SubtitleAppearancePreferences` → `SubtitleViewConfiguration` (for text subtitles; preserves native `ASS`/`PGS`) |
| CREATE | `openfin_player/presentation` | `lib/src/presentation/media_kit_video_surface_widget.dart` | `MediaKitVideoSurfaceWidget` | Renders `media_kit_video.Video` with `NoVideoControls`, fit mode, and subtitle configuration |

### 3.5 `packages/openfin_design_system` (New `components/player/` Thematic Subfolder)
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `openfin_design_system/components` | `lib/src/components/player/player_hud_popover_type.dart` | `PlayerHudPopoverType` | Enum (`quality`, `audio`, `subtitles`, `more`) |
| CREATE | `openfin_design_system/components` | `lib/src/components/player/player_hud_popover_option_data.dart` | `PlayerHudPopoverOptionData` | Immutable selectable row descriptor (`id`, `label`, `subtitle`, `isSelected`, `onSelected`) |
| CREATE | `openfin_design_system/components` | `lib/src/components/player/player_hud_gesture_indicator_data.dart` | `PlayerHudGestureIndicatorData` | Immutable vertical gesture bar payload (`isBrightness`, `normalizedLevel`, `semanticsLabel`) |
| CREATE | `openfin_design_system/components` | `lib/src/components/player/player_hud_feedback_pill_data.dart` | `PlayerHudFeedbackPillData` | Immutable transient feedback pill payload (accumulated seek or zoom mode) |
| CREATE | `openfin_design_system/components` | `lib/src/components/player/player_hud_up_next_data.dart` | `PlayerHudUpNextData` | Immutable Up Next card payload (heading, title, thumbnailUrl, countdownSeconds, labels, callbacks) |
| CREATE | `openfin_design_system/components` | `lib/src/components/player/player_hud_contract.dart` | `PlayerHudContract` | Pure-UI headless contract consumed by `ComponentSlotIds.videoPlayerHud` variants |
| CREATE | `openfin_design_system/components` | `lib/src/components/player/player_round_icon_button_widget.dart` | `PlayerRoundIconButtonWidget` | Reusable circular Liquid Glass icon button for all HUD actions (supports active state & large center Play/Pause size) |
| CREATE | `openfin_design_system/components` | `lib/src/components/player/player_popover_option_tile_widget.dart` | `PlayerPopoverOptionTileWidget` | Reusable selectable option tile inside anchored popover menus |
| CREATE | `openfin_design_system/components` | `lib/src/components/player/player_anchored_popover_menu_widget.dart` | `PlayerAnchoredPopoverMenuWidget` | Unified Liquid Glass popover anchored so its **bottom-right aligns with top-right of trigger button** |
| CREATE | `openfin_design_system/components` | `lib/src/components/player/player_timeline_scrubber_widget.dart` | `PlayerTimelineScrubberWidget` | Interactive timeline slider with buffered track, elapsed time, and remaining time |
| CREATE | `openfin_design_system/components` | `lib/src/components/player/player_top_bar_widget.dart` | `PlayerTopBarWidget` | Top HUD bar: Back/Close, formatted title, Control Lock, optional PiP |
| CREATE | `openfin_design_system/components` | `lib/src/components/player/player_center_controls_widget.dart` | `PlayerCenterControlsWidget` | Centered Play/Pause flanked by `-10s` / `+10s` at mid-distance between center and left/right edges |
| CREATE | `openfin_design_system/components` | `lib/src/components/player/player_bottom_bar_widget.dart` | `PlayerBottomBarWidget` | Timeline scrubber + bottom-right action cluster (`Quality`, `Audio`, `Subtitles`, `More ⋮`) with `LayerLink` targets |
| CREATE | `openfin_design_system/components` | `lib/src/components/player/player_gesture_level_indicator_widget.dart` | `PlayerGestureLevelIndicatorWidget` | Vertical Liquid Glass level bar with icon underneath, positioned with medium edge margin |
| CREATE | `openfin_design_system/components` | `lib/src/components/player/player_feedback_pill_widget.dart` | `PlayerFeedbackPillWidget` | Compact Liquid Glass pill for double-tap seek accumulation & pinch-to-zoom confirmation |
| CREATE | `openfin_design_system/components` | `lib/src/components/player/player_skip_segment_pill_widget.dart` | `PlayerSkipSegmentPillWidget` | Floating Liquid Glass skip pill (`Skip Intro`, `Skip Outro`, `Skip Recap`) |
| CREATE | `openfin_design_system/components` | `lib/src/components/player/player_up_next_card_widget.dart` | `PlayerUpNextCardWidget` | Up Next card with thumbnail background + darkened contrast scrim, heading, title, countdown, Play Now & Cancel |
| CREATE | `openfin_design_system/components` | `lib/src/components/player/player_locked_overlay_widget.dart` | `PlayerLockedOverlayWidget` | Minimal Control Lock overlay revealing only the round Unlock button on tap |
| CREATE | `openfin_design_system/components` | `lib/src/components/player/liquid_glass_player_hud_widget.dart` | `LiquidGlassPlayerHudWidget` | Default `ComponentVariantIds.playerHudLiquidGlass` implementation consuming `PlayerHudContract` |
| CREATE | `openfin_design_system/components` | `lib/src/components/player/player_subtitle_live_preview_widget.dart` | `PlayerSubtitleLivePreviewWidget` | Live preview card rendering sample subtitle text over dark video-like backdrop (reused in Settings) |
| MODIFY | `openfin_design_system` | `lib/openfin_design_system.dart` | public barrel | Export all new `components/player/` symbols |

### 3.6 `packages/features/feature_player` (New Package)
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `feature_player` | `pubspec.yaml` | package manifest | Depends only on `openfin_core`, `openfin_design_system`, Flutter, Riverpod, `material_ui`, `intl` |
| CREATE | `feature_player` | `l10n.yaml` | l10n config | Configures `FeaturePlayerLocalizations` (`app_en.arb`, `app_fr.arb`) |
| CREATE | `feature_player` | `README.md` | package docs | Responsibility, public API, flags, slot, dependencies |
| CREATE | `feature_player` | `lib/feature_player.dart` | public barrel | Export module manifest, page, providers, and localizations |
| CREATE | `feature_player/l10n` | `lib/src/l10n/app_en.arb` | EN strings | Complete English player HUD, popovers, continuity, gestures, and error strings |
| CREATE | `feature_player/l10n` | `lib/src/l10n/app_fr.arb` | FR strings | Complete French player HUD, popovers, continuity, gestures, and error strings |
| CREATE | `feature_player/l10n` | `lib/src/l10n/player_time_formatter.dart` | `PlayerTimeFormatter` | Formats `Duration` (`MM:SS` / `HH:MM:SS`) and remaining time (`-MM:SS`) |
| CREATE | `feature_player/l10n` | `lib/src/l10n/player_title_formatter.dart` | `PlayerTitleFormatter` | Formats TV titles as `SxxExx — Episode Title` and Movie titles cleanly |
| CREATE | `feature_player/module` | `lib/src/module/player_module_manifest.dart` | `PlayerModuleManifest` | Builds `OpenfinModuleDescriptor` (`ModuleIds.player`, `/player`, 3 permanent flags) |
| CREATE | `feature_player/domain` | `lib/src/domain/player_jellyfin_session_state.dart` | `PlayerJellyfinSessionState` | Bridge state carrying active Jellyfin credentials (`serverUrl`, `userId`, `deviceId`, `accessToken`, `isConfigured`) |
| CREATE | `feature_player/domain` | `lib/src/domain/player_feature_flags_state.dart` | `PlayerFeatureFlagsState` | Bridge state carrying live `isPlayerEnabled`, `isSkipSegmentsEnabled`, `isAutoplayNextEnabled` |
| CREATE | `feature_player/domain` | `lib/src/domain/player_video_surface_builder.dart` | `PlayerVideoSurfaceBuilder` | Typedef bridging `OpenfinPlayerEngine` → video surface `Widget` |
| CREATE | `feature_player/domain` | `lib/src/domain/player_track_continuity_resolver.dart` | `PlayerTrackContinuityResolver` | Pure-Dart resolver matching carried-over audio/subtitle language codes on next-episode transition |
| CREATE | `feature_player/domain` | `lib/src/domain/player_active_segment_resolver.dart` | `PlayerActiveSegmentResolver` | Pure-Dart resolver identifying active `Intro`/`Outro`/`Recap` segment & Up Next trigger eligibility |
| CREATE | `feature_player/domain` | `lib/src/domain/player_session_error_kind.dart` | `PlayerSessionErrorKind` | Enum (`unconfiguredServer`, `sessionExpired`, `networkUnavailable`, `playbackFailed`) |
| CREATE | `feature_player/presentation` | `lib/src/presentation/providers/player_engine_factory_provider.dart` | `playerEngineFactoryProvider` | Overridable `OpenfinPlayerEngineFactory` provider |
| CREATE | `feature_player/presentation` | `lib/src/presentation/providers/player_video_surface_builder_provider.dart` | `playerVideoSurfaceBuilderProvider` | Overridable `PlayerVideoSurfaceBuilder` provider |
| CREATE | `feature_player/presentation` | `lib/src/presentation/providers/jellyfin_playback_service_provider.dart` | `jellyfinPlaybackServiceProvider` | Overridable `JellyfinPlaybackService` provider |
| CREATE | `feature_player/presentation` | `lib/src/presentation/providers/player_device_control_service_provider.dart` | `playerDeviceControlServiceProvider` | Overridable `PlayerDeviceControlService` provider |
| CREATE | `feature_player/presentation` | `lib/src/presentation/providers/player_jellyfin_session_provider.dart` | `playerJellyfinSessionProvider` | Overridable `PlayerJellyfinSessionState` provider |
| CREATE | `feature_player/presentation` | `lib/src/presentation/providers/player_feature_flags_provider.dart` | `playerFeatureFlagsProvider` | Overridable `PlayerFeatureFlagsState` provider |
| CREATE | `feature_player/presentation` | `lib/src/presentation/providers/player_subtitle_preferences_provider.dart` | `playerSubtitlePreferencesProvider` | Overridable `SubtitleAppearancePreferences` provider |
| CREATE | `feature_player/presentation` | `lib/src/presentation/providers/player_active_hud_variant_provider.dart` | `playerActiveHudVariantProvider` | Overridable `ComponentVariantDescriptor` provider for `ComponentSlotIds.videoPlayerHud` |
| CREATE | `feature_player/presentation` | `lib/src/presentation/state/player_session_view_state.dart` | `PlayerSessionViewState` | Immutable state for active playback session |
| CREATE | `feature_player/presentation` | `lib/src/presentation/providers/player_session_notifier.dart` | `PlayerSessionNotifier` / `playerSessionProvider` | Orchestrates PlaybackInfo, Direct Play → HLS fallback, HLS track renegotiation, 30s throttled + event-driven Jellyfin sync, language carry-over, Skip Segments, Up Next 10s countdown, 5s HUD auto-hide, gestures, wakelock, and PiP |
| CREATE | `feature_player/presentation` | `lib/src/presentation/mappers/player_hud_contract_mapper.dart` | `PlayerHudContractMapper` | Maps `PlayerSessionViewState` + `FeaturePlayerLocalizations` → `PlayerHudContract` |
| CREATE | `feature_player/presentation` | `lib/src/presentation/widgets/player_gesture_overlay_widget.dart` | `PlayerGestureOverlayWidget` | Handles single tap, accumulating left/right double-tap (`-10s`/`+10s`), left brightness swipe, right volume swipe, pinch-to-zoom; disabled when locked |
| CREATE | `feature_player/presentation` | `lib/src/presentation/widgets/player_error_recovery_widget.dart` | `PlayerErrorRecoveryWidget` | Localized Glass error overlay for unconfigured server, `401`/`403` auth expired, offline/fatal stream errors |
| CREATE | `feature_player/presentation` | `lib/src/presentation/widgets/player_loading_overlay_widget.dart` | `PlayerLoadingOverlayWidget` | Subtle dark Glass loading/buffering overlay with Close affordance |
| CREATE | `feature_player/presentation` | `lib/src/presentation/pages/player_page.dart` | `PlayerPage` | Fullscreen landscape immersive page managing orientation/SystemChrome restoration, `WidgetsBindingObserver` lifecycle, `ComponentVariantHostWidget` (`video.player.hud`), and `ModuleErrorBoundaryWidget` |

### 3.7 `packages/features/feature_settings`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `feature_settings/l10n` | `lib/src/l10n/app_en.arb` | EN strings | Add Player tab, subtitle appearance, HUD slot/variant, and 3 player flag strings |
| MODIFY | `feature_settings/l10n` | `lib/src/l10n/app_fr.arb` | FR strings | Add matching French strings |
| MODIFY | `feature_settings/l10n` | `lib/src/l10n/feature_flag_label_resolver.dart` | `FeatureFlagLabelResolver` | Resolve titles/descriptions for `capability.player.enabled`, `player.feature.skip_segments`, `player.feature.autoplay_next_episode` |
| MODIFY | `feature_settings/l10n` | `lib/src/l10n/component_variant_label_resolver.dart` | `ComponentVariantLabelResolver` | Resolve titles/descriptions for `ComponentSlotIds.videoPlayerHud` & `ComponentVariantIds.playerHudLiquidGlass` |
| CREATE | `feature_settings/presentation` | `lib/src/presentation/state/subtitle_preferences_view_state.dart` | `SubtitlePreferencesViewState` | Immutable state wrapping `SubtitleAppearancePreferences`, `isUpdating`, and error |
| CREATE | `feature_settings/presentation` | `lib/src/presentation/providers/preferences/subtitle_preferences_service_provider.dart` | `subtitlePreferencesServiceProvider` | Overridable `SubtitlePreferencesService` provider |
| CREATE | `feature_settings/presentation` | `lib/src/presentation/providers/preferences/subtitle_preferences_notifier.dart` | `SubtitlePreferencesNotifier` / `subtitlePreferencesProvider` | Live Riverpod notifier seeded from `startupPreferencesSnapshotProvider` |
| MODIFY | `feature_settings/presentation` | `lib/src/presentation/widgets/components/settings_components_tab.dart` | `SettingsComponentsTab` | Add `SettingsComponentsTab.player` enum value |
| CREATE | `feature_settings/presentation` | `lib/src/presentation/widgets/components/player_subtitle_appearance_section_widget.dart` | `PlayerSubtitleAppearanceSectionWidget` | Background toggle, opacity slider, font size slider, `SRT`/`VTT` vs `ASS`/`PGS` note, and `PlayerSubtitleLivePreviewWidget` |
| CREATE | `feature_settings/presentation` | `lib/src/presentation/widgets/components/settings_components_player_tab_widget.dart` | `SettingsComponentsPlayerTabWidget` | **Player** tab combining `video.player.hud` slot card, `PlayerSubtitleAppearanceSectionWidget`, scoped Reset to Defaults, and `UiSlotIds.settingsComponentsPlayer` |
| MODIFY | `feature_settings/presentation` | `lib/src/presentation/widgets/components/settings_components_detail_view.dart` | `SettingsComponentsDetailView` | Wire 5th tab (`SettingsComponentsTab.player`) |
| MODIFY | `feature_settings` | `lib/feature_settings.dart` | public barrel | Export `subtitlePreferencesServiceProvider`, `subtitlePreferencesProvider`, `SubtitlePreferencesViewState` |

### 3.8 `packages/features/feature_library`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `feature_library/presentation` | `lib/src/presentation/providers/library_feature_flags_provider.dart` | `libraryFeatureFlagsProvider` | Add `bool isPlayerEnabled` to flag record |
| MODIFY | `feature_library/presentation` | `lib/src/presentation/providers/library_playback_callback_provider.dart` | `libraryPlaybackCallbackProvider` | Support async `Future<void> Function(MediaPlaybackIntent)?` so caller awaits player pop and triggers refresh |
| MODIFY | `feature_library/presentation` | `lib/src/presentation/widgets/detail/library_media_detail_contract_mapper.dart` | `LibraryMediaDetailContractMapper` | Hide/disable Play/Resume/Restart actions and episode play triggers when `isPlayerEnabled` is `false` |
| MODIFY | `feature_library/presentation` | `lib/src/presentation/widgets/detail/library_media_detail_container_widget.dart` | `LibraryMediaDetailContainerWidget` | Pass `isPlayerEnabled` from `libraryFeatureFlagsProvider`; after awaiting playback callback return, refresh `libraryMediaDetailProvider` and `libraryProvider` |

### 3.9 `apps/openfin_mobile`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `apps/openfin_mobile` | `pubspec.yaml` | package manifest | Add `openfin_player`, `feature_player`, `wakelock_plus`, `screen_brightness`, `flutter_volume_controller` |
| MODIFY | `apps/openfin_mobile/android` | `android/app/src/main/AndroidManifest.xml` | Android manifest | Add `android:supportsPictureInPicture="true"` and `android:resizeableActivity="true"` on `.MainActivity` |
| MODIFY | `apps/openfin_mobile/android` | `android/app/src/main/kotlin/com/openfin/openfin_mobile/MainActivity.kt` | `MainActivity` | Implement `MethodChannel('com.openfin.openfin_mobile/pip')` for manual PiP (API 26+), auto-PiP (API 31+), and `onPictureInPictureModeChanged` events |
| CREATE | `apps/openfin_mobile/data` | `lib/src/data/mobile_player_device_control_service.dart` | `MobilePlayerDeviceControlService` | Implements `PlayerDeviceControlService` using `wakelock_plus`, `screen_brightness`, `flutter_volume_controller`, and Android PiP `MethodChannel` |
| MODIFY | `apps/openfin_mobile/module` | `lib/src/module/mobile_module_catalog.dart` | `MobileModuleCatalog` | Register `PlayerModuleManifest.buildDescriptor()` |
| MODIFY | `apps/openfin_mobile/navigation` | `lib/src/navigation/openfin_mobile_router_provider.dart` | `openfinMobileRouterProvider` | Add top-level fullscreen `GoRoute(path: OpenfinRoutePaths.player)` outside `ShellRoute` wrapped in `ModuleErrorBoundaryWidget` |
| MODIFY | `apps/openfin_mobile/app` | `lib/src/app/openfin_mobile_app.dart` | `OpenfinMobileApp` | Register `FeaturePlayerLocalizations.delegate` |
| MODIFY | `apps/openfin_mobile/app` | `lib/src/app/openfin_mobile_bootstrap.dart` | `OpenfinMobileBootstrap` | Call `OpenfinPlayerBootstrap.ensureInitialized()` (guarded for widget tests), hydrate `PersistentSubtitlePreferencesService`, wire `DioJellyfinPlaybackService`, `MediaKitPlayerEngineFactory`, `MobilePlayerDeviceControlService`, `playerVideoSurfaceBuilderProvider`, `libraryPlaybackCallbackProvider`, and flag/session bridges |
| MODIFY | `apps/openfin_mobile/l10n` | `lib/src/l10n/app_en.arb` & `app_fr.arb` | EN + FR strings | Add `modulePlayerName` and error fallback keys if needed |

---

## 4. Plugins, Feature Flags & UI Slots

### Registered Flags (via `PlayerModuleManifest`)
| FeatureFlagId | Scope | Lifecycle | Default | Depends On | Disabled Behavior |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `capability.player.enabled` | `capability` | `permanent` | `true` | — | Hides Play/Resume/Restart in `feature_library`; disables child flags; blocks `/player` route via `ModuleRegistry.isRouteLocationEnabled` |
| `player.feature.skip_segments` | `capability` | `permanent` | `true` | `capability.player.enabled` | Skips `GET /MediaSegments/{itemId}` and suppresses Skip Intro/Outro/Recap pills |
| `player.feature.autoplay_next_episode` | `capability` | `permanent` | `true` | `capability.player.enabled` | Skips next-episode lookup and suppresses Up Next countdown card |

### UI Slots & Injectable Component Families
- **Injectable Component Slot:** `ComponentSlotIds.videoPlayerHud` (`video.player.hud`) with built-in default `ComponentVariantIds.playerHudLiquidGlass` (`LiquidGlassPlayerHudWidget`), rendered via `ComponentVariantHostWidget` inside `PlayerPage` and exposed in **Settings → UI Components → Player**.
- **Extensible Settings Slot:** `UiSlotIds.settingsComponentsPlayer` (`settings.components.player`) hosted at the bottom of `SettingsComponentsPlayerTabWidget`.

### Error Boundary & Offline Handling
- `PlayerPage` is wrapped in `ModuleErrorBoundaryWidget` at the `/player` route, and the HUD variant inside `PlayerPage` is wrapped in `ComponentVariantHostWidget`'s error boundary so a HUD crash still allows exiting cleanly.
- Unconfigured Jellyfin, `401`/`403` Auth Expired, and offline/fatal stream failures render `PlayerErrorRecoveryWidget` with localized Retry / Open Settings / Close actions; 30s progress ping failures are logged silently without interrupting active playback.

---

## 5. Glass Design System, Reusable Components & Localization (EN + FR)

### Design System Primitives Reused
- `GlassSurfaceWidget` (`GlassSurfaceLevel.regular` / `elevated`), `GlassCardWidget`, `GlassSectionHeaderWidget`, `GlassSwitchTileWidget`, `GlassActionButtonWidget`, `GlassConfirmationDialogWidget`, `GlassEmptyStateWidget`, `GlassNoticeBannerWidget`, `GlassTabbedDetailScaffoldWidget`, `ComponentVariantHostWidget`, `ModuleErrorBoundaryWidget`, `OpenfinSpacing`, `OpenfinRadius`, `OpenfinMotion`, `OpenfinTypography`, `OpenfinGlassThemeExtension`.

### New Reusable Widgets Extracted (`>= 3` or Non-Unique Vocation — Zero `Widget _build...()` Helpers)
- **Domain-agnostic (`packages/openfin_design_system/lib/src/components/player/`):**
  - `PlayerRoundIconButtonWidget` (reused for all 10+ round HUD buttons),
  - `PlayerAnchoredPopoverMenuWidget` + `PlayerPopoverOptionTileWidget` (unified bottom-right-aligned popover for Quality, Audio, Subtitles, More),
  - `PlayerGestureLevelIndicatorWidget` (reused for left brightness & right volume bars),
  - `PlayerFeedbackPillWidget` (reused for double-tap seek & pinch-to-zoom feedback),
  - `PlayerSkipSegmentPillWidget`, `PlayerUpNextCardWidget`, `PlayerTimelineScrubberWidget`, `PlayerTopBarWidget`, `PlayerCenterControlsWidget`, `PlayerBottomBarWidget`, `PlayerLockedOverlayWidget`, `LiquidGlassPlayerHudWidget`, `PlayerSubtitleLivePreviewWidget`.
- **Feature-specific (`packages/features/feature_player/lib/src/presentation/widgets/` & `feature_settings/lib/src/presentation/widgets/components/`):**
  - `PlayerGestureOverlayWidget`, `PlayerErrorRecoveryWidget`, `PlayerLoadingOverlayWidget`, `PlayerSubtitleAppearanceSectionWidget`, `SettingsComponentsPlayerTabWidget`.

### Blur Budget Check (`<= 2` Active `BackdropFilter` Layers)
- **HUD auto-hidden:** **0 active `BackdropFilter` layers** (maximum video FPS).
- **HUD visible:**
  - Top/bottom readability scrims use GPU-cheap `LinearGradient` (`0` blur layers).
  - Round icon buttons & bottom controls use translucent tinted glass borders (`enableBlur: false`) or at most **Layer 1** (`GlassSurfaceWidget` on active overlay pill/card).
  - Anchored popover menu (`PlayerAnchoredPopoverMenuWidget`), Skip pill, Gesture level bar, or Up Next card uses **Layer 1** (or **Layer 2** when open over HUD). Maximum concurrent `BackdropFilter` layers in any region is strictly `<= 2`.
- **Reduced Transparency Mode:** All surfaces delegate to `GlassSurfaceWidget`, switching automatically to high-contrast frosted opaque surfaces with `0` blur.

### New l10n Keys (EN + FR)
- **`feature_player` (`app_en.arb` + `app_fr.arb`):**
  - HUD & tooltips: `playerTooltipBack`, `playerTooltipPlay`, `playerTooltipPause`, `playerTooltipRewind10`, `playerTooltipForward10`, `playerTooltipLock`, `playerTooltipUnlock`, `playerTooltipPip`, `playerTooltipQuality`, `playerTooltipAudio`, `playerTooltipSubtitles`, `playerTooltipMore`, `playerBufferingLabel`.
  - Popovers: `playerPopoverQualityTitle`, `playerQualityAutoDirectPlay`, `playerQualityAutoDirectStream`, `playerQualityAutoHls`, `playerPopoverAudioTitle`, `playerPopoverSubtitlesTitle`, `playerSubtitleOff`, `playerTrackUnknownLanguage`, `playerTrackDefaultBadge`, `playerTrackForcedBadge`, `playerTrackExternalBadge`, `playerPopoverMoreTitle`, `playerAspectRatioSectionTitle`, `playerFitContain`, `playerFitCover`, `playerFitStretch`, `playerSpeedSectionTitle`.
  - Smart continuity: `playerSkipIntro`, `playerSkipOutro`, `playerSkipRecap`, `playerUpNextHeading`, `playerUpNextCountdown` (`{seconds}`), `playerUpNextPlayNow`, `playerUpNextCancel`.
  - Gestures & lock: `playerControlsLockedMessage`, `playerControlsTapToUnlock`, `playerBrightnessSemantics`, `playerVolumeSemantics`.
  - Errors: `playerErrorUnconfiguredTitle`, `playerErrorUnconfiguredMessage`, `playerErrorSessionExpiredTitle`, `playerErrorSessionExpiredMessage`, `playerErrorNetworkTitle`, `playerErrorNetworkMessage`, `playerErrorPlaybackFailedTitle`, `playerErrorPlaybackFailedMessage`, `playerActionRetry`, `playerActionClose`, `playerActionOpenSettings`.
- **`feature_settings` (`app_en.arb` + `app_fr.arb`):**
  - Feature flags: `flagCapabilityPlayerEnabledTitle` / `Description`, `flagPlayerFeatureSkipSegmentsTitle` / `Description`, `flagPlayerFeatureAutoplayNextEpisodeTitle` / `Description`.
  - Components Player tab & slot: `settingsComponentsTabPlayer`, `componentSlotVideoPlayerHudTitle` / `Description`, `componentVariantPlayerHudLiquidGlassTitle` / `Description`, `componentVariantPlayerHudLiquidGlassRatioBadge`, `settingsPlayerSubtitleSectionTitle`, `settingsPlayerSubtitleSectionSubtitle`, `settingsPlayerSubtitleBackgroundTitle`, `settingsPlayerSubtitleBackgroundSubtitle`, `settingsPlayerSubtitleOpacityTitle`, `settingsPlayerSubtitleFontSizeTitle`, `settingsPlayerSubtitleLivePreviewTitle`, `settingsPlayerSubtitleLivePreviewSample`, `settingsPlayerSubtitleFormatNote`, `componentsPlayerResetButton`, `componentsPlayerResetDialogTitle`, `componentsPlayerResetDialogMessage`.

---

## 6. Documentation Plan
- **Package READMEs to create:** `packages/openfin_player/README.md`, `packages/features/feature_player/README.md`.
- **Package READMEs to update:** `packages/openfin_core/README.md`, `packages/openfin_connector_jellyfin/README.md`, `packages/openfin_design_system/README.md`, `packages/features/feature_settings/README.md`, `packages/features/feature_library/README.md`, `apps/openfin_mobile/README.md`.
- **Complex Logic Requiring Detailed Inline Comments:**
  - `DioJellyfinPlaybackService` & `JellyfinLibmpvDeviceProfileBuilder` (WHY `libmpv` direct-play profiles are declared, reverse-proxy subpath URL resolution, silent `404`/`501` `MediaSegments` handling).
  - `JellyfinNextEpisodeResolver` (cross-season `S(N+1)E01` traversal, Specials `S00` exclusion, unreleased/virtual episode filtering).
  - `PlayerSessionNotifier` (Direct Play → automatic HLS fallback guard against infinite retry loops, HLS track-switch `PlaybackInfo` renegotiation preserving timestamp, 30s throttled progress timer + immediate event pings, in-session language carry-over without mutating global Jellyfin user preferences, Up Next `Outro` vs final-15s trigger & cancel suppression, PiP vs background pause lifecycle).
  - `PlayerAnchoredPopoverMenuWidget` (exact `CompositedTransformFollower` `topRight` → `bottomRight` geometry & viewport clamping).

---

## 7. Targeted Test Plan

All tests follow `<tested_class_snake_case>_test.dart`, root group `<TestedClassName>Test`, `<method>_[<case>_]<expectedResult>` naming, and `Context` / `Expected result` comments.

### Unit Tests
1. **`packages/openfin_core/test/`:**
   - `domain/models/preferences/subtitle_appearance_preferences_test.dart` — defaults, clamping, equality.
   - `data/services/preferences/persistent_subtitle_preferences_service_test.dart` — read/update/reset, validation errors (`emptySubtitlePreferencesUpdate`, out-of-range font size/opacity), corrupted JSON recovery.
   - `data/services/bootstrap/local_startup_preferences_hydration_service_test.dart` — update existing test to verify `subtitlePreferences` parallel hydration & recovery.
   - `domain/registry/default_component_catalog_test.dart` — update existing test to verify `ComponentSlotIds.videoPlayerHud` & `ComponentVariantIds.playerHudLiquidGlass`.
2. **`packages/openfin_connector_jellyfin/test/`:**
   - `data/mappers/jellyfin_playback_info_mapper_test.dart` — Direct Play, Direct Stream, HLS transcoding URLs (with reverse-proxy subpath), audio/subtitle track mapping, `forceTranscoding`.
   - `data/mappers/jellyfin_next_episode_resolver_test.dart` — next episode in same season, cross-season `S01E10` → `S02E01`, skips `S00` Specials, skips unreleased/virtual episodes, returns `null` on series finale.
   - `data/services/dio_jellyfin_playback_service_test.dart` — `getPlaybackInfo` (including `maxStreamingBitrate` & `mediaSourceId`), `reportPlaybackStart`/`Progress`/`Stopped`, `getMediaSegments` (`200` parsed segments + silent `404`/`501` empty success), `401` session expired & network timeout mapping.
3. **`packages/openfin_player/test/`:**
   - `data/media_kit_track_mapper_test.dart` — track mapping and external subtitle handling.
   - `presentation/media_kit_video_fit_mapper_test.dart` — `contain`/`cover`/`stretch` → `BoxFit`.
   - `presentation/media_kit_subtitle_configuration_mapper_test.dart` — background on/off, opacity, font size mapping.
4. **`packages/features/feature_player/test/`:**
   - `domain/player_track_continuity_resolver_test.dart` — carries over audio/subtitle language codes across episodes, falls back cleanly when absent.
   - `domain/player_active_segment_resolver_test.dart` — detects active `Intro`/`Outro`/`Recap`, triggers Up Next at `Outro` start or final 15s, respects cancelled state.
   - `l10n/player_title_formatter_test.dart` — `S02E05 — Episode Title` formatting & Movie title formatting.
   - `presentation/providers/player_session_notifier_test.dart` — launch Resume vs Restart, Direct Play → automatic HLS fallback, HLS audio/subtitle track renegotiation at current timestamp, 30s throttled progress sync + immediate pause/resume/seek/track-switch/stop pings, Control Lock, Skip Segment jump, Up Next 10s countdown & in-place episode transition + Cancel dismissal, feature flags `player.feature.skip_segments` & `player.feature.autoplay_next_episode` OFF suppression, background pause vs PiP continuation.

### Widget Tests
1. **`packages/openfin_design_system/test/`:**
   - `components/player/liquid_glass_player_hud_widget_test.dart` — HUD auto-hide (`0` `BackdropFilter` when hidden), Top/Center/Bottom layout, Control Lock overlay, PiP button hidden when unsupported, Reduced Transparency mode.
   - `components/player/player_anchored_popover_menu_widget_test.dart` — verifies popover's bottom-right corner aligns horizontally with trigger button's top-right corner and sits above it.
   - `components/player/player_up_next_card_widget_test.dart` — renders countdown, Play Now/Cancel callbacks, fallback when thumbnail URL is null.
   - `components/player/player_gesture_level_indicator_widget_test.dart` — left (brightness) vs right (volume) positioning with edge margin and icon underneath.
2. **`packages/features/feature_player/test/`:**
   - `presentation/pages/player_page_test.dart` — gesture interactions (double-tap accumulation without revealing full HUD, pinch-to-zoom, Control Lock blocks gestures), error recovery states (unconfigured, `401`, offline), `ModuleErrorBoundaryWidget` isolation, EN + FR rendering.
3. **`packages/features/feature_settings/test/`:**
   - `presentation/widgets/components/settings_components_player_tab_widget_test.dart` — renders `video.player.hud` slot card, toggles subtitle background, adjusts opacity/font size with live preview update, scoped Reset to Defaults.
4. **`packages/features/feature_library/test/`:**
   - `presentation/widgets/detail/library_media_detail_container_widget_test.dart` — update/add cases verifying `capability.player.enabled == false` hides Play/Resume/Restart actions while keeping Favorite/Watched active, and returning from playback callback refreshes detail state.
5. **`apps/openfin_mobile/test/`:**
   - `navigation/openfin_mobile_player_route_test.dart` — verifies `/player` hides Floating Glass Dock, redirects cleanly when `capability.player.enabled` is toggled OFF, and returns cleanly to Library.

---

## 8. Execution Order
1. **Step 1 — Workspace & `openfin_core` Contracts:** Update root `pubspec.yaml`, add constants, models, `BaseRequest` subclasses, `JellyfinPlaybackService`, `OpenfinPlayerEngine`, `PlayerDeviceControlService`, `SubtitlePreferencesService`, `DefaultComponentCatalog`, startup hydration, and `openfin_core` unit tests.
2. **Step 2 — `openfin_connector_jellyfin` Playback Service:** Implement `JellyfinLibmpvDeviceProfileBuilder`, DTOs, mappers, `JellyfinNextEpisodeResolver`, `DioJellyfinPlaybackService`, and connector unit tests.
3. **Step 3 — `openfin_player` (`media_kit`) Adapter:** Scaffold `packages/openfin_player`, implement `OpenfinPlayerBootstrap`, `MediaKitPlayerEngine`, `MediaKitPlayerEngineFactory`, `MediaKitVideoSurfaceWidget`, mappers, README, and unit tests.
4. **Step 4 — `openfin_design_system` Liquid Glass HUD Primitives:** Implement `PlayerHudContract`, `LiquidGlassPlayerHudWidget`, anchored popover, gesture indicator, feedback pill, skip pill, Up Next card, subtitle live preview, barrel exports, and widget tests.
5. **Step 5 — `feature_player` Module:** Scaffold `packages/features/feature_player`, implement `PlayerModuleManifest`, domain resolvers, EN+FR ARB localizations, `PlayerSessionNotifier`, `PlayerHudContractMapper`, `PlayerGestureOverlayWidget`, `PlayerErrorRecoveryWidget`, `PlayerPage`, README, and unit/widget tests.
6. **Step 6 — `feature_settings` & `feature_library` Integration:** Add **Settings → UI Components → Player** tab + `SubtitlePreferencesNotifier` + flag/slot l10n labels; wire `capability.player.enabled` gating and post-playback refresh in `feature_library`.
7. **Step 7 — `apps/openfin_mobile` Composition Root & Android PiP:** Configure `AndroidManifest.xml` & `MainActivity.kt`, implement `MobilePlayerDeviceControlService`, register `PlayerModuleManifest`, add `/player` route outside `ShellRoute`, wire `OpenfinMobileBootstrap` overrides, write ADR-0010, and run `melos run format:check`, `melos run analyze`, `melos run test`, and `melos run verify:boundaries`.

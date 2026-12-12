# Implementation Plan — Dynamic Jellyfin Transcoding Quality Selector & Multi-Version Source Picker (#35)

> **Tracking & Workspace**
> - **GitHub Issue:** [#35](https://github.com/NottarJohnny/Openfin/issues/35)
> - **Branch & Worktree:** `feat/35-player-quality-source-picker` at `C:\Users\johnn\Documents\DEV\openfin-worktrees\feat-35-player-quality-source-picker`

---

## 1. Objective & Scope

Deliver end-to-end dynamic Jellyfin transcoding quality selection and multi-version physical `MediaSource` picking across Openfin's Media Detail and Fullscreen Video Player flows:
- **Pre-Launch Multi-Version Picker (`feature_library` + `openfin_design_system`)**: Display a reusable Glass version selector on Jellyfin Movie details and Series Episode cards whenever an item exposes more than one physical `MediaSource` (`> 1`) and `capability.player.enabled` is active, forwarding the chosen `mediaSourceId` in `MediaPlaybackIntent`.
- **In-Player Dynamic Quality Selector (`feature_player` + `openfin_connector_jellyfin`)**: Populate the Quality popover with `Auto (Original)` plus a 14-preset transcoding ladder filtered against the active source's native resolution (ultrawide-aware) and bitrate. Selecting a manual preset forces server-side HLS transcoding capped via `MaxStreamingBitrate` and `CodecProfiles` (`Height <= maxVideoHeight`); selecting `Auto (Original)` restores Direct Play.
- **In-Player Physical Version Switcher (`feature_player`)**: Conditionally display a `Version` section inside the Quality popover when `playbackInfo.sources.length > 1`, preserving playback position (clamped to shorter cuts), play/pause state (`autoPlay`), playback speed, and audio/subtitle language continuity.
- **Resilient Switching & Rollback (`feature_player`)**: Guard rapid switches with a monotonic generation counter, explicitly report `Sessions/Playing/Stopped` on superseded server sessions, auto-reset ineligible quality caps to `Auto (Original)` on lower-tier version switches, escalate HTTP `401` to `PlayerSessionErrorKind.sessionExpired`, and roll back to the previous working stream with a localized transient HUD notice on `403` / network / `5xx` / engine open failures.

---

## 2. Architectural Impact & Core Contracts

- **Packages Created:** None.
- **Packages Modified:** `openfin_core`, `openfin_connector_jellyfin`, `openfin_player`, `openfin_design_system`, `feature_library`, `feature_player`.
- **Dependency Graph Check:** Strictly compliant with `.agents/rules/architecture.md` (unidirectional dependencies, barrel-only external imports, zero cross-feature imports).
- **Feature Flags:** **Zero new feature flags** — governed strictly by existing `capability.player.enabled`, `module.library`, and `player.feature.autoplay_next_episode`.
- **Core Request/Result & Model Extensions (`openfin_core`):**
  - `MediaPlaybackIntent`: optional `mediaSourceId`.
  - `JellyfinPlaybackSource`: optional `sizeBytes`, `videoWidth`, `videoHeight`, `resolutionLabel`, `dynamicRangeLabel`, `videoCodecLabel`.
  - `JellyfinMediaDetail` & `JellyfinEpisodeItem`: unmodifiable `List<JellyfinMediaSourceOption> mediaSources`.
  - `GetJellyfinPlaybackInfoRequest`: optional `maxVideoHeight`.
  - `OpenPlayerMediaRequest`: optional `bool autoPlay` (default `true`).
- **ADR Required:** **No** — extends existing Request/Model contracts within established package boundaries without adding third-party dependencies.

---

## 3. Exact File & Class Inventory (1 Class Per File)

### 3.1 `packages/openfin_core`
| Action | Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `domain/models/jellyfin` | `packages/openfin_core/lib/src/domain/models/jellyfin/jellyfin_media_source_option.dart` | `JellyfinMediaSourceOption` | Immutable pre-launch physical `MediaSource` metadata for movies & episodes |
| CREATE | `domain/models/jellyfin` | `packages/openfin_core/lib/src/domain/models/jellyfin/jellyfin_media_source_formatted_label.dart` | `JellyfinMediaSourceFormattedLabel` | Immutable pair of formatted version `title` and optional technical `subtitle` |
| CREATE | `domain/models/jellyfin` | `packages/openfin_core/lib/src/domain/models/jellyfin/jellyfin_media_source_label_formatter.dart` | `JellyfinMediaSourceLabelFormatter` | Pure-Dart formatter producing `Resolution · HDR · Codec · Container · Bitrate · Size` summaries with localized fallback titles |
| MODIFY | `domain/models/detail` | `packages/openfin_core/lib/src/domain/models/detail/media_playback_intent.dart` | `MediaPlaybackIntent` | Add optional `mediaSourceId` |
| MODIFY | `domain/models/jellyfin` | `packages/openfin_core/lib/src/domain/models/jellyfin/jellyfin_playback_source.dart` | `JellyfinPlaybackSource` | Add optional `sizeBytes` and primary video metadata fields |
| MODIFY | `domain/models/jellyfin` | `packages/openfin_core/lib/src/domain/models/jellyfin/jellyfin_media_detail.dart` | `JellyfinMediaDetail` | Add unmodifiable `mediaSources` list |
| MODIFY | `domain/models/jellyfin` | `packages/openfin_core/lib/src/domain/models/jellyfin/jellyfin_episode_item.dart` | `JellyfinEpisodeItem` | Add unmodifiable `mediaSources` list |
| MODIFY | `domain/requests/jellyfin` | `packages/openfin_core/lib/src/domain/requests/jellyfin/get_jellyfin_playback_info_request.dart` | `GetJellyfinPlaybackInfoRequest` | Add optional `maxVideoHeight` |
| MODIFY | `domain/requests/player` | `packages/openfin_core/lib/src/domain/requests/player/open_player_media_request.dart` | `OpenPlayerMediaRequest` | Add optional `autoPlay` (default `true`) |
| MODIFY | `barrel` / `docs` | `packages/openfin_core/lib/openfin_core.dart`, `README.md` | — | Export new models/formatter and update package overview |

### 3.2 `packages/openfin_connector_jellyfin` & `packages/openfin_player`
| Action | Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `data/mappers` | `packages/openfin_connector_jellyfin/lib/src/data/mappers/jellyfin_source_video_metadata.dart` | `JellyfinSourceVideoMetadata` | Immutable value holder for extracted primary video dimensions and badges |
| CREATE | `data/mappers` | `packages/openfin_connector_jellyfin/lib/src/data/mappers/jellyfin_media_source_option_mapper.dart` | `JellyfinMediaSourceOptionMapper` | Maps `JellyfinMediaSourceDto` lists to `JellyfinMediaSourceOption` and extracts `JellyfinSourceVideoMetadata` |
| MODIFY | `data/dtos` | `packages/openfin_connector_jellyfin/lib/src/data/dtos/jellyfin_media_source_dto.dart` | `JellyfinMediaSourceDto` | Parse `Size` (`sizeBytes`) and add lenient `tryFromJson` |
| MODIFY | `data/dtos` | `packages/openfin_connector_jellyfin/lib/src/data/dtos/jellyfin_media_detail_dto.dart` | `JellyfinMediaDetailDto` | Parse `MediaSources` array |
| MODIFY | `data/dtos` | `packages/openfin_connector_jellyfin/lib/src/data/dtos/jellyfin_episode_item_dto.dart` | `JellyfinEpisodeItemDto` | Parse `MediaSources` array |
| MODIFY | `data/mappers` | `packages/openfin_connector_jellyfin/lib/src/data/mappers/jellyfin_media_detail_mapper.dart` | `JellyfinMediaDetailMapper` | Map `mediaSources` onto `JellyfinMediaDetail` |
| MODIFY | `data/mappers` | `packages/openfin_connector_jellyfin/lib/src/data/mappers/jellyfin_episode_item_mapper.dart` | `JellyfinEpisodeItemMapper` | Map `mediaSources` onto `JellyfinEpisodeItem` |
| MODIFY | `data/mappers` | `packages/openfin_connector_jellyfin/lib/src/data/mappers/jellyfin_playback_info_mapper.dart` | `JellyfinPlaybackInfoMapper` | Populate `sizeBytes` and video metadata on `JellyfinPlaybackSource` |
| MODIFY | `data/mappers` | `packages/openfin_connector_jellyfin/lib/src/data/mappers/jellyfin_libmpv_device_profile_builder.dart` | `JellyfinLibmpvDeviceProfileBuilder` | Clear `DirectPlayProfiles` when capped/forced, add `CodecProfiles` `Height <= maxVideoHeight`, restore Direct Play in Auto |
| MODIFY | `data/services` | `packages/openfin_connector_jellyfin/lib/src/data/services/dio_jellyfin_media_detail_service.dart` | `DioJellyfinMediaDetailService` | Append `MediaSources` to `fields` in `getSeasonEpisodes` and `getNextUpEpisode` |
| MODIFY | `data/services` | `packages/openfin_connector_jellyfin/lib/src/data/services/dio_jellyfin_playback_service.dart` | `DioJellyfinPlaybackService` | Disable `EnableDirectPlay`/`EnableDirectStream` when capped/forced and forward `maxVideoHeight` |
| MODIFY | `docs` | `packages/openfin_connector_jellyfin/README.md` | — | Document multi-version parsing and dynamic bitrate/height ceilings |
| MODIFY | `data` | `packages/openfin_player/lib/src/data/media_kit_player_engine.dart` | `MediaKitPlayerEngine` | Forward `play: request.autoPlay` to `_player.open(...)` |

### 3.3 `packages/openfin_design_system`
| Action | Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `components/media_detail` | `packages/openfin_design_system/lib/src/components/media_detail/media_detail_version_option_data.dart` | `MediaDetailVersionOptionData` | Pure-UI version option descriptor |
| CREATE | `components/media_detail` | `packages/openfin_design_system/lib/src/components/media_detail/media_detail_version_selector_data.dart` | `MediaDetailVersionSelectorData` | Pure-UI version selector contract |
| CREATE | `components/media_detail` | `packages/openfin_design_system/lib/src/components/media_detail/media_detail_version_selector_widget.dart` | `MediaDetailVersionSelectorWidget` | Zero-blur reusable Glass selector trigger (standard + compact modes) |
| CREATE | `components/media_detail` | `packages/openfin_design_system/lib/src/components/media_detail/media_detail_version_picker_dialog_widget.dart` | `MediaDetailVersionPickerDialogWidget` | Reusable elevated Glass modal dialog using `GlassModalDialogWidget` + `GlassSelectableListTileWidget` |
| CREATE | `components/player` | `packages/openfin_design_system/lib/src/components/player/player_transient_notice_widget.dart` | `PlayerTransientNoticeWidget` | Reusable compact Liquid Glass notice banner at top-center of HUD |
| MODIFY | `components/media_detail` | `media_detail_contract.dart`, `standard_poster_media_detail_widget.dart`, `media_detail_episode_data.dart`, `media_detail_episode_card_widget.dart` | — | Render `MediaDetailVersionSelectorWidget` on movies & episode cards |
| MODIFY | `components/player` | `player_hud_contract.dart`, `liquid_glass_player_hud_widget.dart`, `player_popover_option_tile_widget.dart` | — | Mount `PlayerTransientNoticeWidget` at top-center; allow `maxLines: 2` on popover subtitles |
| MODIFY | `barrel` / `docs` | `packages/openfin_design_system/lib/openfin_design_system.dart`, `README.md` | — | Export new components and update package overview |

### 3.4 `packages/features/feature_library`
| Action | Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `presentation/providers` | `library_media_detail_view_state.dart`, `library_media_detail_notifier.dart` | `LibraryMediaDetailViewState`, `LibraryMediaDetailNotifier` | Track per-item `selectedMediaSourceIdByItemId` with stale-ID pruning on reload |
| MODIFY | `presentation/widgets/detail` | `library_media_detail_contract_mapper.dart`, `library_media_detail_container_widget.dart` | `LibraryMediaDetailContractMapper`, `LibraryMediaDetailContainerWidget` | Map version selectors (movies & episodes with `> 1` source when `isPlayerEnabled`) and forward `mediaSourceId` in `MediaPlaybackIntent` |
| MODIFY | `l10n` / `docs` | `app_en.arb`, `app_fr.arb`, generated l10n, `README.md` | — | Add EN+FR version picker strings, regenerate l10n, update README |

### 3.5 `packages/features/feature_player`
| Action | Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `domain` | `packages/features/feature_player/lib/src/domain/player_quality_preset.dart` | `PlayerQualityPreset` | Immutable manual quality preset descriptor |
| CREATE | `domain` | `packages/features/feature_player/lib/src/domain/player_quality_preset_catalog.dart` | `PlayerQualityPresetCatalog` | 14-preset ladder + ultrawide-aware `filterForSource` & `isPresetValidForSource` |
| CREATE | `domain` | `packages/features/feature_player/lib/src/domain/player_transient_notice_kind.dart` | `PlayerTransientNoticeKind` | Non-fatal transient HUD notice categories |
| CREATE | `domain` | `packages/features/feature_player/lib/src/domain/player_session_switch_snapshot.dart` | `PlayerSessionSwitchSnapshot` | Pre-switch rollback snapshot |
| MODIFY | `presentation/state` | `player_session_view_state.dart` | `PlayerSessionViewState` | Add `selectedQualityPreset`, `isSwitchingStream` (folded into `isBuffering`), `transientNoticeKind` |
| MODIFY | `presentation/providers` | `player_session_notifier.dart` | `PlayerSessionNotifier` | Honor `intent.mediaSourceId`, add `selectQualityPreset` / `selectMediaSource` / `dismissTransientNotice`, unified generation-guarded `_switchStream` with previous-session stop, duration clamping, version preset re-validation, rollback & `401` escalation, Up Next & HLS track-switch cap preservation |
| MODIFY | `presentation/mappers` | `player_hud_contract_mapper.dart` | `PlayerHudContractMapper` | Populate Quality & conditional Version popover sections and map transient notices |
| MODIFY | `presentation/pages` | `player_page.dart` | `PlayerPage` | Wire quality, version, and transient notice callbacks |
| MODIFY | `barrel` / `l10n` / `docs` | `feature_player.dart`, `app_en.arb`, `app_fr.arb`, generated l10n, `README.md` | — | Export new domain types, add EN+FR strings, regenerate l10n, update README |

---

## 4. Glass Design System & Localization Invariants

- **Blur Budget (`<= 2` active `BackdropFilter` layers)**: `MediaDetailVersionSelectorWidget` sets `enableBlur: false` (zero blur in scrolling lists/cards); `MediaDetailVersionPickerDialogWidget` uses `GlassModalDialogWidget` (`elevated`); `PlayerTransientNoticeWidget` mounts strictly when a notice is active and sits spatially disjoint from bottom HUD buttons.
- **Reduced Transparency & Motion**: Inherited automatically via `GlassSurfaceWidget` and `OpenfinMotion`.
- **Localization**: Complete EN + FR ARB keys in both `feature_library` and `feature_player`, zero hardcoded UI strings.

---

## 5. Targeted Test Plan & Execution Order

1. **`openfin_core`**: `JellyfinMediaSourceLabelFormatter` (full metadata, missing fields, blank/raw-ID fallback, Mbps/Kbps & GB/MB/KB formatting), `MediaPlaybackIntent` / `GetJellyfinPlaybackInfoRequest` / `OpenPlayerMediaRequest` equality.
2. **`openfin_connector_jellyfin`**: `JellyfinLibmpvDeviceProfileBuilder` (Auto vs capped vs forced + `CodecProfiles` `Height`), `DioJellyfinPlaybackService` (`EnableDirectPlay`/`EnableDirectStream`, `maxVideoHeight`), `JellyfinMediaSourceOptionMapper` & DTO/service `MediaSources` parsing.
3. **`openfin_design_system`**: `MediaDetailVersionSelectorWidget` (standard + compact + modal dialog selection), `PlayerTransientNoticeWidget` (render + dismiss).
4. **`feature_library`**: `LibraryMediaDetailNotifier` & `LibraryMediaDetailContractMapper` (version selector visibility when `> 1` source and `isPlayerEnabled`, `mediaSourceId` handoff, stale selection pruning).
5. **`feature_player`**: `PlayerQualityPresetCatalog` (14 presets, ultrawide 4K/1080p filtering, missing metadata fallback), `PlayerSessionNotifier` (initial `mediaSourceId`, quality switch, version switch, paused state preservation, shorter cut clamping, rapid switch generation cancellation, lower-tier version reset to Auto + failed Auto renegotiation rollback, `403` / `5xx` / engine open rollback, `401` escalation, Up Next cap preservation), and `PlayerHudContractMapper`.
6. **Verification Gate**: `flutter gen-l10n`, `melos run format:check`, `melos run analyze` (0 errors, 0 warnings), `melos run test`, `melos run verify:boundaries`.

# Implementation Plan — TV Series Episode Management & In-Player Episode Navigation (#36)

> **Tracking & Workspace**
> - **GitHub Issue:** [#36](https://github.com/NottarJohnny/Openfin/issues/36)
> - **Pull Request:** [#42](https://github.com/NottarJohnny/Openfin/pull/42)
> - **Branch & Worktree:** `feat/36-series-episode-management` at `C:\Users\johnn\Documents\DEV\openfin-worktrees\feat-36-series-episode-management`

---

## 1. Architectural Impact & Dependencies
- **Packages Created / Modified:**
  - **Modified:**
    - `packages/openfin_core` — Add `JellyfinAdjacentEpisodes` domain model, `GetJellyfinAdjacentEpisodesRequest` contract, and `JellyfinPlaybackService.getAdjacentEpisodes(...)` (plus `UnconfiguredJellyfinPlaybackService` fallback); clarify season-ID Dartdoc on `ToggleJellyfinPlayedRequest` and `JellyfinMediaDetailService.togglePlayed`.
    - `packages/openfin_connector_jellyfin` — Extend `JellyfinNextEpisodeResolver` with `resolveAdjacentEpisodes(...)` (with strict `Season 0` Specials isolation) and implement `DioJellyfinPlaybackService.getAdjacentEpisodes(...)`.
    - `packages/openfin_design_system` — Introduce domain-agnostic Liquid Glass popover primitives (`GlassPopoverMenuItemData`, `GlassPopoverMenuTileWidget`, `GlassPopoverMenuSurfaceWidget`, `GlassAnchoredPopoverController`, `GlassAnchoredPopoverTriggerWidget`), refactor `PlayerAnchoredPopoverMenuWidget` onto `GlassPopoverMenuSurfaceWidget`, extract `MediaDetailEpisodeThumbnailWidget`, redesign `MediaDetailEpisodeCardWidget` + `MediaDetailEpisodeData`, add disabled visual/semantic state to `PlayerRoundIconButtonWidget`, and add optional Previous/Next episode controls to `PlayerHudContract`, `PlayerBottomBarWidget`, and `LiquidGlassPlayerHudWidget`.
    - `packages/features/feature_library` — Add `LibrarySeasonWatchedPolicy` domain helper, add `togglingSeasonIds` + `toggleSeasonPlayed(...)` + post-mutation detail/NextUp/grid refresh in `LibraryMediaDetailNotifier` & `LibraryMediaDetailViewState`, add `unplayedEpisodeCount` propagation to `LibraryNotifier.applyDetailItemMutation`, wire episode popover actions (*Mark as watched/unwatched*, *Restart from beginning*) and selected-season quick action in `LibraryMediaDetailContractMapper` & `LibraryMediaDetailContainerWidget`, and add EN + FR l10n keys.
    - `packages/features/feature_catalogue` — Update `CatalogueMediaDetailContractMapper._mapEpisodeCard` so Seerr episode cards adopt the redesigned full-width synopsis layout while cleanly omitting both the thumbnail Play overlay and the `⋮` overflow button (and disabling long-press).
    - `packages/features/feature_player` — Add `previousEpisode` state to `PlayerSessionViewState`, fetch adjacent episodes unconditionally for TV series in `PlayerSessionNotifier` (independent of `player.feature.autoplay_next_episode`), add `playPreviousEpisodeNow()` / shared `_transitionToEpisode(...)` starting at `00:00`, wire `PlayerHudContractMapper` and `PlayerPage`, and add EN + FR l10n keys.
  - **Created:** None (no new packages; zero changes required in `apps/*`).
- **Dependency Graph Check:** Confirmed 100% compliant.
  - Zero `pubspec.yaml` dependency additions across all packages.
  - `openfin_core` keeps zero internal Openfin dependencies.
  - `openfin_design_system` keeps zero dependency on `openfin_core`, connectors, or features.
  - Zero horizontal `feature_* → feature_*` imports; all cross-package imports remain strictly barrel-only (`package:<pkg>/<pkg>.dart`).
- **ADR Required:** No.

## 2. Core Contracts (Requests & Results)
- **Requests (`BaseRequest` subclasses):**
  - `GetJellyfinAdjacentEpisodesRequest` (`packages/openfin_core/lib/src/domain/requests/jellyfin/get_jellyfin_adjacent_episodes_request.dart`)
    - Extends `BaseRequest` with `actionType: ResultActionType.fetch`.
    - Fields: `serverUrl`, `userId`, `deviceId`, `accessToken`, `seriesId`, `currentEpisodeId`, optional `currentSeasonNumber`, optional `currentEpisodeNumber`, optional `correlationId`, optional `serverId`.
    - Validation (in `DioJellyfinPlaybackService`): enforces canonical HTTPS `serverUrl` via `OpenfinServerUrlValidator`, non-empty `userId`/`deviceId`/`accessToken`, and safe non-empty `seriesId` path segment.
    - Security invariant: `toString()` always redacts `accessToken` with `JellyfinSessionCredentials.redactedSecretPlaceholder`.
  - `ToggleJellyfinPlayedRequest` (`packages/openfin_core/lib/src/domain/requests/jellyfin/toggle_jellyfin_played_request.dart`) *(existing — Dartdoc update only)*
- **Models & Results (`ObjectResult<T>` / `ActionResult`):**
  - `JellyfinAdjacentEpisodes` (`packages/openfin_core/lib/src/domain/models/jellyfin/jellyfin_adjacent_episodes.dart`)
    - Immutable value object holding `final JellyfinNextEpisodeTarget? previousEpisode;` and `final JellyfinNextEpisodeTarget? nextEpisode;`, `static const empty`, and convenience getters `hasPrevious` / `hasNext`.
  - `JellyfinPlaybackService.getAdjacentEpisodes(GetJellyfinAdjacentEpisodesRequest request)` → `Future<ObjectResult<JellyfinAdjacentEpisodes>>`
  - `JellyfinMediaDetailService.togglePlayed(ToggleJellyfinPlayedRequest request)` → `Future<ActionResult>` *(reused as-is for episode and season played toggles)*.

## 3. Exact File & Class Inventory (1 Class Per File)
- `openfin_core`:
  - CREATE `packages/openfin_core/lib/src/domain/models/jellyfin/jellyfin_adjacent_episodes.dart` (`JellyfinAdjacentEpisodes`)
  - CREATE `packages/openfin_core/lib/src/domain/requests/jellyfin/get_jellyfin_adjacent_episodes_request.dart` (`GetJellyfinAdjacentEpisodesRequest`)
  - MODIFY `packages/openfin_core/lib/src/domain/services/jellyfin/jellyfin_playback_service.dart` (`JellyfinPlaybackService`)
  - MODIFY `packages/openfin_core/lib/src/data/services/jellyfin/unconfigured_jellyfin_playback_service.dart` (`UnconfiguredJellyfinPlaybackService`)
  - MODIFY `packages/openfin_core/lib/src/domain/requests/jellyfin/toggle_jellyfin_played_request.dart` (`ToggleJellyfinPlayedRequest`)
  - MODIFY `packages/openfin_core/lib/src/domain/services/jellyfin/jellyfin_media_detail_service.dart` (`JellyfinMediaDetailService`)
  - MODIFY `packages/openfin_core/lib/openfin_core.dart` (barrel exports)
  - MODIFY `packages/openfin_core/README.md`
- `openfin_connector_jellyfin`:
  - MODIFY `packages/openfin_connector_jellyfin/lib/src/data/mappers/jellyfin_next_episode_resolver.dart` (`JellyfinNextEpisodeResolver`)
  - MODIFY `packages/openfin_connector_jellyfin/lib/src/data/services/dio_jellyfin_playback_service.dart` (`DioJellyfinPlaybackService`)
  - MODIFY `packages/openfin_connector_jellyfin/README.md`
- `openfin_design_system`:
  - CREATE `packages/openfin_design_system/lib/src/components/controls/glass_popover_menu_item_data.dart` (`GlassPopoverMenuItemData`)
  - CREATE `packages/openfin_design_system/lib/src/components/controls/glass_popover_menu_tile_widget.dart` (`GlassPopoverMenuTileWidget`)
  - CREATE `packages/openfin_design_system/lib/src/components/controls/glass_popover_menu_surface_widget.dart` (`GlassPopoverMenuSurfaceWidget`)
  - CREATE `packages/openfin_design_system/lib/src/components/controls/glass_anchored_popover_controller.dart` (`GlassAnchoredPopoverController`)
  - CREATE `packages/openfin_design_system/lib/src/components/controls/glass_anchored_popover_trigger_widget.dart` (`GlassAnchoredPopoverTriggerWidget`)
  - MODIFY `packages/openfin_design_system/lib/src/components/player/player_anchored_popover_menu_widget.dart` (`PlayerAnchoredPopoverMenuWidget`)
  - CREATE `packages/openfin_design_system/lib/src/components/media_detail/media_detail_episode_thumbnail_widget.dart` (`MediaDetailEpisodeThumbnailWidget`)
  - MODIFY `packages/openfin_design_system/lib/src/components/media_detail/media_detail_episode_data.dart` (`MediaDetailEpisodeData`)
  - MODIFY `packages/openfin_design_system/lib/src/components/media_detail/media_detail_episode_card_widget.dart` (`MediaDetailEpisodeCardWidget`)
  - MODIFY `packages/openfin_design_system/lib/src/components/player/player_round_icon_button_widget.dart` (`PlayerRoundIconButtonWidget`)
  - MODIFY `packages/openfin_design_system/lib/src/components/player/player_hud_contract.dart` (`PlayerHudContract`)
  - MODIFY `packages/openfin_design_system/lib/src/components/player/player_bottom_bar_widget.dart` (`PlayerBottomBarWidget`)
  - MODIFY `packages/openfin_design_system/lib/src/components/player/liquid_glass_player_hud_widget.dart` (`LiquidGlassPlayerHudWidget`)
  - MODIFY `packages/openfin_design_system/lib/openfin_design_system.dart` (barrel exports)
  - MODIFY `packages/openfin_design_system/README.md`
- `feature_library`:
  - CREATE `packages/features/feature_library/lib/src/domain/library_season_watched_policy.dart` (`LibrarySeasonWatchedPolicy`)
  - MODIFY `packages/features/feature_library/lib/src/presentation/providers/library_media_detail_view_state.dart` (`LibraryMediaDetailViewState`)
  - MODIFY `packages/features/feature_library/lib/src/presentation/providers/library_media_detail_notifier.dart` (`LibraryMediaDetailNotifier`)
  - MODIFY `packages/features/feature_library/lib/src/presentation/providers/library_notifier.dart` (`LibraryNotifier`)
  - MODIFY `packages/features/feature_library/lib/src/presentation/widgets/detail/library_media_detail_contract_mapper.dart` (`LibraryMediaDetailContractMapper`)
  - MODIFY `packages/features/feature_library/lib/src/presentation/widgets/detail/library_media_detail_container_widget.dart` (`LibraryMediaDetailContainerWidget`)
  - MODIFY `packages/features/feature_library/lib/src/l10n/app_en.arb` & `app_fr.arb` + regenerate `flutter gen-l10n`
  - MODIFY `packages/features/feature_library/README.md`
- `feature_catalogue`:
  - MODIFY `packages/features/feature_catalogue/lib/src/presentation/widgets/detail/catalogue_media_detail_contract_mapper.dart` (`CatalogueMediaDetailContractMapper`)
- `feature_player`:
  - MODIFY `packages/features/feature_player/lib/src/presentation/state/player_session_view_state.dart` (`PlayerSessionViewState`)
  - MODIFY `packages/features/feature_player/lib/src/presentation/providers/player_session_notifier.dart` (`PlayerSessionNotifier`)
  - MODIFY `packages/features/feature_player/lib/src/presentation/mappers/player_hud_contract_mapper.dart` (`PlayerHudContractMapper`)
  - MODIFY `packages/features/feature_player/lib/src/presentation/pages/player_page.dart` (`PlayerPage`)
  - MODIFY `packages/features/feature_player/lib/src/l10n/app_en.arb` & `app_fr.arb` + regenerate `flutter gen-l10n`
  - MODIFY `packages/features/feature_player/README.md`

## 4. Plugins, Feature Flags & UI Slots
- Zero new feature flags or Settings toggles.
- `capability.player.enabled` live-watched via `libraryFeatureFlagsProvider`: OFF hides thumbnail Play overlay and *Restart from beginning* menu item while keeping *Mark as watched / unwatched* and season quick action active.
- `player.feature.autoplay_next_episode`: gates only automatic Up Next countdown; manual Previous/Next buttons remain enabled and functional.

## 5. Glass Design System, Reusable Components & Localization (EN + FR)
- Zero `BackdropFilter` inside scrolling episode cards and thumbnail Play overlays.
- `GlassAnchoredPopoverTriggerWidget` mounts 1 elevated `GlassSurfaceWidget` inside `OverlayPortal` ONLY while open, flipping upward to clear `context.openfinDockBottomInset` and falling back to an opaque surface under Reduce Transparency.
- `PlayerBottomBarWidget` renders `skip_previous_rounded` / `skip_next_rounded` on the left of the bottom action row when `showEpisodeNavigation == true`, with accessible disabled styling when `onPressed == null`.
- New l10n keys:
  - `feature_library`: `libraryDetailTooltipEpisodeMoreOptions` ("More options" / "Plus d’options"), `libraryDetailTooltipResumeEpisode` ("Resume episode" / "Reprendre l’épisode"), `libraryDetailActionMarkSeasonWatched` ("Mark season as watched" / "Marquer la saison comme vue"), `libraryDetailActionMarkSeasonUnwatched` ("Mark season as unwatched" / "Marquer la saison comme non vue").
  - `feature_player`: `playerTooltipPreviousEpisode` ("Previous episode" / "Épisode précédent"), `playerTooltipNextEpisode` ("Next episode" / "Épisode suivant").

## 6. Targeted Test Plan
- Unit tests:
  - `packages/openfin_core/test/domain/requests/jellyfin/get_jellyfin_adjacent_episodes_request_test.dart`
  - `packages/openfin_connector_jellyfin/test/data/mappers/jellyfin_next_episode_resolver_test.dart`
  - `packages/openfin_connector_jellyfin/test/data/services/dio_jellyfin_playback_service_test.dart`
  - `packages/features/feature_library/test/domain/library_season_watched_policy_test.dart`
  - `packages/features/feature_library/test/presentation/providers/library_media_detail_notifier_test.dart`
  - `packages/features/feature_library/test/presentation/widgets/detail/library_media_detail_contract_mapper_test.dart`
  - `packages/features/feature_catalogue/test/presentation/widgets/detail/catalogue_media_detail_contract_mapper_test.dart`
  - `packages/features/feature_player/test/presentation/providers/player_session_notifier_test.dart`
  - `packages/features/feature_player/test/presentation/mappers/player_hud_contract_mapper_test.dart`
- Widget tests:
  - `packages/openfin_design_system/test/components/controls/glass_anchored_popover_trigger_widget_test.dart`
  - `packages/openfin_design_system/test/components/media_detail/media_detail_episode_card_widget_test.dart`
  - `packages/openfin_design_system/test/components/player/liquid_glass_player_hud_widget_test.dart`
  - `packages/features/feature_library/test/presentation/widgets/detail/library_media_detail_container_widget_test.dart`

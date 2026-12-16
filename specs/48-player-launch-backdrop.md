# Implementation Plan — Issue #48: Display Fullscreen Horizontal Media Backdrop During Video Playback Launch

- **Issue**: `#48` (`feat(player): display fullscreen horizontal media backdrop during video playback launch`)
- **Pull Request**: `#50`
- **Branch**: `feat/48-player-launch-backdrop`
- **Status**: Approved & Archived

---

## 1. Architectural Impact & Dependencies
- **Packages Modified:** `openfin_core`, `openfin_design_system`, `openfin_player`, `feature_library`, `feature_player`.
- **Zero `pubspec.yaml` changes**, **zero `feature_*` → `feature_*` imports**, **barrel-only imports everywhere**, **no ADR required**.
- `PlayerCastArtworkUrlBuilder` stays untouched.
- `PlayerLoadingOverlayWidget` keeps `showBackdropLayer = false` by default (`TrailerPlayerPage` unaffected).

---

## 2. Exact File & Class Inventory (1 Class Per File)
1. **MODIFY** `packages/openfin_core/lib/src/domain/models/player/player_engine_state.dart` — `PlayerEngineState`: add non-breaking `final bool hasRenderedFirstFrame;` (default `false`), propagated in `copyWith`, `operator ==`, `hashCode`, `toString`.
2. **MODIFY** `packages/openfin_core/lib/src/domain/models/detail/media_playback_intent.dart` — `MediaPlaybackIntent`: add non-breaking `final String? backdropUrl;` (default `null`), propagated in `operator ==`, `hashCode`, `toString`.
3. **CREATE** `packages/openfin_design_system/lib/src/components/media/media_backdrop_image_widget.dart` — `MediaBackdropImageWidget` (+ `_MediaBackdropImageWidgetState`): reusable, zero-blur, edge-to-edge `BoxFit.cover` horizontal backdrop widget with ordered multi-URL fallback chain, `gaplessPlayback: true`, `addPostFrameCallback`-guarded silent error progression, clean opaque `Colors.black` canvas fallback, and optional `ImageProvider Function(String url)? imageProviderBuilder` (defaults to `NetworkImage.new`).
4. **MODIFY** `packages/openfin_design_system/lib/openfin_design_system.dart` — export `MediaBackdropImageWidget`.
5. **MODIFY** `packages/openfin_design_system/README.md` — document `MediaBackdropImageWidget`.
6. **MODIFY** `packages/openfin_player/lib/src/data/media_kit_player_engine.dart` — `MediaKitPlayerEngine`: reset `hasRenderedFirstFrame: false` on `openMedia`/`stop`; observe `_videoController.waitUntilFirstFrameRendered` + `_openGeneration`-guarded active playback (`PlayerEngineStatus.playing`, or `!_expectedAutoPlay && paused && duration > Duration.zero`) + defensive 3-second post-`playing` safety timer (`firstFrameReadinessFallbackTimeout`, cancelled on first frame / `openMedia` / `stop` / `disposeEngine`) to emit `hasRenderedFirstFrame: true`.
7. **MODIFY** `packages/openfin_player/README.md` — document first-frame readiness reporting.
8. **MODIFY** `packages/features/feature_library/lib/src/presentation/widgets/detail/library_media_detail_contract_mapper.dart` — `LibraryMediaDetailContractMapper`: pass `backdropUrl: detail.backdropUrl` into all `MediaPlaybackIntent` launch sites (Watch, Resume, Restart, Episode).
9. **CREATE** `packages/features/feature_player/lib/src/domain/player_launch_backdrop_url_builder.dart` — `PlayerLaunchBackdropUrlBuilder`: pure-Dart ordered HTTPS horizontal backdrop candidate URL resolver (`defaultMaxWidth = 1280`, `defaultImageQuality = 85`, `OpenfinServerUrlValidator.tryNormalizeBaseUrl`, trailing `/` + `Uri.resolve` subpath preservation, `Uri.encodeComponent`, `api_key` auth, deduplicated list):
   - Candidate 0 (warm-cache): valid `https://` `intent.backdropUrl` if present.
   - Movies: `Items/{movieId}/Images/Backdrop/0` -> `Items/{movieId}/Images/Thumb`.
   - TV Episodes: `Items/{seriesId}/Images/Backdrop/0` -> `Items/{seriesId}/Images/Thumb` -> `Items/{episodeId}/Images/Primary` (when valid).
10. **MODIFY** `packages/features/feature_player/lib/src/presentation/state/player_session_view_state.dart` — `PlayerSessionViewState`: add `isAwaitingFirstFrame` (default `true`) and computed getter `bool get isLaunchBackdropVisible => (isInitializing || isAwaitingFirstFrame) && errorKind == null && !isCasting && !isInPipMode;`.
11. **MODIFY** `packages/features/feature_player/lib/src/presentation/providers/player_session_notifier.dart` — `PlayerSessionNotifier`:
    - Set `isAwaitingFirstFrame: true` ONLY inside `_loadIntent(...)` (initial launch, Next/Previous Episode transition, retry after error, initial Direct Play -> HLS fallback).
    - Carry `backdropUrl: state.activeIntent.backdropUrl` across episode transitions and retries.
    - Set `isAwaitingFirstFrame: false` on unconfigured server, `PlaybackInfo` failure, fatal `openMedia` failure, when `state.isCasting == true`, synchronously if `_engine.currentState.hasRenderedFirstFrame` is already `true`, in `_handleEngineState` when `hasRenderedFirstFrame || error || completed` (also calling `_resetHudAutoHideTimer()` on `true -> false`), and in `_handleCastSessionState` when connected.
    - NEVER re-set `isAwaitingFirstFrame: true` on mid-playback pause, mid-playback rebuffer, `isSwitchingStream` (quality/version switch), HLS track switch, or Cast-to-local handoff.
12. **MODIFY** `packages/features/feature_player/lib/src/presentation/widgets/player_loading_overlay_widget.dart` — `PlayerLoadingOverlayWidget`: add optional `backdropUrls`, `showBackdropLayer = false`, and `imageProviderBuilder`; render edge-to-edge `MediaBackdropImageWidget` + 3-stop dark gradient readability scrim (`0.72` top, `0.58` center, `0.76` bottom, 0 extra `BackdropFilter` layers) outside `SafeArea`, keeping Back button, title, and centered buffering indicator strictly inside `SafeArea`.
13. **CREATE** `packages/features/feature_player/lib/src/presentation/widgets/player_launch_backdrop_transition_widget.dart` — `PlayerLaunchBackdropTransitionWidget` (+ `_PlayerLaunchBackdropTransitionWidgetState`): manages `AnimatedOpacity` fade-out (`OpenfinMotion.standard` `220ms` / `OpenfinMotion.instant` `0ms` when `context.isReducedMotionActive`), `IgnorePointer(ignoring: !isVisible)`, and unmounting via `onEnd` (instant unmount under Reduced Motion).
14. **MODIFY** `packages/features/feature_player/lib/src/presentation/pages/player_page.dart` — `PlayerPage`: build `backdropUrls` via `PlayerLaunchBackdropUrlBuilder`, gate Layer 2 HUD on `!sessionState.isLaunchBackdropVisible`, and render Layer 3 via `PlayerLaunchBackdropTransitionWidget` wrapping `PlayerLoadingOverlayWidget` with `showBackdropLayer: true`.
15. **MODIFY** `packages/features/feature_player/lib/feature_player.dart` — export `PlayerLaunchBackdropUrlBuilder`.
16. **MODIFY** `packages/features/feature_player/README.md` — document `PlayerLaunchBackdropUrlBuilder` and fullscreen launch backdrop lifecycle.

---

## 3. Targeted Test Plan
- Update `packages/features/feature_player/test/support/fake_openfin_player_engine.dart` (`bool autoRenderFirstFrame = true`).
- Unit tests:
  - `packages/features/feature_player/test/domain/player_launch_backdrop_url_builder_test.dart`
  - `packages/openfin_player/test/data/media_kit_player_engine_test.dart`
  - `packages/features/feature_player/test/presentation/providers/player_session_notifier_test.dart`
  - `packages/features/feature_library/test/presentation/widgets/detail/library_media_detail_contract_mapper_test.dart`
- Widget tests:
  - `packages/openfin_design_system/test/components/media/media_backdrop_image_widget_test.dart`
  - `packages/features/feature_player/test/presentation/widgets/player_launch_backdrop_transition_widget_test.dart`
  - `packages/features/feature_player/test/presentation/pages/player_page_test.dart`

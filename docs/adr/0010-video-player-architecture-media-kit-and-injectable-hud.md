# ADR-0010: Video Player Architecture (`media_kit`), Injectable HUD & Platform Isolation

- **Status:** Accepted
- **Date:** 2026-12-12
- **Related Issue:** [#24](https://github.com/NottarJohnny/Openfin/issues/24)
- **Follow-ups:** [#35](https://github.com/NottarJohnny/Openfin/issues/35) *(Dynamic Quality & Multi-Version)*, [#36](https://github.com/NottarJohnny/Openfin/issues/36) *(Series Episode Management)*

---

## Context

Openfin Phase 4 introduces an integrated fullscreen Jellyfin video player supporting Direct Play / Direct Stream with automatic HLS transcoding fallback, live audio & subtitle switching (`SRT`, `ASS/SSA`, `VTT`, `PGS/VOBSUB`), real-time Jellyfin playback progress synchronization, smart series continuity (`MediaSegments` + Auto-Play Next Episode), mobile touch gestures, and Picture-in-Picture (PiP).

Openfin's monorepo architecture enforces strict dependency invariants:
1. `openfin_core` must remain **100% pure Dart** (zero `dart:ui` or `package:flutter/` imports).
2. `openfin_design_system` must remain domain-agnostic (zero `openfin_core` imports).
3. `feature_player` may depend ONLY on `openfin_core` and `openfin_design_system` (never directly on `openfin_player`, `openfin_connector_jellyfin`, or `feature_settings`).
4. `openfin_player` may depend ONLY on `openfin_core` internally.
5. The Player HUD must be an injectable UI component family (`ComponentSlotIds.videoPlayerHud`) aligned with Media Carousel and Media Detail.

---

## Decision

### 1. Pure-Dart `OpenfinPlayerEngine` + Composition-Root `PlayerVideoSurfaceBuilder`
- `openfin_core` declares pure-Dart `OpenfinPlayerEngine`, `OpenfinPlayerEngineFactory`, immutable `PlayerEngineState`, and typed `BaseRequest` / `ActionResult` commands.
- `packages/openfin_player` implements `MediaKitPlayerEngine` wrapping `media_kit` (`libmpv`) and `media_kit_video` (`VideoController`), plus `MediaKitVideoSurfaceWidget` (setting `controls: null`, `wakelock: false`, and `pauseUponEnteringBackgroundMode: false` so Openfin explicitly governs wakelock and PiP lifecycle).
- `packages/features/feature_player` declares overridable Riverpod providers `playerEngineFactoryProvider` and `playerVideoSurfaceBuilderProvider`.
- `apps/openfin_mobile` (the sole composition root) bridges `MediaKitPlayerEngineFactory` and `MediaKitVideoSurfaceWidget` into `feature_player` at startup, while keeping headless widget tests free of native `libmpv` FFI dependencies via `initializeMediaKit: false`.

### 2. `media_kit` (`libmpv`) Backend & Direct Play → HLS Fallback
- `JellyfinLibmpvDeviceProfileBuilder` in `openfin_connector_jellyfin` advertises `libmpv`'s full container, video, audio, and subtitle codec matrix so Jellyfin selects zero-transcode **Direct Play** by default, while declaring a clean **HLS** transcoding profile.
- `PlayerSessionNotifier` guards automatic Direct Play → HLS fallback with a single-retry flag (`_hasAttemptedHlsFallback`) to prevent infinite loops, and transparently renegotiates `PlaybackInfo` at the current timestamp when switching audio or server-burned subtitles on a transcoded HLS stream.
- `GetJellyfinPlaybackInfoRequest` includes optional `mediaSourceId` and `maxStreamingBitrate` hooks ready for `#35`.

### 3. Injectable `ComponentSlotIds.videoPlayerHud` Pure-UI Contract
- `openfin_design_system` defines the pure-UI `PlayerHudContract` and ships the default `LiquidGlassPlayerHudWidget` (`ComponentVariantIds.playerHudLiquidGlass`), strictly enforcing `0` active `BackdropFilter` layers when the HUD is auto-hidden and `<= 2` active blur layers when visible, alongside unified bottom-right-aligned popovers (`CompositedTransformFollower` `topRight` → `bottomRight`).
- `PlayerPage` mounts the active HUD variant via `ComponentVariantHostWidget` inside a top-level fullscreen `/player` `GoRoute` outside `ShellRoute`.

### 4. Platform-Adapter Isolation (`PlayerDeviceControlService`)
- `openfin_core` defines pure-Dart `PlayerDeviceControlService` for screen wakelock, session-local brightness (restored to system brightness on exit), device media volume, and OS Picture-in-Picture.
- `apps/openfin_mobile` implements `MobilePlayerDeviceControlService` using `wakelock_plus`, `screen_brightness`, and dedicated native Android `MethodChannel` bridges (`com.openfin.openfin_mobile/volume` for `AudioManager.STREAM_MUSIC` and `com.openfin.openfin_mobile/pip` supporting API 26+ manual PiP and API 31+ automatic PiP via `setAutoEnterEnabled`).

---

## Consequences

### Positive
- Zero architectural boundary violations: `openfin_core` remains pure Dart, `openfin_design_system` remains domain-agnostic, and `feature_player` can be unit/widget-tested with deterministic fake engines and no native `libmpv` binaries.
- Alternative playback backends (e.g., ExoPlayer or Web HTML5 `<video>` in Phase 5) and alternative Player HUD skins can be swapped at the composition root without modifying `feature_player` or `feature_library`.
- Disabling `capability.player.enabled` live in Settings immediately hides all playback actions in `feature_library`, cascades to child player flags, and blocks `/player` navigation cleanly.

### Trade-offs
- Composition roots (`apps/openfin_mobile`, future `apps/openfin_tv`/`desktop`/`web`) must wire `playerEngineFactoryProvider`, `playerVideoSurfaceBuilderProvider`, and `playerDeviceControlServiceProvider` explicitly.

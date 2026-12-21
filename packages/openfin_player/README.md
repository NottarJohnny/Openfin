# `openfin_player`

Flutter playback engine adapter package wrapping `media_kit` (`libmpv`) behind Openfin's pure-Dart `OpenfinPlayerEngine` contract.

## Responsibility
- Initializes `media_kit` native libraries once at application startup via `OpenfinPlayerBootstrap.ensureInitialized()`.
- Implements `OpenfinPlayerEngine` (`MediaKitPlayerEngine`) and `OpenfinPlayerEngineFactory` (`MediaKitPlayerEngineFactory`) using `media_kit.Player` and `media_kit_video.VideoController` tuned via `MediaKitEngineProfile` (`fullPlayback` vs `ambientTrailer`, `cache-on-disk=no`, FFmpeg HTTP reconnect flags, Android zero-copy MediaCodec `hwdec`, and lazy `OpenfinPlayerBootstrap.ensureInitialized()`), preserving `PlayerEngineStatus.loading` during stream startup until initial playback/duration settles, reporting `PlayerEngineState.hasRenderedFirstFrame` via `VideoController.waitUntilFirstFrameRendered` with a defensive 3-second post-`playing` safety timeout (`firstFrameReadinessFallbackTimeout`), and supporting software engine volume (`setVolume`) and single-item looping (`PlaylistMode.single`).
- Implements `TrailerStreamResolverService` (`DirectTrailerStreamResolverService`), `YoutubeIframePlayerEngine` (`webview_flutter` loading `https://www.youtube.com/embed/<videoId>` directly with a configurable HTTPS `Referer` header — `YoutubeEmbedScriptBuilder.refererHeaderValue` for mobile and `YoutubeEmbedScriptBuilder.tvRefererHeaderValue` for TV — preventing Error 153, single-injection DOM isolation via `YoutubeEmbedScriptBuilder` that disconnects its `MutationObserver` upon binding and supports `emitProgressEvents: false` for ambient previews), `HybridTrailerPlayerEngine` / `HybridTrailerPlayerEngineFactory`, and `TrailerVideoSurfaceWidget` routing Jellyfin Local Trailers to native `libmpv` and remote YouTube trailers to the isolated HTML5 `<video>` embed engine.
- Renders the hardware-accelerated video surface (`MediaKitVideoSurfaceWidget`) with `NoVideoControls`, live `PlayerVideoFitMode` (`BoxFit`) mapping, and `SubtitleAppearancePreferences` (`SubtitleViewConfiguration`) mapping for plain-text subtitles (`SRT`/`VTT`) while preserving native `ASS`/`SSA` and `PGS`/`VOBSUB` rendering.

## Public API Surface
Exported exclusively through `package:openfin_player/openfin_player.dart`:
- `OpenfinPlayerBootstrap`
- `MediaKitEngineProfile`
- `MediaKitPlayerEngine`
- `MediaKitPlayerEngineFactory`
- `MediaKitTrackMapper`
- `MediaKitVideoFitMapper`
- `MediaKitSubtitleConfigurationMapper`
- `MediaKitVideoSurfaceWidget`
- `DirectTrailerStreamResolverService`
- `YoutubeEmbedScriptBuilder`
- `YoutubeIframePlayerEngine`
- `HybridTrailerPlayerEngine`
- `HybridTrailerPlayerEngineFactory`
- `YoutubeIframeVideoSurfaceWidget`
- `TrailerVideoSurfaceWidget`

## Modules & Feature Flags
- Pure playback engine adapter; does not register UI modules or feature flags directly.

## Allowed Dependencies & Invariants
- **Allowed internal Openfin dependencies**: `openfin_core` only.
- **Strict isolation**: Never imports `openfin_connector_*`, `openfin_tunnel_*`, `feature_*`, `openfin_design_system`, or `apps/*`. Supports verified `127.0.0.1` loopback capability-bridge stream URLs (`ADR-0013`) while redacting `/t/<64-hex-token>/` tokens in `MediaKitPlayerEngine.sanitizeDiagnosticMessage`. Wired into `feature_player` exclusively at the composition root (`apps/openfin_mobile`, `apps/openfin_tv`).

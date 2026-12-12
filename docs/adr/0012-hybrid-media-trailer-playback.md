# ADR-0012 — Hybrid Media Detail Trailer Playback & Jellyfin Watch-Status Invariance

- **Status:** Accepted
- **Date:** 2026-12-12
- **Issue:** [#39 — Media Detail Trailers: Ambient Background Preview & Fullscreen Watch Trailer](https://github.com/NottarJohnny/Openfin/issues/39)

---

## Context

Movie and TV Series detail views across **Catalogue** (Seerr) and **Library** (Jellyfin) previously displayed only static `16:9` backdrops. Adding cinematic in-app trailer previews and a fullscreen **Watch Trailer** experience introduces three architectural tensions:

1. **YouTube Chrome & Immersion:** Embedding a WebView / YouTube iframe player introduces third-party overlays, branding, ads, tap-stealing controls, and broken Glassmorphism blur composition.
2. **Adaptive HD YouTube Streams & Provider Restrictions:** Modern YouTube streams frequently serve high-definition (`720p` / `1080p`) video and audio as separate adaptive elementary streams (`videoOnly` + `audioOnly`), while some videos are age-restricted, geo-blocked, private, or rate-limited.
3. **Jellyfin Watch-Status Invariance:** Playing a server-hosted Jellyfin Local Trailer must never mutate the parent Movie or Series watched/unwatched status, resume position, or *Continue Watching* presence.

---

## Decision

1. **Hybrid Engine Routing (`YoutubeIframePlayerEngine` + `MediaKitPlayerEngine` behind `OpenfinPlayerEngine`):**
   - `packages/openfin_player` implements `DirectTrailerStreamResolverService`, `YoutubeIframePlayerEngine` (backed by Flutter's official `webview_flutter` loading `https://www.youtube.com/embed/<videoId>` directly with same-origin DOM isolation via `YoutubeEmbedScriptBuilder`), `HybridTrailerPlayerEngine`, and `TrailerVideoSurfaceWidget`, keeping all feature packages 100% decoupled from `webview_flutter` and `media_kit`.
   - **Why Direct Top-Level `www.youtube.com/embed` + Same-Origin DOM Isolation instead of `youtube_explode_dart` or a Cross-Origin `<iframe>`:** Empirical testing on real Android hardware showed two key constraints: (1) YouTube's 2026 PO-Token, `403`, and `429` anti-bot defenses block unauthenticated third-party stream scraping across all InnerTube clients (`androidSdkless`, `androidVr`, `safari`, `ios`, `tv`); and (2) wrapping YouTube inside a cross-origin `<iframe>` prevents removing YouTube's touch/pause chrome due to the browser Same-Origin Policy. Loading `https://www.youtube.com/embed/<videoId>` directly as the top-level WebView document with `Referer: https://com.openfin.openfin_mobile/` (preventing Error 153) and `setMediaPlaybackRequiresUserGesture(false)` keeps YouTube's official BotGuard/PO-Token MediaSource playback intact while granting `WebViewController.runJavaScript` same-origin access to mark `<video>` and its direct ancestors (`data-openfin-keep="1"`) and hide 100% of YouTube's UI DOM nodes (`display: none !important`). Openfin's Liquid Glass HUD and ambient header then control playback cleanly via the injected JS bridge.
   - For Jellyfin server-hosted Local Trailers (`MediaTrailerOrigin.jellyfinLocal`), `DioJellyfinMediaDetailService.getLocalTrailers` resolves direct HTTPS stream URLs (`Videos/{trailerId}/stream?Static=true`) and `HybridTrailerPlayerEngine` routes them natively to `MediaKitPlayerEngine` (`libmpv`).
2. **Tiered Failure Fallbacks:**
   - **Ambient Detail Header (`AmbientTrailerPlaybackController`):** Any resolution, embed-restriction (`100`/`101`/`150`/`152`/`153`), network, or decoder failure aborts silently, disposes the engine (loading `about:blank` to halt WebView media immediately), hides the circular Mute/Unmute toggle, and preserves the static `16:9` backdrop with zero error banners, toasts, or layout shifts.
   - **Fullscreen Watch Trailer (`TrailerPlayerPage` + `TrailerPlayerSessionNotifier`):** Embed-restriction or playback failures present a localized Liquid Glass error recovery card offering **Retry**, conditional **Open Externally** (via `ExternalUrlLauncherService` / `url_launcher` for remote YouTube trailers), conditional **Open Settings** (for Jellyfin `401`/`403` errors), and **Close**.
3. **Structural Jellyfin Watch-Status Invariance:**
   - Neither `AmbientTrailerPlaybackController` nor `TrailerPlayerSessionNotifier` imports, injects, or invokes `JellyfinPlaybackService`.
   - `POST Sessions/Playing`, `POST Sessions/Playing/Progress`, and `POST Sessions/Playing/Stopped` are compile-time unreachable from all trailer playback paths.
4. **Glass GPU Blur Budget (`<= 2` Stacked `BackdropFilter` Layers) & Overlaid Hero Header:**
   - `MediaDetailAmbientHeaderWidget` overlays `MediaDetailPosterHeaderWidget` (poster, title, tagline, primary pills with `onDarkScrim: true` WCAG AA contrast in both Dark and Light themes) over the ambient backdrop/trailer canvas while adding **0** extra `BackdropFilter` layers over the live video surface (`GlassReadabilityScrimWidget` is a `LinearGradient`; `MediaDetailMuteToggleWidget` sets `enableBlur: false`).

---

## Consequences

- **Positive:** Reliable, ToS-compliant YouTube playback immune to PO-Token/403 extraction blocks; seamless native `libmpv` playback for Jellyfin Local Trailers; zero Jellyfin watch-status corruption; zero YouTube HUD chrome in both ambient header and fullscreen Liquid Glass HUD; and full runtime hot-toggling via `capability.detail.trailers` and `detail.feature.background_trailer_autoplay`.
- **Trade-offs:** Videos whose owners explicitly disable third-party embedding (`101`/`150`) cannot play inside the IFrame WebView; tiered silent ambient fallback + fullscreen **Open Externally** fallback handles this cleanly without degrading detail screens.

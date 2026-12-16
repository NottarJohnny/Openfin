# `feature_player`

Openfin fullscreen video player feature module delivering Jellyfin Direct Play / automatic HLS transcoding fallback, live audio/subtitle switching, real-time Jellyfin playback progress synchronization, Liquid Glass HUD (`ComponentSlotIds.videoPlayerHud`), mobile touch gestures, Picture-in-Picture, Skip Segments, and Auto-Play Next Episode.

## Responsibility
- Declares `PlayerModuleManifest` (`ModuleIds.player`, `/player`, requiring `IntegrationType.jellyfin`) and its four permanent capability feature flags (`capability.player.enabled`, `player.feature.skip_segments`, `player.feature.autoplay_next_episode`, `player.feature.cast`).
- Orchestrates the playback session state machine (`PlayerSessionNotifier` / `playerSessionProvider`): `PlaybackInfo` negotiation, Direct Play → HLS fallback, dynamic 14-preset transcoding quality switching (`PlayerQualityPresetCatalog`) and in-player multi-version `MediaSource` switching with timestamp/play-pause preservation and automatic rollback on failure, HLS track-switch renegotiation preserving timestamp and active quality cap, 30-second throttled + event-driven Jellyfin progress reporting, in-session language carry-over, Skip `Intro`/`Outro`/`Recap` pills, manual Previous/Next episode HUD controls (cross-season, excluding `Season 0` Specials), 10-second Up Next countdown with seamless in-place episode transitions, 5-second HUD auto-hide, Control Lock, wakelock, and PiP vs. background-pause lifecycle.
- Renders `PlayerPage` in automatic landscape immersive fullscreen (restoring prior orientation & system UI overlays cleanly on exit), displaying an edge-to-edge horizontal launch backdrop (`PlayerLaunchBackdropUrlBuilder` + `PlayerLaunchBackdropTransitionWidget` + `PlayerLoadingOverlayWidget`) across `PlaybackInfo` negotiation and initial video buffering until the first video frame renders (with instant `0ms` Reduced Motion dismissal), and hosting the injectable `ComponentSlotIds.videoPlayerHud` variant via `ComponentVariantHostWidget` inside `ModuleErrorBoundaryWidget`.
- Provides the fullscreen **Watch Trailer** experience (`TrailerPlayerPage`, `TrailerPlayerSessionNotifier`, `TrailerPlayerViewState`, `TrailerPlayerErrorRecoveryWidget`) reusing `LiquidGlassPlayerHudWidget` in minimal trailer mode with audio enabled, live `capability.detail.trailers` dismissal, **Retry** / **Open Externally** / **Close** recovery, and zero `JellyfinPlaybackService` dependency.

## Public API Surface
Exported exclusively through `package:feature_player/feature_player.dart`:
- **Module**: `PlayerModuleManifest`.
- **Domain**: `PlayerJellyfinSessionState`, `PlayerFeatureFlagsState`, `PlayerVideoSurfaceBuilder`, `PlayerSessionErrorKind`, `TrailerPlayerErrorKind`, `PlayerQualityPreset`, `PlayerQualityPresetCatalog`, `PlayerTransientNoticeKind`, `PlayerSessionSwitchSnapshot`, `PlayerTrackContinuityResolver`, `PlayerActiveSegmentResolver`, `PlayerCastArtworkUrlBuilder`, `PlayerCastLoadRequestBuilder`, `PlayerLaunchBackdropUrlBuilder`.
- **Presentation**: `PlayerPage`, `TrailerPlayerPage`, `PlayerSessionViewState`, `TrailerPlayerViewState`, `PlayerSessionNotifier`, `TrailerPlayerSessionNotifier`, `playerSessionProvider`, `trailerPlayerSessionProvider`, `playerEngineFactoryProvider`, `playerVideoSurfaceBuilderProvider`, `jellyfinPlaybackServiceProvider`, `playerDeviceControlServiceProvider`, `playerCastServiceProvider`, `playerJellyfinSessionProvider`, `playerFeatureFlagsProvider`, `playerSubtitlePreferencesProvider`, `playerActiveHudVariantProvider`, `trailerStreamResolverServiceProvider`, `externalUrlLauncherServiceProvider`, `trailerCapabilityEnabledProvider`, `TrailerPlayerErrorRecoveryWidget`, `PlayerHudContractMapper`.
- **Localization**: `FeaturePlayerLocalizations`, `PlayerTimeFormatter`, `PlayerTitleFormatter`.

## Modules & Feature Flags
- `capability.player.enabled` (`permanent`, default `true`)
- `player.feature.skip_segments` (`permanent`, default `true`, depends on `capability.player.enabled`)
- `player.feature.autoplay_next_episode` (`permanent`, default `true`, depends on `capability.player.enabled`)
- `player.feature.cast` (`permanent`, default `true`, depends on `capability.player.enabled`)

## Allowed Dependencies & Invariants
- **Allowed internal Openfin dependencies**: `openfin_core` and `openfin_design_system` only.
- **Strict engine decoupling**: Never imports `openfin_player`, `openfin_tunnel_wireguard`, or `openfin_connector_jellyfin`; engines and sessions are injected via overridable Riverpod providers at the composition root (`apps/openfin_mobile`). Degrades Chromecast/AirPlay gracefully with a localized HUD notice when `VPN (WireGuard)` transport is active (`ADR-0013`) so private loopback/tunnel URLs never leak to LAN receivers.
- **Localization**: Complete English (`en`) and French (`fr`) ARB coverage with zero hardcoded UI strings.

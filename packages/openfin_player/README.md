# `openfin_player`

Flutter playback engine adapter package wrapping `media_kit` (`libmpv`) behind Openfin's pure-Dart `OpenfinPlayerEngine` contract.

## Responsibility
- Initializes `media_kit` native libraries once at application startup via `OpenfinPlayerBootstrap.ensureInitialized()`.
- Implements `OpenfinPlayerEngine` (`MediaKitPlayerEngine`) and `OpenfinPlayerEngineFactory` (`MediaKitPlayerEngineFactory`) using `media_kit.Player` and `media_kit_video.VideoController`.
- Renders the hardware-accelerated video surface (`MediaKitVideoSurfaceWidget`) with `NoVideoControls`, live `PlayerVideoFitMode` (`BoxFit`) mapping, and `SubtitleAppearancePreferences` (`SubtitleViewConfiguration`) mapping for plain-text subtitles (`SRT`/`VTT`) while preserving native `ASS`/`SSA` and `PGS`/`VOBSUB` rendering.

## Public API Surface
Exported exclusively through `package:openfin_player/openfin_player.dart`:
- `OpenfinPlayerBootstrap`
- `MediaKitPlayerEngine`
- `MediaKitPlayerEngineFactory`
- `MediaKitTrackMapper`
- `MediaKitVideoFitMapper`
- `MediaKitSubtitleConfigurationMapper`
- `MediaKitVideoSurfaceWidget`

## Modules & Feature Flags
- Pure playback engine adapter; does not register UI modules or feature flags directly.

## Allowed Dependencies & Invariants
- **Allowed internal Openfin dependencies**: `openfin_core` only.
- **Strict isolation**: Never imports `openfin_connector_*`, `feature_*`, `openfin_design_system`, or `apps/*`. Wired into `feature_player` exclusively at the composition root (`apps/openfin_mobile`).

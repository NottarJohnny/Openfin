# Changelog

All notable changes to **Openfin** are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] - 2026-12-18

First public pre-release of **Openfin**, a modular, client-direct **Jellyfin + Seerr** media client built with Flutter (Dart).

### Added

- **Modular Monorepo & Runtime Engine** ([#2](https://github.com/NottarJohnny/Openfin/pull/2), [#14](https://github.com/NottarJohnny/Openfin/pull/14), [#20](https://github.com/NottarJohnny/Openfin/pull/20))
  - Melos monorepo with strict layered package boundaries (`openfin_core`, `openfin_design_system`, `openfin_connector_jellyfin`, `openfin_connector_seerr`, `openfin_player`, `openfin_tunnel_wireguard`, `feature_catalogue`, `feature_library`, `feature_player`, `feature_settings`, and `apps/openfin_mobile`).
  - Runtime `ModuleRegistry`, dynamic floating bottom glass dock (`Catalogue`, `Library`, `Settings`), hot-toggleable feature flags, `ModuleErrorBoundary` fault isolation, and pre-first-frame startup preferences hydration ([#15](https://github.com/NottarJohnny/Openfin/pull/15)).
  - Dynamic UI Component Injection Engine (`ComponentRegistry`) allowing live selection of UI component variants across carousels, detail views, and player HUD.
  - Full bilingual **English & French** (`l10n`) localization across all modules.
- **Liquid Glass Design System** ([#4](https://github.com/NottarJohnny/Openfin/pull/4), [#18](https://github.com/NottarJohnny/Openfin/pull/18), [#34](https://github.com/NottarJohnny/Openfin/pull/34))
  - Glassmorphism design tokens, Adaptive Master-Detail layouts, full-bleed floating glass dock underlay, customizable 3-role accent palette, Light/Dark/System theme modes, and Reduced Transparency accessibility mode.
- **Jellyfin & Seerr Connectors + Encrypted Vault** ([#15](https://github.com/NottarJohnny/Openfin/pull/15), [#16](https://github.com/NottarJohnny/Openfin/pull/16), [#19](https://github.com/NottarJohnny/Openfin/pull/19))
  - Strict `https://` Jellyfin and Seerr server connectors with authentication, session validation, and device-bound encrypted credential persistence (`flutter_secure_storage`, zero cleartext passwords persisted).
- **Isolated Userspace WireGuard VPN Transport** ([#53](https://github.com/NottarJohnny/Openfin/pull/53))
  - Embedded userspace `wireguard-go` + `gVisor netstack` FFI tunnel (`openfin_tunnel_wireguard`) with a capability-authenticated `127.0.0.1` loopback bridge requiring zero OS VPN permission prompts.
  - `.conf` file and QR code WireGuard profile import, encrypted key storage, and selectable fail-closed **Web** vs **VPN** transport mode.
- **Seerr Catalogue & For You Discovery** ([#21](https://github.com/NottarJohnny/Openfin/pull/21), [#28](https://github.com/NottarJohnny/Openfin/pull/28), [#41](https://github.com/NottarJohnny/Openfin/pull/41), [#49](https://github.com/NottarJohnny/Openfin/pull/49))
  - Infinite-scroll Movies & Series discovery grids, live search, rich filtering, and active-tab bar refinement.
  - Enriched **For You** tab with injectable discovery carousels, watchlist support, My Recent Requests, Jellyfin-seeded personalized recommendations, and card-to-popup detail transitions.
- **Unified Jellyfin Library & Media Detail Views** ([#25](https://github.com/NottarJohnny/Openfin/pull/25), [#26](https://github.com/NottarJohnny/Openfin/pull/26), [#29](https://github.com/NottarJohnny/Openfin/pull/29), [#31](https://github.com/NottarJohnny/Openfin/pull/31), [#42](https://github.com/NottarJohnny/Openfin/pull/42), [#44](https://github.com/NottarJohnny/Openfin/pull/44))
  - Unified Movies & Series Jellyfin library with search, native sorting, and filters.
  - Unified injectable Movie & Series detail views bridging Jellyfin and Seerr metadata, improved TV series episode management, ambient header trailer previews, and fullscreen **Watch Trailer** playback.
- **Video Player & Casting** ([#37](https://github.com/NottarJohnny/Openfin/pull/37), [#40](https://github.com/NottarJohnny/Openfin/pull/40), [#45](https://github.com/NottarJohnny/Openfin/pull/45), [#50](https://github.com/NottarJohnny/Openfin/pull/50))
  - Fullscreen `media_kit` (`libmpv`) player with Jellyfin playback sync, Glass HUD, audio/subtitle track selection, customizable subtitle styling, gesture/device controls, and Android Picture-in-Picture support.
  - Dynamic Jellyfin transcoding quality selector and multi-version media source picker.
  - Native **Chromecast** (Android) and **AirPlay** (iOS) casting button in the player HUD.
  - Fullscreen horizontal media backdrop during playback launch.
- **Tabbed Glass Settings** ([#33](https://github.com/NottarJohnny/Openfin/pull/33))
  - Per-theme tabbed settings covering Integrations (Jellyfin, Seerr, Network/VPN), Appearance & Language, Modules & Feature Flags, and Component Variants.

### Fixed

- Fixed Seerr Catalogue search failures on multi-word queries containing spaces or special characters via strict RFC 3986 percent-encoding ([#46](https://github.com/NottarJohnny/Openfin/pull/46)).

### Known Limitations (`v0.1.0` Pre-release)

- The Android universal APK in this pre-release is signed with debug keys; installing a future release signed with a production keystore will require uninstalling `0.1.0` first.
- Embedded userspace WireGuard native shared libraries (`libopenfin_wg_netstack.so`) are bundled for `arm64-v8a` and `x86_64` ABIs.
- iOS `.ipa`, Android TV, Desktop, and Web packages are not yet published as prebuilt binaries in this pre-release.

[0.1.0]: https://github.com/NottarJohnny/Openfin/releases/tag/v0.1.0

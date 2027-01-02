# `openfin_tv`

Dedicated 10-foot **Android TV, Google TV, and Amazon Fire TV (Fire OS 7+ / Android API 28+)** Flutter composition shell (`applicationId: com.openfin.openfin_tv`).

## Responsibility
- Thin composition root wiring `openfin_core`, `openfin_design_system`, `openfin_connector_jellyfin`, `openfin_connector_seerr`, `openfin_player`, `openfin_tunnel_wireguard`, and all feature modules (`feature_catalogue`, `feature_library`, `feature_player`, `feature_settings`) under `OpenfinAppPlatform.tv` and `OpenfinLayoutScope(formFactor: OpenfinFormFactor.tv, defaultMediaDetailMode: AdaptiveDetailPresentationMode.fullscreen)`.
- Hosts the 10-foot `OpenfinTvModularShellPage` combining `GlassAmbientBackdropWidget`, animated 5% `GlassTvOverscanFrameWidget` (`48dp × 27dp`, live-toggleable via `tv.feature.overscan_safe_area`), collapsible/persistent `GlassNavigationRailWidget` (`Layer 2`, live-toggleable via `tv.feature.collapsible_navigation_rail`), directional Rail ↔ Content D-Pad focus coordination, and layered `BACK` handling ending in a localized **Exit Openfin?** confirmation dialog.
- Wires TV-pure platform adapters: `UnsupportedPlayerCastService`, `UnsupportedVpnCastRelayService`, `NoopVpnCastForegroundKeeperService`, `UnsupportedWireguardProfileImportService` (hiding `.conf` file picker & camera QR scan on TV), `createDefaultCompanionOnboardingServerService` (ephemeral RFC 1918 LAN Phone Companion QR onboarding with `ref.onDispose` and `AppLifecycleState.paused`/`detached` teardown plus Quick Connect secret wiping per `ADR-0017`), wakelock-only `TvPlayerDeviceControlService`, `TvMethodChannelNetworkConnectivityObserver` (`com.openfin.openfin_tv/network_events`), and TV YouTube embed `Referer` (`https://com.openfin.openfin_tv/`).

## Public API Surface
- Entrypoint: `lib/main.dart` (`OpenfinTvBootstrap.createRootScope` → `OpenfinTvApp`).
- Localized EN + FR strings generated via `OpenfinTvLocalizations`.

## Modules & Feature Flags
- Registers `Catalogue`, `Library`, `Player`, and `Settings` dynamically in `TvModuleCatalog` (`ModuleRegistry`).
- Evaluates flags against `OpenfinAppPlatform.tv`: mobile-only Cast flags (`player.feature.cast`, `player.feature.cast_vpn_relay`) are hidden and forced `false`; TV-only flags (`tv.feature.overscan_safe_area`, `tv.feature.collapsible_navigation_rail`) are active and live-toggleable.

## Allowed Dependencies & Invariants
- Composition root only; depends strictly on `packages/*` (never `apps/openfin_mobile`).
- Zero Google Play Services, zero Cast SDK (`play-services-cast-framework` / `mediarouter`), zero `CAMERA` permission, and zero mobile-only plugins (`mobile_scanner`, `screen_brightness`, `file_picker`).
- Build native multi-ABI WireGuard libraries (`armeabi-v7a`, `arm64-v8a`, `x86_64`) via `tool/build_wireguard_native.ps1 -Target android` (or `.sh`) before running `flutter build apk` (see `docs/BUILD.md`).

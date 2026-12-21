# ADR-0016: Android TV Composition Shell (`apps/openfin_tv`), Unified 10-Foot D-Pad Focus System, Platform-Scoped Feature Flags & Multi-ABI WireGuard Packaging

- **Status:** Accepted
- **Date:** 2026-12-21
- **Linked Issue:** `#61` (Phase 5 — Lot 1)

---

## Context

Openfin was originally delivered as a touch-first mobile application (`apps/openfin_mobile`) with a Floating Bottom Glass Dock, `38% / 62%` landscape split browsing, touch pull-to-refresh, camera QR scanning (`mobile_scanner`), OS document file picking (`file_picker`), mobile screen brightness controls (`screen_brightness`), and Google Play Services Cast (`play-services-cast-framework` / `mediarouter`).

Expanding Openfin to living-room televisions (**Android TV, Google TV, and Amazon Fire TV / Fire OS 7+ / Android API 28+**) introduces four structural constraints that conflict with bundling TV mode into `apps/openfin_mobile`:

1. **Hardware & Store/OS Isolation (Fire TV / GMS-Free Devices):** Amazon Fire TV sticks lack Google Play Services, often run 32-bit `armeabi-v7a` userlands, lack built-in cameras, and reject or crash on hard Play Services dependencies or `CAMERA` requirements.
2. **10-Foot D-Pad Remote Ergonomics:** Living-room users navigate strictly with directional D-Pad keys (`UP`, `DOWN`, `LEFT`, `RIGHT`, `SELECT/CENTER`, `BACK`) on a canonical `960×540dp` viewport with optional 5% overscan (`48dp × 27dp`), requiring a crisp luminous focus system, a Left Glass Navigation Rail, fullscreen Media Detail (avoiding cramped `38% / 62%` browse splits), and deterministic layered `BACK` unwinding.
3. **Platform-Applicable Feature Flags:** Mobile-only capabilities (`player.feature.cast`, `player.feature.cast_vpn_relay`) have no meaning on a TV receiver, while TV-only shell controls (`tv.feature.overscan_safe_area`, `tv.feature.collapsible_navigation_rail`) have no meaning on phones. Showing irrelevant flags in Settings degrades UX and breaks "Reset to Defaults" accuracy.
4. **WireGuard TV Onboarding & Multi-ABI Binaries:** Embedded userspace WireGuard (`ADR-0013`) must ship `armeabi-v7a` alongside `arm64-v8a` and `x86_64`, and TV onboarding must hide camera QR scanning and OS file picking in Lot 1 while preserving a clean capability seam for Lot 2 phone-assisted onboarding (`#62`).

---

## Decision

### 1. Dedicated `apps/openfin_tv` Composition Shell
- Create `apps/openfin_tv` (`applicationId: com.openfin.openfin_tv`, `minSdk = 28`) as a thin composition root registered in the root Melos workspace, depending strictly on `packages/*` (never `apps/openfin_mobile`).
- Declare `LEANBACK_LAUNCHER`, `android.software.leanback` (`required="true"`), `android.hardware.touchscreen` (`required="false"`), `android:screenOrientation="landscape"`, and `android:banner="@drawable/tv_banner"` generated alongside launcher icons from `assets/branding/openfin_icon_tv.png`.
- Omit `mobile_scanner`, `screen_brightness`, `file_picker`, `play-services-cast-framework`, `androidx.mediarouter`, and `CAMERA` permission entirely.
- Wire TV-safe platform services: `UnsupportedPlayerCastService`, `UnsupportedVpnCastRelayService`, `NoopVpnCastForegroundKeeperService`, `UnsupportedWireguardProfileImportService`, wakelock-only `TvPlayerDeviceControlService`, `TvMethodChannelNetworkConnectivityObserver` (`com.openfin.openfin_tv/network_events`), and configurable YouTube embed `Referer` (`https://com.openfin.openfin_tv/`) via `YoutubeEmbedScriptBuilder.tvRefererHeaderValue`.

### 2. Unified 10-Foot D-Pad Focus System & TV Layout Primitives (`openfin_design_system`)
- Introduce `OpenfinFormFactor` (`touch`, `tv`) and `OpenfinLayoutScope` (keeping `openfin_design_system` 100% decoupled from `openfin_core`), plus `OpenfinFocusTokens` and `GlassFocusFrameWidget`:
  - Renders a zero-blur `2.5dp` `colorScheme.primary` foreground focus ring, optional soft accent glow (omitted in Reduced Transparency), subtle scale lift (suppressed in Reduced Motion), and `Scrollable.ensureVisible` guarded to TV or `FocusHighlightMode.traditional` so mobile touch UX experiences zero regressions.
  - Uses `Focus(canRequestFocus: false, skipTraversal: true)` so wrapped interactive Glass widgets maintain a single focus stop (`Switch` tiles wrap inner `Switch` in `ExcludeFocus`).
- Add `GlassNavigationRailWidget` + `GlassNavigationRailItemWidget` (`Layer 2` of the `<= 2` GPU blur budget) driven dynamically from `GlassDockDestination` entries, supporting collapsible (`76dp` ↔ `228dp`) and persistent (`228dp`) modes.
- Add `GlassTvOverscanFrameWidget` applying animated `48dp × 27dp` overscan padding.
- Add `AdaptiveDetailPresentationMode.fullscreen` in `AdaptiveExpandableDetailScaffold`, keeping Master mounted in `Offstage` + `TickerMode(enabled: false)` (0 blur + scroll preservation) with deterministic post-frame focus restoration to the originating card on close.
- Add optional D-Pad Refresh controls to `GlassBrowseTopControlBarWidget` wired in `feature_catalogue` and `feature_library` on TV.
- Enforce a deterministic 5-layer `BACK` contract in `OpenfinTvModularShellPage`: IME → Dialog/Popover/Fullscreen Player/Search → Fullscreen Detail → Page Content to Navigation Rail → **Exit Openfin?** confirmation dialog (Cancel auto-focused, guarded against rapid `BACK` re-entrancy).

### 3. Platform-Scoped Feature Flags (`openfin_core` + `feature_settings`)
- Add `OpenfinAppPlatform` (`mobile`, `tv`, `desktop`, `web`, with `all`, `mobileOnly`, `tvOnly` scopes) to `openfin_core`.
- Extend `FeatureFlagDefinition` with `supportedPlatforms` (default `OpenfinAppPlatform.all`), `FeatureFlagState` with `isSupportedOnActivePlatform` (gating `canToggle`), and `PersistentFeatureFlagService` with `activePlatform`:
  - Out-of-platform flags ALWAYS resolve `storedEnabled: false`, `effectiveEnabled: false`, and `isSupportedOnActivePlatform: false` even if stale overrides exist in storage.
  - Stale out-of-platform storage entries are ignored silently without emitting corruption warnings.
  - Programmatic writes to unsupported flags fail cleanly with `ResultStatus.validationError` (`OPENFIN_FEATURE_FLAG_UNSUPPORTED_ON_PLATFORM`).
- Reclassify `player.feature.cast` and `player.feature.cast_vpn_relay` as `OpenfinAppPlatform.mobileOnly`, and register `tv.feature.overscan_safe_area` and `tv.feature.collapsible_navigation_rail` as `OpenfinAppPlatform.tvOnly` (default `true`).
- Expose `openfinAppPlatformProvider` in `feature_settings`, filter Settings flag tabs and `FeatureFlagsViewState.areAllDefaults` to `visibleFlags`, and mirror **TV Overscan Safe Area** in **Settings → Appearance & Language → Accessibility** strictly on TV.

### 4. Multi-ABI Native WireGuard Compilation & Lot 2 Onboarding Seam
- Extend `tool/build_wireguard_native.ps1` and `tool/build_wireguard_native.sh` to compile `armeabi-v7a` (`GOARCH=arm`, `GOARM=7`, `armv7a-linux-androideabi24-clang`), `arm64-v8a`, and `x86_64` once into staging and copy bit-identical `.so` files into both `apps/openfin_mobile` and `apps/openfin_tv` (`-App all|mobile|tv`).
- Introduce `WireguardImportMethod` (`configFile`, `pasteConfig`, `qrCode`, `manualEntry`) and `canPickConfigurationFile` / `supportedImportMethods` on `WireguardProfileImportService`, plus an `additionalMethodTiles` slot on `WireguardSetupMethodsGridWidget` so Lot 1 TV hides File Import and QR Scan cleanly while Lot 2 (`#62`) can plug in phone-assisted LAN QR Companion onboarding without refactoring Lot 1 UI.

---

## Consequences

### Positive
- 32-bit Amazon Fire TV sticks and GMS-free Android TV boxes run Openfin natively with full isolated userspace WireGuard VPN support and zero Google Play Services crashes.
- `apps/openfin_mobile` remains 100% regression-free while transparently gaining keyboard focusability on shared design-system controls.
- Settings UI and "Reset to Defaults" stay accurate on every platform without leaking irrelevant mobile or TV toggles.
- Every shared UI primitive stays within Openfin's `<= 2` `BackdropFilter` GPU blur budget and honors Reduced Transparency and Reduced Motion.

### Trade-offs & Follow-Up
- Maintaining two Android Gradle shells (`apps/openfin_mobile` and `apps/openfin_tv`) adds small composition-root duplication in exchange for strict binary/permission/plugin purity.
- Lot 1 TV WireGuard setup relies on manual `.conf` paste or form entry until Lot 2 (`#62`) delivers phone-assisted Jellyfin Quick Connect and LAN QR Companion onboarding over the `WireguardImportMethod` / `additionalMethodTiles` seam.

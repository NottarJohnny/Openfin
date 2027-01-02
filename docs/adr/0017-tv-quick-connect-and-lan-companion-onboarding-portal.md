# ADR-0017 — TV Jellyfin Quick Connect & Ephemeral LAN Phone Companion Onboarding Portal

- **Status:** Accepted
- **Date:** 2026-12-30
- **Linked Issue:** [#62](https://github.com/NottarJohnny/Openfin/issues/62)
- **Related ADRs:** `ADR-0005` (Mandatory HTTPS & Passwordless Encrypted Vault), `ADR-0013` (Isolated Userspace WireGuard VPN & Fail-Closed Transport), `ADR-0016` (Android TV Shell, D-Pad Focus & Platform-Scoped Feature Flags)

---

## Context

Onboarding Openfin on living-room televisions (**Android TV, Google TV, and GMS-free Amazon Fire TV**) poses a severe ergonomic bottleneck when users must enter long HTTPS/VPN server URLs, complex passwords, or full WireGuard `.conf` private keys using a directional remote control:
1. Camera QR scanning (`mobile_scanner`) and OS document pickers (`file_picker` / SAF) are unsupported or unreliable on Android TV and Fire OS, and `apps/openfin_tv` strictly forbids Google Play Services dependencies.
2. Jellyfin provides a native passwordless **Quick Connect** protocol (`QuickConnect/Enabled`, `QuickConnect/Initiate`, `QuickConnect/Connect`, `Users/AuthenticateWithQuickConnect`) ideal for both TV and mobile authentication.
3. Users still need an effortless, cloud-free way to transfer WireGuard `.conf` files and Jellyfin/Seerr Web & VPN server URLs from a smartphone to the TV without introducing any intermediate backend relay server (preserving Openfin's Client-Direct architecture).
4. Enabling Phone Companion QR onboarding by default on `OpenfinAppPlatform.tv` while keeping it opt-in (`false`) on `mobile` and `desktop` (and unsupported on `web`) requires per-platform default overrides in `openfin_core`'s feature-flag model without breaking "Reset to Defaults" dirty detection.

---

## Decision

### 1. Governed Narrow Exception to `ADR-0005` / `ADR-0013` for Ephemeral Inbound LAN Onboarding
Openfin introduces `CompanionOnboardingServerService` (implemented natively via `dart:io` `HttpServer` in `IoCompanionOnboardingServerService`, and stubbed via `UnsupportedCompanionOnboardingServerService` on Web) strictly scoped as an **explicit opt-in, ephemeral, inbound RFC 1918 LAN HTTP onboarding portal**.

- **Outbound policy untouched:** Outbound `cleartextTrafficPermitted="false"` (`AndroidManifest.xml` / `network_security_config.xml`) and `ADR-0005` HTTPS-only Web Mode enforcement for Jellyfin/Seerr remain **100% unchanged**.
- **No confirmation PIN:** Pairing relies exclusively on physical proximity to the TV screen displaying a single-use QR code / URL carrying a **256-bit CSPRNG hex token** (`64` lowercase hex chars) combined with a hard **5-minute (300 s) TTL**.
- **7-Gate Hardening Pipeline (`IoCompanionOnboardingServerService`):**
  1. **Strict RFC 1918 Bind:** Resolves an active Wi-Fi/Ethernet private RFC 1918 IPv4 address (`10/8`, `172.16/12`, `192.168/16`) while excluding loopback, cellular, VPN, and virtual bridge interfaces; binds strictly to `<LAN_IP>:0` (never `0.0.0.0`, public WAN, or CGNAT).
  2. **Mandatory Security Headers:** Sets `Cache-Control: no-store`, `Pragma: no-cache`, zero-CDN `Content-Security-Policy`, `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, and `Referrer-Policy: no-referrer` on every response.
  3. **Strict RFC 1918 Peer Check:** Rejects any non-RFC 1918 remote client IPv4 with `403 Forbidden` prior to route or token inspection.
  4. **Constant-Time Token Comparison:** Validates `/pair/<TOKEN>` using pure-Dart `ConstantTimeStringComparator.equals` before disclosing routes or session state.
  5. **Streaming `<= 64 KiB` Body Cap:** Aborts oversized `POST /pair/<TOKEN>/submit` payloads mid-stream with `413 Payload Too Large`.
  6. **Bounded Invalid-Attempt Lockout:** Malformed or invalid submissions return structured HTTP `400` field errors without consuming the token up to `10` attempts; reaching attempt `10` immediately revokes the token and closes the listener with `410 Gone`.
  7. **Atomic Single-Use `POST` & Immediate Post-Delivery Teardown:** The first valid submission atomically flips the consumed flag (replayed `POST`s return `410 Gone`), arms a 60 s apply ceiling, serves secret-free enum/key progress snapshots on `GET /pair/<TOKEN>/status`, and closes `HttpServer(force: true)` immediately after delivering the terminal `completed` snapshot (or within a `<= 5 s` grace ceiling).
- **Zero Disk Staging & Redaction:** Submitted `.conf` text and passwords stay strictly in volatile memory until encrypted into OS keyrings or wiped; `OpenfinServerUrlValidator.redactCompanionPairingToken` (chained into `redactCapabilityTokens`) masks `/pair/<64-hex>` as `/pair/<redacted-pairing-token>` across all diagnostics.
- **Immediate Lifecycle Teardown:** Pressing `BACK`/Cancel, toggling `capability.onboarding.phone_companion` OFF live, moving the app to `AppLifecycleState.paused`/`detached`, or experiencing a mid-pairing LAN change tears down the listener and revokes its token immediately.

### 2. Jellyfin Quick Connect Protocol Invariants
- Added `initiateQuickConnect`, `pollQuickConnect`, and `authenticateWithQuickConnect` to `JellyfinConnectionService` (`openfin_core`) and implemented them in `DioJellyfinConnectionService` (`openfin_connector_jellyfin`).
- All endpoint paths (`System/Info/Public`, `QuickConnect/Enabled`, `QuickConnect/Initiate`, `QuickConnect/Connect`, `Users/AuthenticateWithQuickConnect`) remain strictly relative (no leading `/`) to preserve reverse-proxy subpaths and WireGuard loopback bridge prefixes.
- Initiation probes `StartupWizardCompleted == true` and `QuickConnect/Enabled` before requesting a code; disabled servers map cleanly to `OPENFIN_JELLYFIN_QUICK_CONNECT_DISABLED`.
- Polling runs every 3 seconds under a 5-minute countdown, tolerates up to 3 consecutive transient `ResultStatus.offline` failures, maps server `404` to `OPENFIN_JELLYFIN_QUICK_CONNECT_EXPIRED`, holds `Secret` strictly in private volatile notifier memory (redacted in all DTO/request `toString()` methods and wiped on exit/expiry/completion/flag-disable/backgrounding), enforces Openfin's fail-closed VPN gate before any network packet leaves the device, and persists only canonical logical Web/VPN URLs alongside passwordless `JellyfinSessionCredentials`.

### 3. Platform-Aware Feature Flag Default Overrides
- Extended `OpenfinAppPlatform` with `nativeOnly` (`{mobile, tv, desktop}`).
- Extended `FeatureFlagDefinition` with optional `platformDefaultOverrides` (`Map<OpenfinAppPlatform, bool>`) and `resolveDefaultEnabled(OpenfinAppPlatform)`.
- Extended `FeatureFlagState` with `defaultEnabledOnActivePlatform` and updated `PersistentFeatureFlagService` and `FeatureFlagsViewState.areAllDefaults` so platform-specific defaults (`capability.onboarding.phone_companion`: `true` on `tv`, `false` on `mobile`/`desktop`, inert on `web`) never create false dirty states or redundant storage overrides.

### 4. Pure-Dart QR Matrix Rendering (`qr: ^3.0.2` in `openfin_design_system`)
- Adopted pure-Dart `package:qr` (`^3.0.2`) inside `packages/openfin_design_system` to power `GlassQrCodePainter` and `GlassQrCodeCardWidget`.
- Guarantees zero native binaries, zero Google Play Services dependencies (100% Fire OS / Android TV / iOS / Desktop / Web safe), crisp pixel-aligned modules, zero extra `BackdropFilter` layers, and an unconditional opaque `#FFFFFF` 4-module quiet zone with `#000000` modules even under Dark Cinema and Reduced Transparency modes.

---

## Consequences

### Positive
- Android TV, Google TV, and Fire TV users can configure WireGuard VPN, Jellyfin, and Seerr in seconds from any smartphone browser with zero cloud infrastructure and zero remote-control typing.
- Jellyfin Quick Connect enables passwordless sign-in across both TV (primary action) and Mobile (secondary action) over both `Web` HTTPS and `VPN` WireGuard transports.
- Zero horizontal package coupling: `openfin_core` remains 100% pure Dart, `openfin_design_system` exposes reusable QR / pairing-code / step-progress primitives, and `feature_settings` isolates `dart:io` behind a conditional Web-safe factory.

### Trade-offs & Mitigations
- Inbound LAN HTTP traffic between the phone browser and TV is unencrypted on the local Wi-Fi/Ethernet subnet because self-signed TLS certificates on ephemeral RFC 1918 IPs produce hostile browser warnings on smartphones. This risk is strictly bounded by explicit user opt-in, RFC 1918 bind + peer verification, 256-bit single-use token, 5-minute TTL, immediate post-delivery socket teardown, and the Quick Connect option (allowing users to send only non-sensitive server URLs over LAN and authenticate passwordlessly over HTTPS/VPN).

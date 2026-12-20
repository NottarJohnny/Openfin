# Implementation Plan — Embedded LAN Cast Relay Proxy for WireGuard VPN (#55)

> Linked GitHub Issue: `#55` — Embedded LAN Cast Relay Proxy for WireGuard VPN  
> Target Branch / Worktree: `feat/55-vpn-lan-cast-relay` (`../openfin-worktrees/feat-55-vpn-lan-cast-relay`)  
> Governing ADRs: `ADR-0005` (Mandatory HTTPS & Scoped Exceptions), `ADR-0011` (Video Casting), `ADR-0013` (Userspace WireGuard & Loopback Capability Bridge), `ADR-0014` (Native Go Data-Plane & Efficiency Budgets), and new **`ADR-0015`** (Embedded LAN Cast Relay Proxy for WireGuard VPN).

---

## 1. Architectural Impact & Dependencies

### Packages Created / Modified
- **Packages Created:** None (reuses existing monorepo layers strictly within the established unidirectional graph).
- **Packages Modified:**
  1. `packages/openfin_core` — Pure-Dart contracts for `VpnCastRelayService`, `VpnCastForegroundKeeperService`, `VpnCastRelaySession`, `VpnCastRelayAllowlist`, typed `BaseRequest` subclasses, `FeatureFlagIds.playerFeatureCastVpnRelay`, `OpenfinErrorCodes` / `OpenfinErrorLocalizationKeys`, `CastDeviceDescriptor.ipAddress`, `CastSessionState.wasDisconnectedFromNotification`, `IpCidrValidator.isRfc1918Ipv4*`, and `OpenfinServerUrlValidator` LAN relay verification & `/c/<redacted-cast-token>/` redaction.
  2. `packages/openfin_design_system` — New domain-agnostic zero-blur `GlassCompactNoticeStripWidget`, plus non-breaking optional `vpnRelayBadgeLabel` & `infoBannerMessage` slots on `PlayerCastDevicePickerSheetWidget` and `PlayerCastAmbientCanvasWidget` (reusing `GlassStatusBadgeWidget`, `0` new `BackdropFilter` layers).
  3. `packages/openfin_tunnel_wireguard` — Embedded Go LAN Cast Relay (`native/openfin_wg_netstack/cast_relay.go`, `cast_relay_test.go`, C-ABI exports in `main.go`, `/c/` redaction in `bridge.go`), optional FFI symbol bindings (`providesSymbol` fallback for legacy binaries), persistent control-isolate commands, `LanIpv4AddressResolver` + `PlatformLanIpv4AddressResolver`, and `UserspaceVpnCastRelayService` (with connectivity-observer LAN-IP change protection).
  4. `packages/features/feature_player` — Registers `player.feature.cast_vpn_relay` in `PlayerModuleManifest`, updates `PlayerCastArtworkUrlBuilder` to accept verified loopback bridge URLs (`tryNormalizeWireBaseUrl`), adds pure-Dart `PlayerVpnCastRelayUrlRewriter` & `PlayerVpnCastRelayNoticeMapper`, injects overridable `vpnCastRelayServiceProvider` & `vpnCastForegroundKeeperServiceProvider`, integrates full VPN Cast relay lifecycle + atomic mid-cast allowlist swaps + bidirectional `VPN ↔ Web` transport-switch teardown + live flag hot-toggling + Android notification background-paused disconnect in `PlayerSessionNotifier`, and wires VPN badge + iOS foreground guidance banner in `PlayerPage` with complete EN + FR localization.
  5. `packages/features/feature_settings` — Adds EN + FR labels in `FeatureFlagLabelResolver`, `app_en.arb`, `app_fr.arb`, and `SettingsErrorMessageResolver` for `player.feature.cast_vpn_relay` and new VPN Cast relay error keys.
  6. `apps/openfin_mobile` — Composition-root wiring in `OpenfinMobileBootstrap` (shared `FfiWireguardNativeEngine`, `UserspaceVpnCastRelayService`, `MethodChannelVpnCastForegroundKeeperService`, scoped `ADR-0005` relay validator callback injected into `MethodChannelPlayerCastService`, `vpnUpstreamOrigin` + `isCastVpnRelayEnabled` bridged to `feature_player`), Android `OpenfinVpnCastRelayService.kt` (`foregroundServiceType="mediaPlayback"`, `WifiLock`, partial `WakeLock`, localized notification + quick **Disconnect** action) + `OpenfinVpnCastForegroundBridge.kt` + `values/strings.xml` + `values-fr/strings.xml`, receiver IPv4 extraction in `OpenfinCastBridge.kt` and `OpenfinCastBridge.swift`, and EN + FR error copy in `OpenfinErrorMessageResolver`.
  7. `docs/adr/0015-embedded-lan-cast-relay-proxy-for-wireguard-vpn.md` — Dedicated Architecture Decision Record.

### Dependency Graph Check
- **Confirmed 100% compliant** with `architecture.md` and `tool/verify_dependency_boundaries.dart`:
  - **Zero `pubspec.yaml` dependency additions required** across all packages.
  - `openfin_core` remains 100% pure Dart with zero internal Openfin or Flutter dependencies.
  - `openfin_design_system` remains 100% independent of `openfin_core` and all feature/tunnel packages.
  - `openfin_tunnel_wireguard` depends only on `openfin_core` (+ `ffi`, `meta`).
  - `feature_player` and `feature_settings` depend only on `openfin_core` and `openfin_design_system` — **zero** direct dependency from `feature_player` to `openfin_tunnel_wireguard` or `feature_settings`.
  - `apps/openfin_mobile` acts strictly as the composition root wiring `UserspaceVpnCastRelayService` (from `openfin_tunnel_wireguard`), `MethodChannelPlayerCastService`, and `MethodChannelVpnCastForegroundKeeperService` via public package barrels only (`package:<pkg>/<pkg>.dart`).

### Native Go Data-Plane & C-ABI Design (`packages/openfin_tunnel_wireguard/native/openfin_wg_netstack/`)
1. **C-ABI Exports (`main.go`)**:
   - `openfin_wg_start_cast_relay(configJsonCStr *C.char) *C.char`
     - Input JSON: `{"bindIpv4":"192.168.1.42","upstreamOrigin":"http://10.8.0.10:8096","pinnedReceiverIpv4":"192.168.1.88","exactPaths":[...],"hlsDirectoryPrefixes":[...]}`
     - Output JSON: `{"ok":true,"relayBaseUrl":"http://192.168.1.42:54321/c/<64-hex>","bindIpv4":"192.168.1.42","port":54321}` or `{"ok":false,"errorCode":"...","message":"..."}`.
   - `openfin_wg_update_cast_relay_allowlist(allowlistJsonCStr *C.char) *C.char`
     - Input JSON: `{"exactPaths":[...],"hlsDirectoryPrefixes":[...]}`
     - Output JSON: `{"ok":true}` or `{"ok":false,"errorCode":"...","message":"..."}`.
   - `openfin_wg_stop_cast_relay() *C.char`
     - Output JSON: `{"ok":true}`.
   - `stopActiveRuntime()` in `main.go` unconditionally calls `rt.castRelay.Close()` so the LAN relay can never outlive the WireGuard tunnel.
   - **Legacy binary graceful fallback**: `FfiWireguardNativeBindings` resolves all three symbols lazily via `library.providesSymbol(...)` and exposes `bool get supportsLanCastRelay`. When loading a prebuilt binary lacking these symbols, `UserspaceVpnCastRelayService` never crashes and fails closed with `OpenfinErrorCodes.playerCastVpnRelayUnavailable`.
2. **Request Pipeline & Hardening (`cast_relay.go`)**:
   - **Strict Bind Validation**: Refuses `0.0.0.0`, `127.0.0.1`, link-local, CGNAT, public IPs, and IPv6; binds strictly via `net.Listen("tcp4", net.JoinHostPort(bindIpv4, "0"))` after verifying strict RFC 1918 IPv4 (`10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`).
   - **Source IP Hybrid Pinning**: Parses `r.RemoteAddr` → `netip.Addr.Unmap()`. Always enforces RFC 1918 IPv4; when `pinnedReceiverIpv4` is present (Chromecast SDK exposed IPv4), additionally requires `remoteAddr == pinnedReceiverAddr`; rejects all mismatches with `403 Forbidden`.
   - **HTTP Method Gate**: Permits solely `GET`, `HEAD`, and `OPTIONS`; rejects mutating methods (`POST`, `PUT`, `PATCH`, `DELETE`, etc.) with `405 Method Not Allowed` (`Allow: GET, HEAD, OPTIONS`).
   - **256-Bit Constant-Time Token Gate**: Requires `/c/<64-hex-token>/...` verified via `subtle.ConstantTimeCompare` (generated with `crypto/rand`, never persisted); rejects invalid/missing tokens with `403 Forbidden` before CORS preflight or upstream dialing.
   - **CORS Preflight (`OPTIONS`)**: Returns `204 No Content` with `Access-Control-Allow-Origin: *`, `Access-Control-Allow-Methods: GET, HEAD, OPTIONS`, `Access-Control-Allow-Headers: Range, Origin, Accept, Content-Type, If-Range, If-None-Match, If-Modified-Since`, `Access-Control-Expose-Headers: Content-Length, Content-Range, Accept-Ranges, Content-Type`, `Access-Control-Max-Age: 600` without dialing `netstack`.
   - **Path Traversal & Active-Media-Only Allowlist Gate**: Rejects `//`, `\`, `\x00`, `.` / `..` (including URL-encoded `%2e%2e`, `%2f`, `%5c`) with `403 Forbidden`. Reads atomic `atomic.Pointer[castRelayAllowlistSnapshot]` and authorizes strictly:
     - Exact match in `exactPaths` (active Direct Play stream, active `.m3u8` playlist, active item external `.vtt` subtitles, active item artwork), OR
     - Prefix match in `hlsDirectoryPrefixes` (strictly scoped to the active item's HLS directory, `>= 2` non-empty path segments, never `/` or `/Videos/`) combined with an allowed HLS media/manifest/key/subtitle extension (`.m3u8`, `.ts`, `.m4s`, `.mp4`, `.aac`, `.vtt`, `.key`).
     - Rejects all general Jellyfin APIs (`/Users`, `/Sessions`, `/System`, `/Plugins`, `/Library`, metadata/admin endpoints), all Seerr paths, and previously active items' paths with `403 Forbidden` prior to dialing `netstack`.
   - **Upstream Netstack Execution, Anti-SSRF `3xx` & HLS `.m3u8` Rewriting**:
     - Uses `activeRuntime.httpClient` (`gVisor netstack`, `r.Context()` cancellation on receiver disconnect/seek, `502 Bad Gateway` fail-closed on tunnel errors with `redactCapabilityTokens` redaction).
     - Blocks cross-origin `3xx` redirects AND any same-origin `3xx` redirect whose target path escapes the active-media allowlist (`403 Forbidden`).
     - Reuses `rewriteHlsPlaylist` (bounded `<= 8 MiB` buffer, `Accept-Encoding` omitted for `.m3u8`) under `/c/<64-hex-token>` and verifies every rewritten absolute/root-relative URI remains within the active-media allowlist (else `403 Forbidden`).
     - Streams `GET`/`HEAD` responses with CORS headers, full `Range` / `206 Partial Content` / `Content-Range` / `Accept-Ranges` / `Content-Length` passthrough, and pooled `128 KiB` `sync.Pool` `io.CopyBuffer` (**0 Dart↔Go FFI calls/sec**).
   - **Native Build Scripts**: Existing `tool/build_wireguard_native.ps1` and `tool/build_wireguard_native.sh` compile `.` in `packages/openfin_tunnel_wireguard/native/openfin_wg_netstack`, automatically picking up `cast_relay.go`.

### Android Foreground Service & Scoped `ADR-0005` Exception (`apps/openfin_mobile`)
1. **Android Manifest & Foreground Service (`OpenfinVpnCastRelayService.kt`)**:
   - Adds `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK`, `WAKE_LOCK`, and `POST_NOTIFICATIONS` to `apps/openfin_mobile/android/app/src/main/AndroidManifest.xml`.
   - Declares `<service android:name=".OpenfinVpnCastRelayService" android:exported="false" android:foregroundServiceType="mediaPlayback" />`.
   - Retains `network_security_config.xml` strictly unchanged (`<base-config cleartextTrafficPermitted="false" />` globally + `127.0.0.1` loopback exception only).
   - Acquires `WifiManager.WifiLock` (`WIFI_MODE_FULL_LOW_LATENCY` on API 29+, `WIFI_MODE_FULL_HIGH_PERF` on API 24–28, non-reference-counted) and `PowerManager.PARTIAL_WAKE_LOCK` (`"Openfin:VpnCastRelayWakeLock"`, non-reference-counted) strictly while relaying; releases both unconditionally in `ACTION_STOP`, `ACTION_DISCONNECT`, `onTaskRemoved()`, and `onDestroy()`.
   - Displays persistent ongoing `IMPORTANCE_LOW` notification localized via `values/strings.xml` (EN) & `values-fr/strings.xml` (FR) (`"Casting via VPN"` / `"Diffusion via VPN"` + `"Relaying to %1$s"` / `"Relais vers %1$s"` + quick action `"Disconnect"` / `"Déconnecter"`).
   - On Android 13+ (API 33+), `OpenfinVpnCastForegroundBridge.kt` checks/requests `POST_NOTIFICATIONS` non-destructively and catches `ForegroundServiceStartNotAllowedException` (API 31+) cleanly, returning a structured error so Flutter aborts relay startup without leaking sockets or locks.
   - Tapping **Disconnect** on the notification stops the service + locks immediately, ends the native `CastSession` as a safety net, and delivers `"disconnectRequested"` to Flutter over `EventChannel("com.openfin.openfin_mobile/vpn_cast_foreground_events")` so Flutter tears down the Go relay and restores local playback **paused** if the app is backgrounded.
2. **Receiver IPv4 Exposure (`OpenfinCastBridge.kt` & `OpenfinCastBridge.swift`)**:
   - Android (`OpenfinCastBridge.kt`): Extracts IPv4 (`if (addr is Inet4Address) addr.hostAddress`) from `session.castDevice?.inetAddress` (and `CastDevice.getFromBundle(route.extras)?.inetAddress`) into `"ipAddress"` on device payloads.
   - iOS (`OpenfinCastBridge.swift`): Inside `#if canImport(GoogleCast)`, extracts IPv4 (`device.networkAddress.addressType == .IPv4 ? device.networkAddress.ipAddress : nil`) into `"ipAddress"` on `GCKDevice` payloads. AirPlay payloads omit `"ipAddress"`, cleanly triggering the RFC 1918 + 256-bit token + active-media allowlist fallback.
3. **Scoped `ADR-0005` Exception in `MethodChannelPlayerCastService`**:
   - Accepts an injected `bool Function(String candidateUrl)? isAuthorizedLanRelayUrl` validator wired in `OpenfinMobileBootstrap` to `resolvedVpnCastRelayService.isAuthorizedActiveRelayUrl`.
   - `loadMedia` permits cleartext `http://` **solely** when `isAuthorizedLanRelayUrl(url)` returns `true` (verifying exact active LAN relay IPv4 + ephemeral port + `/c/<64-hex-token>/` prefix). Applied uniformly to `request.mediaUrl`, every `request.subtitleTracks[i].url`, and `request.artworkUrl`. Any other `http://` URL (including arbitrary RFC 1918 URLs or stale tokens) is rejected with `OpenfinErrorCodes.insecureHttpUrlRejected`.

### ADR Required
- **Yes:** `docs/adr/0015-embedded-lan-cast-relay-proxy-for-wireguard-vpn.md`.

---

## 2. Core Contracts (Requests & Results)

### Requests (`BaseRequest` Subclasses in `packages/openfin_core`)
- `CheckVpnCastRelaySupportRequest` (`packages/openfin_core/lib/src/domain/requests/network/check_vpn_cast_relay_support_request.dart`) — `actionType: ResultActionType.fetch`; checks whether the host runtime and loaded `openfin_wg_netstack` library support LAN Cast relaying.
- `StartVpnCastRelayRequest` (`packages/openfin_core/lib/src/domain/requests/network/start_vpn_cast_relay_request.dart`) — `actionType: ResultActionType.command`; fields: `upstreamOrigin` (`String`, required canonical Jellyfin origin), `allowlist` (`VpnCastRelayAllowlist`, required), `pinnedReceiverIpv4` (`String?`, optional Chromecast IPv4).
- `UpdateVpnCastRelayAllowlistRequest` (`packages/openfin_core/lib/src/domain/requests/network/update_vpn_cast_relay_allowlist_request.dart`) — `actionType: ResultActionType.update`; fields: `allowlist` (`VpnCastRelayAllowlist`, required).
- `StopVpnCastRelayRequest` (`packages/openfin_core/lib/src/domain/requests/network/stop_vpn_cast_relay_request.dart`) — `actionType: ResultActionType.command`; fields: `reason` (`String?`, optional diagnostic reason).
- `StartVpnCastForegroundRequest` (`packages/openfin_core/lib/src/domain/requests/player/start_vpn_cast_foreground_request.dart`) — `actionType: ResultActionType.command`; fields: `deviceName` (`String`, required receiver display name), `mediaTitle` (`String?`, optional media title for notification context).
- `StopVpnCastForegroundRequest` (`packages/openfin_core/lib/src/domain/requests/player/stop_vpn_cast_foreground_request.dart`) — `actionType: ResultActionType.command`; fields: `reason` (`String?`, optional diagnostic reason).

### Domain Models (`packages/openfin_core`)
- `VpnCastRelayAllowlist` (`packages/openfin_core/lib/src/domain/models/network/vpn_cast_relay_allowlist.dart`) — immutable unmodifiable `exactPaths` (`List<String>`) and `hlsDirectoryPrefixes` (`List<String>`), plus `isEmpty` / `isNotEmpty` getters.
- `VpnCastRelaySession` (`packages/openfin_core/lib/src/domain/models/network/vpn_cast_relay_session.dart`) — immutable `relayBaseUrl`, `bindIpv4`, `port`, `upstreamOrigin`, `pinnedReceiverIpv4`, `allowlist`; `toString()` strictly redacts `/c/<64-hex>` via `OpenfinServerUrlValidator.redactCastRelayToken`.
- `CastDeviceDescriptor` *(modified)* — adds optional `ipAddress` (`String?`, canonical IPv4 literal when exposed by native Cast SDK).
- `CastSessionState` *(modified)* — adds optional `wasDisconnectedFromNotification` (`bool`, default `false`).

### Service Contracts & Result Signatures (`packages/openfin_core`)
- **`VpnCastRelayService`** (`packages/openfin_core/lib/src/domain/services/network/vpn_cast_relay_service.dart`):
  - `VpnCastRelaySession? get currentSession`
  - `Stream<VpnCastRelaySession?> get sessionStream`
  - `bool isAuthorizedActiveRelayUrl(String candidateUrl)`
  - `VpnCastRelayService.isRelaySupported(CheckVpnCastRelaySupportRequest request)` → `Future<ObjectResult<bool>>`
  - `VpnCastRelayService.startRelay(StartVpnCastRelayRequest request)` → `Future<ObjectResult<VpnCastRelaySession>>`
  - `VpnCastRelayService.updateAllowlist(UpdateVpnCastRelayAllowlistRequest request)` → `Future<ObjectResult<VpnCastRelaySession>>`
  - `VpnCastRelayService.stopRelay(StopVpnCastRelayRequest request)` → `Future<ActionResult>`
- **`VpnCastForegroundKeeperService`** (`packages/openfin_core/lib/src/domain/services/player/vpn_cast_foreground_keeper_service.dart`):
  - `Stream<void> get notificationDisconnectRequests`
  - `VpnCastForegroundKeeperService.startForegroundRelay(StartVpnCastForegroundRequest request)` → `Future<ActionResult>`
  - `VpnCastForegroundKeeperService.stopForegroundRelay(StopVpnCastForegroundRequest request)` → `Future<ActionResult>`
  - `VpnCastForegroundKeeperService.disposeService(StopVpnCastForegroundRequest request)` → `Future<ActionResult>`

---

## 3. Exact File & Class Inventory (1 Class Per File)

| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/constants/feature_flag_ids.dart` | `FeatureFlagIds` | Add `playerFeatureCastVpnRelay = 'player.feature.cast_vpn_relay'` |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/constants/openfin_error_codes.dart` | `OpenfinErrorCodes` | Add 4 VPN Cast relay error code constants |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/constants/openfin_error_localization_keys.dart` | `OpenfinErrorLocalizationKeys` | Add 4 matching localization key constants |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/network/ip_cidr_validator.dart` | `IpCidrValidator` | Add `isRfc1918Ipv4Bytes` & `isRfc1918Ipv4Address` |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/credentials/openfin_server_url_validator.dart` | `OpenfinServerUrlValidator` | Add `redactedCastRelayTokenPlaceholder`, `redactCastRelayToken`, `redactCapabilityTokens`, and `isVerifiedLanCastRelayUrl` |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/results/openfin_error.dart` | `OpenfinError` | Redact `/t/` and `/c/` capability tokens in `toString()` |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/network/wireguard_tunnel_telemetry.dart` | `WireguardTunnelTelemetry` | Use `OpenfinServerUrlValidator.redactCapabilityTokens` in `toString()` |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/player/cast_device_descriptor.dart` | `CastDeviceDescriptor` | Add optional `ipAddress` field for Hybrid Receiver IPv4 Pinning |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/player/cast_session_state.dart` | `CastSessionState` | Add optional `wasDisconnectedFromNotification` flag |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/network/vpn_cast_relay_allowlist.dart` | `VpnCastRelayAllowlist` | Immutable active-media exact paths & scoped HLS directory prefixes |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/network/vpn_cast_relay_session.dart` | `VpnCastRelaySession` | Immutable active LAN Cast relay snapshot with redacted `toString()` |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/network/check_vpn_cast_relay_support_request.dart` | `CheckVpnCastRelaySupportRequest` | `BaseRequest` checking native LAN Cast relay capability |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/network/start_vpn_cast_relay_request.dart` | `StartVpnCastRelayRequest` | `BaseRequest` starting session-scoped LAN Cast relay |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/network/update_vpn_cast_relay_allowlist_request.dart` | `UpdateVpnCastRelayAllowlistRequest` | `BaseRequest` atomically replacing active-media allowlist |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/network/stop_vpn_cast_relay_request.dart` | `StopVpnCastRelayRequest` | `BaseRequest` tearing down LAN Cast relay and revoking token |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/services/network/vpn_cast_relay_service.dart` | `VpnCastRelayService` | Abstract pure-Dart service contract for VPN LAN Cast relay |
| CREATE | `openfin_core/data` | `packages/openfin_core/lib/src/data/services/network/unsupported_vpn_cast_relay_service.dart` | `UnsupportedVpnCastRelayService` | Fail-closed fallback `VpnCastRelayService` for Web/Desktop/tests |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/player/start_vpn_cast_foreground_request.dart` | `StartVpnCastForegroundRequest` | `BaseRequest` starting Android VPN Cast foreground keep-alive |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/player/stop_vpn_cast_foreground_request.dart` | `StopVpnCastForegroundRequest` | `BaseRequest` stopping Android VPN Cast foreground keep-alive |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/services/player/vpn_cast_foreground_keeper_service.dart` | `VpnCastForegroundKeeperService` | Abstract pure-Dart service contract for OS foreground relay keep-alive & notification disconnect events |
| CREATE | `openfin_core/data` | `packages/openfin_core/lib/src/data/services/player/noop_vpn_cast_foreground_keeper_service.dart` | `NoopVpnCastForegroundKeeperService` | Zero-overhead no-op `VpnCastForegroundKeeperService` for iOS/Desktop/Web/tests |
| MODIFY | `openfin_core` | `packages/openfin_core/lib/openfin_core.dart` | *(barrel)* | Export all new `openfin_core` models, requests, and services |
| CREATE | `openfin_design_system/components` | `packages/openfin_design_system/lib/src/components/feedback/glass_compact_notice_strip_widget.dart` | `GlassCompactNoticeStripWidget` | Reusable zero-blur compact Glass informational strip (`GlassSurfaceLevel.subtle`, Reduced Transparency compliant) |
| MODIFY | `openfin_design_system/components` | `packages/openfin_design_system/lib/src/components/player/player_cast_device_picker_sheet_widget.dart` | `PlayerCastDevicePickerSheetWidget` | Add optional `vpnRelayBadgeLabel` (`GlassStatusBadgeWidget`) and `infoBannerMessage` (`GlassCompactNoticeStripWidget`) with 0 added blur |
| MODIFY | `openfin_design_system/components` | `packages/openfin_design_system/lib/src/components/player/player_cast_ambient_canvas_widget.dart` | `PlayerCastAmbientCanvasWidget` | Add optional `vpnRelayBadgeLabel` (`GlassStatusBadgeWidget`) and `infoBannerMessage` (`GlassCompactNoticeStripWidget`) with 0 added blur |
| MODIFY | `openfin_design_system` | `packages/openfin_design_system/lib/openfin_design_system.dart` | *(barrel)* | Export `GlassCompactNoticeStripWidget` |
| CREATE | `openfin_tunnel_wireguard/native` | `packages/openfin_tunnel_wireguard/native/openfin_wg_netstack/cast_relay.go` | `lanCastRelay` *(Go)* | Session-scoped RFC 1918 LAN HTTP relay, Hybrid IP pinning, 256-bit constant-time token, active-media allowlist, CORS, anti-SSRF `3xx`/HLS rewriting, pooled `io.CopyBuffer` |
| MODIFY | `openfin_tunnel_wireguard/native` | `packages/openfin_tunnel_wireguard/native/openfin_wg_netstack/main.go` | `activeTunnelRuntime` *(Go)* | Hold `castRelay`, tear down in `stopActiveRuntime()`, export `openfin_wg_start_cast_relay`, `openfin_wg_update_cast_relay_allowlist`, `openfin_wg_stop_cast_relay` |
| MODIFY | `openfin_tunnel_wireguard/native` | `packages/openfin_tunnel_wireguard/native/openfin_wg_netstack/bridge.go` | `redactCapabilityTokens` *(Go)* | Redact `/c/<64-hex>/` as `/c/<redacted-cast-token>/` alongside `/t/<redacted>/` |
| CREATE | `openfin_tunnel_wireguard/domain` | `packages/openfin_tunnel_wireguard/lib/src/domain/wireguard_cast_relay_start_snapshot.dart` | `WireguardCastRelayStartSnapshot` | Immutable native FFI LAN Cast relay start payload (`relayBaseUrl`, `bindIpv4`, `port`) |
| CREATE | `openfin_tunnel_wireguard/domain` | `packages/openfin_tunnel_wireguard/lib/src/domain/lan_ipv4_address_resolver.dart` | `LanIpv4AddressResolver` | Abstract domain boundary resolving the host's active RFC 1918 LAN IPv4 address |
| MODIFY | `openfin_tunnel_wireguard/domain` | `packages/openfin_tunnel_wireguard/lib/src/domain/wireguard_native_engine.dart` | `WireguardNativeEngine` | Add `supportsLanCastRelay`, `startCastRelay`, `updateCastRelayAllowlist`, `stopCastRelay` |
| CREATE | `openfin_tunnel_wireguard/data` | `packages/openfin_tunnel_wireguard/lib/src/data/config/platform_lan_ipv4_address_resolver.dart` | `PlatformLanIpv4AddressResolver` | `dart:io` `NetworkInterface.list` resolver selecting active Wi-Fi/LAN RFC 1918 IPv4 while excluding cellular/tunnel/virtual interfaces |
| MODIFY | `openfin_tunnel_wireguard/data` | `packages/openfin_tunnel_wireguard/lib/src/data/ffi/ffi_wireguard_native_bindings.dart` | `FfiWireguardNativeBindings` | Optional `providesSymbol` bindings for the 3 Cast relay C-ABI symbols + `supportsLanCastRelay` |
| MODIFY | `openfin_tunnel_wireguard/data` | `packages/openfin_tunnel_wireguard/lib/src/data/ffi/ffi_wireguard_control_isolate.dart` | `FfiWireguardControlIsolate` | Execute `start_cast_relay`, `update_cast_relay_allowlist`, `stop_cast_relay` off the UI isolate |
| MODIFY | `openfin_tunnel_wireguard/data` | `packages/openfin_tunnel_wireguard/lib/src/data/ffi/ffi_wireguard_native_engine.dart` | `FfiWireguardNativeEngine` | Implement `supportsLanCastRelay`, `startCastRelay`, `updateCastRelayAllowlist`, `stopCastRelay` with token-redacted errors |
| CREATE | `openfin_tunnel_wireguard/data` | `packages/openfin_tunnel_wireguard/lib/src/data/services/userspace_vpn_cast_relay_service.dart` | `UserspaceVpnCastRelayService` | Concrete `VpnCastRelayService` coordinating LAN IPv4 resolution, native Go relay, tunnel drop teardown, LAN IP change detection, and `isAuthorizedActiveRelayUrl` |
| MODIFY | `openfin_tunnel_wireguard` | `packages/openfin_tunnel_wireguard/lib/openfin_tunnel_wireguard.dart` | *(barrel)* | Export `WireguardCastRelayStartSnapshot`, `LanIpv4AddressResolver`, `PlatformLanIpv4AddressResolver`, `UserspaceVpnCastRelayService` |
| MODIFY | `feature_player/module` | `packages/features/feature_player/lib/src/module/player_module_manifest.dart` | `PlayerModuleManifest` | Register `FeatureFlagIds.playerFeatureCastVpnRelay` (`permanent`, default `true`, depends on `player.feature.cast` & `capability.vpn.wireguard.enabled`) |
| MODIFY | `feature_player/domain` | `packages/features/feature_player/lib/src/domain/player_feature_flags_state.dart` | `PlayerFeatureFlagsState` | Add `isCastVpnRelayEnabled` (`default: true`) |
| MODIFY | `feature_player/domain` | `packages/features/feature_player/lib/src/domain/player_jellyfin_session_state.dart` | `PlayerJellyfinSessionState` | Add optional `vpnUpstreamOrigin` for starting LAN Cast relay without coupling to `feature_settings` |
| MODIFY | `feature_player/domain` | `packages/features/feature_player/lib/src/domain/player_cast_artwork_url_builder.dart` | `PlayerCastArtworkUrlBuilder` | Use `OpenfinServerUrlValidator.tryNormalizeWireBaseUrl` so artwork builds cleanly in both Web HTTPS and VPN loopback modes |
| CREATE | `feature_player/domain` | `packages/features/feature_player/lib/src/domain/player_vpn_cast_relay_url_rewriter.dart` | `PlayerVpnCastRelayUrlRewriter` | Pure-Dart active-media `VpnCastRelayAllowlist` extractor and loopback → LAN relay `LoadCastMediaRequest` URL rewriter |
| CREATE | `feature_player/domain` | `packages/features/feature_player/lib/src/domain/player_vpn_cast_relay_notice_mapper.dart` | `PlayerVpnCastRelayNoticeMapper` | Maps VPN Cast relay error codes to categorized `PlayerTransientNoticeKind` values |
| MODIFY | `feature_player/domain` | `packages/features/feature_player/lib/src/domain/player_transient_notice_kind.dart` | `PlayerTransientNoticeKind` | Add `castVpnRelayDisabledResumedLocally`, `castDisconnectedForTransportSwitch`, `castVpnRelayNoLocalNetwork`, `castVpnRelayUnavailable`, `castVpnRelayStartFailed` |
| CREATE | `feature_player/presentation` | `packages/features/feature_player/lib/src/presentation/providers/vpn_cast_relay_service_provider.dart` | `vpnCastRelayServiceProvider` | Overridable Riverpod provider for `VpnCastRelayService` (defaults to `UnsupportedVpnCastRelayService`) |
| CREATE | `feature_player/presentation` | `packages/features/feature_player/lib/src/presentation/providers/vpn_cast_foreground_keeper_service_provider.dart` | `vpnCastForegroundKeeperServiceProvider` | Overridable Riverpod provider for `VpnCastForegroundKeeperService` (defaults to `NoopVpnCastForegroundKeeperService`) |
| MODIFY | `feature_player/presentation` | `packages/features/feature_player/lib/src/presentation/state/player_session_view_state.dart` | `PlayerSessionViewState` | Add `isCastVpnRelayEnabled` and `isVpnCastRelayActive` |
| MODIFY | `feature_player/presentation` | `packages/features/feature_player/lib/src/presentation/providers/player_session_notifier.dart` | `PlayerSessionNotifier` | Full VPN Cast relay lifecycle, atomic mid-cast allowlist swap, bidirectional `VPN ↔ Web` teardown, live flag toggling, iOS Control Center AirPlay guard, Android notification background-paused disconnect, `401`/`403` Cast handoff handling |
| MODIFY | `feature_player/presentation` | `packages/features/feature_player/lib/src/presentation/mappers/player_hud_contract_mapper.dart` | `PlayerHudContractMapper` | Map new `PlayerTransientNoticeKind` values to localized EN/FR copy |
| MODIFY | `feature_player/presentation` | `packages/features/feature_player/lib/src/presentation/pages/player_page.dart` | `PlayerPage` | Pass `vpnRelayBadgeLabel` and iOS-only VPN `infoBannerMessage` to `PlayerCastDevicePickerSheetWidget` and `PlayerCastAmbientCanvasWidget` |
| MODIFY | `feature_player/l10n` | `packages/features/feature_player/lib/src/l10n/app_en.arb` & `app_fr.arb` (+ generated) | `FeaturePlayerLocalizations` | Add EN + FR copy for VPN relay badge, iOS foreground banner, and all new VPN Cast notices |
| MODIFY | `feature_player` | `packages/features/feature_player/lib/feature_player.dart` | *(barrel)* | Export `PlayerVpnCastRelayUrlRewriter`, `PlayerVpnCastRelayNoticeMapper`, `vpnCastRelayServiceProvider`, `vpnCastForegroundKeeperServiceProvider` |
| MODIFY | `feature_settings/l10n` | `packages/features/feature_settings/lib/src/l10n/feature_flag_label_resolver.dart` | `FeatureFlagLabelResolver` | Resolve title & description for `flagPlayerFeatureCastVpnRelayTitle` / `Description` |
| MODIFY | `feature_settings/l10n` | `packages/features/feature_settings/lib/src/l10n/settings_error_message_resolver.dart` | `SettingsErrorMessageResolver` | Map the 4 new VPN Cast relay error localization keys |
| MODIFY | `feature_settings/l10n` | `packages/features/feature_settings/lib/src/l10n/app_en.arb` & `app_fr.arb` (+ generated) | `FeatureSettingsLocalizations` | Add EN + FR copy for `player.feature.cast_vpn_relay` flag and 4 error keys |
| CREATE | `openfin_mobile/data` | `apps/openfin_mobile/lib/src/data/method_channel_vpn_cast_foreground_keeper_service.dart` | `MethodChannelVpnCastForegroundKeeperService` | Platform-channel implementation of `VpnCastForegroundKeeperService` (lazy EventChannel attachment, safe no-op on iOS/MissingPlugin) |
| MODIFY | `openfin_mobile/data` | `apps/openfin_mobile/lib/src/data/method_channel_player_cast_service.dart` | `MethodChannelPlayerCastService` | Parse `ipAddress` on `CastDeviceDescriptor`, inject `isAuthorizedLanRelayUrl` for scoped `ADR-0005` exception on `mediaUrl` + `subtitleTracks` + `artworkUrl`, redact capability tokens |
| MODIFY | `openfin_mobile/app` | `apps/openfin_mobile/lib/src/app/openfin_mobile_bootstrap.dart` | `OpenfinMobileBootstrap` | Wire shared `FfiWireguardNativeEngine`, `UserspaceVpnCastRelayService`, `MethodChannelVpnCastForegroundKeeperService`, `isAuthorizedLanRelayUrl`, `vpnUpstreamOrigin`, and `isCastVpnRelayEnabled` |
| MODIFY | `openfin_mobile/l10n` | `apps/openfin_mobile/lib/src/l10n/openfin_error_message_resolver.dart`, `app_en.arb`, `app_fr.arb` (+ generated) | `OpenfinErrorMessageResolver` | Map the 4 new VPN Cast relay error localization keys in EN + FR |
| CREATE | `openfin_mobile/android` | `apps/openfin_mobile/android/app/src/main/kotlin/com/openfin/openfin_mobile/OpenfinVpnCastRelayService.kt` | `OpenfinVpnCastRelayService` *(Kotlin)* | Android Foreground Service (`mediaPlayback`), localized ongoing notification + **Disconnect** action, `WifiLock` + partial `WakeLock` |
| CREATE | `openfin_mobile/android` | `apps/openfin_mobile/android/app/src/main/kotlin/com/openfin/openfin_mobile/OpenfinVpnCastForegroundBridge.kt` | `OpenfinVpnCastForegroundBridge` *(Kotlin)* | MethodChannel/EventChannel bridge managing `OpenfinVpnCastRelayService`, Android 13+ notification permission check, and notification disconnect event forwarding |
| MODIFY | `openfin_mobile/android` | `apps/openfin_mobile/android/app/src/main/kotlin/com/openfin/openfin_mobile/MainActivity.kt` | `MainActivity` *(Kotlin)* | Register & dispose `OpenfinVpnCastForegroundBridge` |
| MODIFY | `openfin_mobile/android` | `apps/openfin_mobile/android/app/src/main/kotlin/com/openfin/openfin_mobile/OpenfinCastBridge.kt` | `OpenfinCastBridge` *(Kotlin)* | Expose Chromecast IPv4 (`device.inetAddress`) in device payloads |
| MODIFY | `openfin_mobile/android` | `apps/openfin_mobile/android/app/src/main/AndroidManifest.xml` | *(manifest)* | Declare `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK`, `WAKE_LOCK`, `POST_NOTIFICATIONS`, and `OpenfinVpnCastRelayService` |
| CREATE | `openfin_mobile/android` | `apps/openfin_mobile/android/app/src/main/res/values/strings.xml` | *(Android EN strings)* | English notification channel, title, body, and Disconnect action strings |
| CREATE | `openfin_mobile/android` | `apps/openfin_mobile/android/app/src/main/res/values-fr/strings.xml` | *(Android FR strings)* | French notification channel, title, body, and Disconnect action strings |
| MODIFY | `openfin_mobile/ios` | `apps/openfin_mobile/ios/Runner/OpenfinCastBridge.swift` | `OpenfinCastBridge` *(Swift)* | Expose Chromecast IPv4 (`device.networkAddress.ipAddress` when `.IPv4`) inside `#if canImport(GoogleCast)` |
| CREATE | `docs/adr` | `docs/adr/0015-embedded-lan-cast-relay-proxy-for-wireguard-vpn.md` | `ADR-0015` | Document LAN Cast relay security model, active-media allowlist, Android FGS lifecycle, and scoped `ADR-0005` / `ADR-0013` exceptions |

---

## 4. Plugins, Feature Flags & UI Slots

### Registered Flags
- **`FeatureFlagIds.playerFeatureCastVpnRelay`** (`'player.feature.cast_vpn_relay'`):
  - **Module:** `ModuleIds.player` (`PlayerModuleManifest`)
  - **Scope:** `FeatureFlagScope.capability`
  - **Lifecycle:** `FeatureFlagLifecycle.permanent`
  - **Default:** `true`
  - **Depends On:** `const <String>[FeatureFlagIds.playerFeatureCast, FeatureFlagIds.capabilityVpnWireguardEnabled]` (automatically cascades `capability.player.enabled`, `player.feature.cast`, and `capability.vpn.wireguard.enabled` via `PersistentFeatureFlagService`'s transitive parent resolution, and automatically defaults inactive on Web where `capability.vpn.wireguard.enabled` is `false`).
  - **Hot-Toggle Behavior:**
    - `ON → OFF` while casting in VPN mode: disconnects Cast cleanly, tears down LAN relay & revokes 256-bit token, stops Android Foreground Service & releases `WifiLock`/`WakeLock`, displays `playerNoticeCastVpnRelayDisabledResumedLocally`, and resumes local playback at `T_remote`.
    - `OFF` in VPN mode: tapping Cast or activating iOS Control Center AirPlay starts zero discovery/relay sockets, never sends `127.0.0.1` or tunnel URLs, and shows `playerNoticeCastUnavailableInVpnMode` pointing to Settings.
    - `OFF → ON` live: immediately enables Cast over VPN without restarting Openfin or reconnecting WireGuard.
    - Web mode casting remains 100% unaffected regardless of `player.feature.cast_vpn_relay`.

### UI Slots Used / Exposed
- **`ModuleIds.player` (`/player`)**: Existing `ComponentSlotIds.videoPlayerHud` (wrapped inside `ComponentVariantHostWidget` → `ModuleErrorBoundaryWidget`), plus `PlayerCastDevicePickerSheetWidget` and `PlayerCastAmbientCanvasWidget`.
- **`UiSlotIds.settingsModules`**: Automatically renders `player.feature.cast_vpn_relay` inside **Settings → Modules & Feature Flags → Sections** via `SettingsSectionsFlagsTabWidget` with localized title, description, `Permanent` badge, and live parent-dependency locking.
- **`UiSlotIds.settingsDiagnostics`**: Continues honoring `ModuleErrorBoundaryWidget` and redacts any `/c/<64-hex>/` tokens via `OpenfinServerUrlValidator.redactCapabilityTokens` / `OpenfinError.toString()`.
- **Floating Glass Dock**: Unchanged (Level-1 destinations remain `Catalogue`, `Library`, `Settings`).

### Error Boundary & Offline Handling
- All Player HUD components remain isolated inside `ComponentVariantHostWidget` (`ModuleErrorBoundaryWidget`).
- Offline / Unconfigured Jellyfin: Handled upfront before Cast can open (`PlayerSessionErrorKind.unconfiguredServer`).
- Expired Jellyfin (`401 Unauthorized`) during Cast handoff or track/episode switch: tears down LAN relay + Android Foreground Service, disconnects Cast, and escalates to `PlayerSessionErrorKind.sessionExpired` with direct **Open Settings** CTA.
- Transcoding Forbidden (`403 Forbidden`) during Cast handoff: tears down relay + Foreground Service, disconnects Cast, rolls back to local playback at `T`, and shows `playerNoticeTranscodingNotPermitted`.
- Cellular-only / No RFC 1918 LAN IPv4 or legacy native binary: fails closed cleanly without binding `0.0.0.0` or crashing, keeps local playback running, and surfaces a dedicated localized HUD transient notice.
- WireGuard tunnel drop or Wi-Fi LAN IP change mid-cast: `UserspaceVpnCastRelayService` immediately stops the stale relay and emits `null` on `sessionStream`; `PlayerSessionNotifier` reacts immediately by disconnecting Cast, stopping Android Foreground Service/locks, and resuming local playback at `T_remote` with a localized notice.

---

## 5. Glass Design System, Reusable Components & Localization (EN + FR)

### Design System Primitives Reused
- `GlassStatusBadgeWidget` (0 blur, WCAG 2.1 AA contrast via `OpenfinContrastResolver`) — renders the compact `"Relaying via VPN"` / `"Relais via VPN"` badge in `PlayerCastDevicePickerSheetWidget` and `PlayerCastAmbientCanvasWidget`.
- `GlassSurfaceWidget` (existing blur tiers & Reduced Transparency opaque fallback).
- `PlayerTransientNoticeWidget` (existing HUD transient notice pill).

### New Reusable Widgets Extracted (`>= 3` or Non-Unique Vocation)
- **`GlassCompactNoticeStripWidget`** (`packages/openfin_design_system/lib/src/components/feedback/glass_compact_notice_strip_widget.dart`) — extracted to `openfin_design_system` (domain-agnostic, non-unique vocation, 0 `Widget _build...()` helper methods):
  - Single-strip zero-blur Glass informational notice (`GlassSurfaceWidget(level: GlassSurfaceLevel.subtle, enableBlur: false)`, `OpenfinRadius.medium`, `OpenfinSpacing.small` padding, 1px semantic border via `glassTheme.resolveStatusColor`, leading icon + wrapping `bodySmall` text).
  - Used in both `PlayerCastDevicePickerSheetWidget` and `PlayerCastAmbientCanvasWidget` for the non-blocking iOS foreground-stay guidance banner, and degrades cleanly to a high-contrast opaque surface under Reduced Transparency.

### Blur Budget Check
- **Zero new `BackdropFilter` layers added:**
  - `PlayerCastDevicePickerSheetWidget`: remains strictly `<= 1` `BackdropFilter` layer (outer `GlassSurfaceLevel.elevated` modal; both `GlassStatusBadgeWidget` and `GlassCompactNoticeStripWidget` have `enableBlur: false`).
  - `PlayerCastAmbientCanvasWidget` + Player HUD: remains strictly `<= 2` active `BackdropFilter` layers (ambient status pill uses existing `GlassSurfaceWidget`; added VPN badge and iOS info strip both use `0` blur).
- Responsive layout honors `OpenfinBreakpoint` and `SafeArea` margins across compact/portrait and medium/expanded landscape viewports with zero custom `MediaQuery` width breakpoint hacks.

### New l10n Keys (EN + FR)

#### 1. `packages/features/feature_settings` (`app_en.arb` & `app_fr.arb`)
| Key | English (`en`) | French (`fr`) |
| :--- | :--- | :--- |
| `flagPlayerFeatureCastVpnRelayTitle` | Cast over WireGuard VPN | Diffusion via VPN WireGuard |
| `flagPlayerFeatureCastVpnRelayDescription` | Relay Jellyfin streams locally to Chromecast and AirPlay receivers while WireGuard VPN mode is active. | Relaie localement les flux Jellyfin vers les récepteurs Chromecast et AirPlay lorsque le mode VPN WireGuard est actif. |
| `errorPlayerCastVpnRelayNoLocalNetwork` | Connect to the same Wi-Fi network as your Cast receiver to cast over WireGuard VPN. | Connectez-vous au même réseau Wi-Fi que votre récepteur Cast pour diffuser via le VPN WireGuard. |
| `errorPlayerCastVpnRelayUnavailable` | VPN Cast relay is not available in this native build. | Le relais Cast VPN n'est pas disponible dans cette version native. |
| `errorPlayerCastVpnRelayStartFailed` | Couldn't start or maintain the local VPN Cast relay. | Impossible de démarrer ou de maintenir le relais Cast VPN local. |
| `errorPlayerCastVpnRelayForegroundServiceFailed` | Couldn't start the Android background relay service for VPN casting. | Impossible de démarrer le service d'arrière-plan Android pour la diffusion via VPN. |

*(The 4 `errorPlayerCastVpnRelay*` keys are also mirrored in `apps/openfin_mobile/lib/src/l10n/app_en.arb` & `app_fr.arb` and resolved in `OpenfinErrorMessageResolver` and `SettingsErrorMessageResolver`.)*

#### 2. `packages/features/feature_player` (`app_en.arb` & `app_fr.arb`)
| Key | English (`en`) | French (`fr`) |
| :--- | :--- | :--- |
| `playerCastVpnRelayBadge` | Relaying via VPN | Relais via VPN |
| `playerCastIosVpnForegroundBanner` | Keep Openfin open in the foreground while casting over VPN so iOS doesn't pause the relay. | Gardez Openfin au premier plan pendant la diffusion via VPN afin qu'iOS n'interrompe pas le relais. |
| `playerNoticeCastUnavailableInVpnMode` *(updated)* | Casting over WireGuard VPN is disabled. Enable Cast over WireGuard VPN in Settings → Modules & Feature Flags to cast in VPN mode. | La diffusion via VPN WireGuard est désactivée. Activez « Diffusion via VPN WireGuard » dans Paramètres → Modules et drapeaux pour diffuser en mode VPN. |
| `playerNoticeCastVpnRelayDisabledResumedLocally` | Cast over WireGuard VPN was disabled. Disconnected Cast session and resumed playback locally. | La diffusion via VPN WireGuard a été désactivée. Session Cast interrompue et lecture reprise en local. |
| `playerNoticeCastDisconnectedForTransportSwitch` | Network transport mode changed. Disconnected Cast session and resumed playback locally. | Mode de transport réseau modifié. Session Cast interrompue et lecture reprise en local. |
| `playerNoticeCastVpnRelayNoLocalNetwork` | Connect to the same Wi-Fi network as your TV or Chromecast to cast while WireGuard VPN is active. | Connectez-vous au même réseau Wi-Fi que votre téléviseur ou Chromecast pour diffuser avec le VPN WireGuard actif. |
| `playerNoticeCastVpnRelayUnavailable` | VPN Cast relay is unavailable in this build. Continuing playback locally. | Le relais Cast VPN est indisponible dans cette version. Lecture maintenue en local. |
| `playerNoticeCastVpnRelayStartFailed` | Local VPN Cast relay was interrupted or couldn't start. Resumed playback locally. | Le relais Cast VPN local a été interrompu ou n'a pas pu démarrer. Lecture reprise en local. |

#### 3. Android Native Strings (`apps/openfin_mobile/android/app/src/main/res/values/strings.xml` & `values-fr/strings.xml`)
| Resource Name | English (`values/strings.xml`) | French (`values-fr/strings.xml`) |
| :--- | :--- | :--- |
| `vpn_cast_notification_channel_name` | VPN Cast Relay | Relais Cast VPN |
| `vpn_cast_notification_channel_description` | Keeps local Chromecast relaying active while WireGuard VPN is connected. | Maintient le relais Chromecast local actif tant que le VPN WireGuard est connecté. |
| `vpn_cast_notification_title` | Casting via VPN | Diffusion via VPN |
| `vpn_cast_notification_body` | Relaying to %1$s | Relais vers %1$s |
| `vpn_cast_notification_action_disconnect` | Disconnect | Déconnecter |

---

## 6. Documentation Plan

### Package READMEs to Update
1. `packages/openfin_core/README.md` — Document `FeatureFlagIds.playerFeatureCastVpnRelay`, `VpnCastRelayService`, `VpnCastForegroundKeeperService`, new models/requests, RFC 1918 IPv4 validator, and `/c/<redacted-cast-token>/` redaction.
2. `packages/openfin_design_system/README.md` — Document `GlassCompactNoticeStripWidget` and the zero-blur VPN badge & info-banner slots on Cast picker / ambient canvas.
3. `packages/openfin_tunnel_wireguard/README.md` — Document `cast_relay.go` embedded LAN Cast relay, C-ABI symbols with `providesSymbol` fallback, `LanIpv4AddressResolver`, and `UserspaceVpnCastRelayService`.
4. `packages/features/feature_player/README.md` — Document `player.feature.cast_vpn_relay`, `PlayerVpnCastRelayUrlRewriter`, `PlayerVpnCastRelayNoticeMapper`, `vpnCastRelayServiceProvider`, `vpnCastForegroundKeeperServiceProvider`, and full VPN Cast relay orchestration.
5. `packages/features/feature_settings/README.md` — Document localized catalog entry for `player.feature.cast_vpn_relay` and VPN Cast relay error keys.
6. `apps/openfin_mobile/README.md` — Document `UserspaceVpnCastRelayService` wiring, scoped `ADR-0005` LAN relay authorization in `MethodChannelPlayerCastService`, Android `OpenfinVpnCastRelayService` (`mediaPlayback`, `WifiLock`, partial `WakeLock`, localized notification + quick Disconnect), and Chromecast IPv4 exposure on Android/iOS.

### Architecture Decision Record
- **`docs/adr/0015-embedded-lan-cast-relay-proxy-for-wireguard-vpn.md`** — Records context, Go `openfin_wg_netstack` LAN relay architecture, Hybrid IP Pinning + 256-bit constant-time token + active-media-only allowlist security invariants, Android Foreground Service (`mediaPlayback`) + lock lifecycle, iOS foreground constraint UX, and narrowly scoped governed exceptions to `ADR-0005` and `ADR-0013`.

### Complex Logic Requiring Detailed Inline Comments (`///` + `// WHY:`)
1. `cast_relay.go`: Step-by-step 9-gate request security pipeline (Hybrid IP pinning → method check → constant-time 256-bit token → CORS `OPTIONS` → traversal rejection → atomic active-media allowlist → `netstack` execution → anti-SSRF `3xx` & HLS `.m3u8` allowlist verification → pooled `io.CopyBuffer` streaming).
2. `UserspaceVpnCastRelayService`: Why tunnel telemetry drop and LAN IPv4 interface change immediately revoke the session token and emit `null`, while non-destructive keepalive events with an unchanged LAN IPv4 preserve the active Cast session.
3. `PlayerVpnCastRelayUrlRewriter`: Why HLS directory prefixes require `>= 2` non-empty path segments (preventing broad `/Videos/` or `/` exposure) and preserve reverse-proxy subpaths cleanly.
4. `PlayerSessionNotifier`: Bidirectional `VPN ↔ Web` transport switch teardown, atomic allowlist swap on episode/quality/version/audio switches, iOS Control Center AirPlay activation guard, and background notification disconnect restoring local playback paused (`autoPlay: false`).
5. `MethodChannelPlayerCastService.loadMedia`: Explaining the exact governed `ADR-0005` / `ADR-0015` exception (`isAuthorizedLanRelayUrl`) and why arbitrary RFC 1918 `http://` URLs remain blocked.
6. `OpenfinVpnCastRelayService.kt`: Explaining Android 14+ `mediaPlayback` foreground service compliance, API-level `WifiLock` mode selection (`WIFI_MODE_FULL_LOW_LATENCY` vs `WIFI_MODE_FULL_HIGH_PERF`), and guaranteed lock cleanup in all exit paths.

---

## 7. Targeted Test Plan

All tests strictly follow `<tested_class>_test.dart`, `<TestedClassName>Test` root groups, concise `<method>_[<case>_]<expectedResult>` test names, and mandatory `// Context:` + `// Expected result:` comments.

### Native Go Tests (`packages/openfin_tunnel_wireguard/native/openfin_wg_netstack/`)
- **`cast_relay_test.go`** *(executed via `go test ./...` when Go is available)*:
  - Strict RFC 1918 bind rejection (`0.0.0.0`, `127.0.0.1`, public IPv4 rejected).
  - Constant-time 256-bit token check (missing/wrong token → `403 Forbidden`, zero upstream dial).
  - Hybrid source IP pinning (non-RFC 1918 rejected `403`; mismatched pinned Chromecast IPv4 rejected `403`; unpinned RFC 1918 fallback succeeds for AirPlay).
  - Active-media-only allowlist (Direct Play `Range` `206`, HLS `.m3u8` rewrite + `.ts`/`.m4s` segment under scoped prefix, external `.vtt` subtitle, active artwork all `200`/`206` with CORS headers; `OPTIONS` returns `204` with CORS; `/Users`, `/Sessions`, `/System`, `/seerr/...`, traversal `..`/`%2e%2e`/`//`, and `POST`/`DELETE` return `403`/`405`).
  - Atomic allowlist swap (new item allowed, prior item immediately `403`).
  - Anti-SSRF `3xx` cross-origin redirect and out-of-allowlist redirect → `403`; cross-origin HLS `.m3u8` URI → `403`.
  - Token redaction (`redactCapabilityTokens` redacts `/c/<64-hex>/` → `/c/<redacted-cast-token>/`).

### Unit Tests (Dart / Flutter)
1. **`packages/openfin_core/test/domain/models/network/ip_cidr_validator_test.dart`** *(modified)*:
   - `isRfc1918Ipv4Address_rfc1918Ranges_returnsTrue`
   - `isRfc1918Ipv4Address_publicLoopbackCgnatIpv6_returnsFalse`
2. **`packages/openfin_core/test/domain/models/credentials/openfin_server_url_validator_test.dart`** *(modified)*:
   - `redactCastRelayToken_validToken_redactsToPlaceholder`
   - `redactCapabilityTokens_loopbackAndCastTokens_redactsBoth`
   - `isVerifiedLanCastRelayUrl_matchingActiveSession_returnsTrue`
   - `isVerifiedLanCastRelayUrl_wrongTokenPortHostOrTraversal_returnsFalse`
3. **`packages/openfin_core/test/domain/models/network/vpn_cast_relay_session_test.dart`** *(created)*:
   - `toString_masksCastRelayToken`
4. **`packages/openfin_core/test/data/services/feature_flags/persistent_feature_flag_service_test.dart`** *(modified)*:
   - `setFeatureFlag_parentCastOrVpnDisabled_cascadesCastVpnRelayOff`
5. **`packages/openfin_tunnel_wireguard/test/data/services/userspace_vpn_cast_relay_service_test.dart`** *(created)*:
   - `startRelay_connectedTunnelAndLanIp_startsNativeRelayAndAuthorizesUrls`
   - `startRelay_noPrivateLanIp_returnsNoLocalNetworkFailure`
   - `startRelay_legacyNativeBinaryWithoutSymbols_returnsUnavailableFailure`
   - `startRelay_tunnelNotConnected_returnsWireguardNotConnectedFailure`
   - `updateAllowlist_activeRelay_swapsAllowlistAtomically`
   - `stopRelay_activeRelay_revokesAuthorizationImmediately`
   - `telemetryStream_tunnelDropsMidCast_stopsRelayAndEmitsNull`
   - `connectivityChanges_lanIpChangesMidCast_stopsStaleRelay`
   - `connectivityChanges_lanIpUnchanged_preservesActiveRelay`
6. **`packages/openfin_tunnel_wireguard/test/data/ffi/ffi_wireguard_native_engine_test.dart`** *(modified)*:
   - `startCastRelay_unavailableLibrary_returnsUnavailableError`
7. **`packages/features/feature_player/test/domain/player_vpn_cast_relay_url_rewriter_test.dart`** *(created)*:
   - `extractAllowlist_directPlayWithSubtitlesAndArtwork_extractsExactPathsOnly`
   - `extractAllowlist_hlsTranscodeWithReverseProxySubpath_extractsScopedDirectoryPrefix`
   - `rewriteLoadRequest_loopbackUrls_rewritesToLanRelayPreservingQuery`
   - `rewriteLoadRequest_nonLoopbackUrl_returnsNull`
8. **`packages/features/feature_player/test/domain/player_cast_artwork_url_builder_test.dart`** *(modified)*:
   - `buildArtworkUrl_verifiedLoopbackBridgeUrl_buildsLoopbackArtworkUrl`
9. **`packages/features/feature_player/test/presentation/providers/player_session_notifier_test.dart`** *(modified)*:
   - `openCastPicker_vpnModeRelayEnabled_opensPickerAndScans`
   - `openCastPicker_vpnModeRelayDisabled_blocksPickerAndShowsNotice`
   - `connectCastDevice_vpnMode_startsRelayRewritesUrlsAndStartsForegroundKeeper`
   - `playNextEpisodeNow_vpnCastActive_updatesRelayAllowlistAtomically`
   - `disconnectCastSession_vpnCastActive_stopsRelayAndForegroundKeeperAndResumesLocally`
   - `notificationDisconnect_whileBackgrounded_stopsRelayAndResumesPaused`
   - `featureFlagsChanged_vpnToWebMidCast_disconnectsCastStopsRelayAndShowsNotice`
   - `featureFlagsChanged_webToVpnMidCast_disconnectsCastAndShowsNotice`
   - `featureFlagsChanged_castVpnRelayDisabledMidCast_disconnectsStopsRelayAndResumesLocally`
   - `castSessionStream_iosControlCenterAirPlayInVpnMode_startsRelayWhenEnabled`
   - `castSessionStream_iosControlCenterAirPlayInVpnModeDisabled_disconnectsWithoutRelay`
   - `connectCastDevice_vpnNoLocalNetwork_keepsLocalPlaybackAndShowsNotice`
   - `connectCastDevice_vpnCast401Unauthorized_tearsDownRelayAndShowsSessionExpired`
   - `connectCastDevice_vpnCast403Forbidden_tearsDownRelayAndShowsTranscodingNotice`
   - `relaySessionStream_droppedMidCast_disconnectsCastStopsForegroundAndResumesLocally`
10. **`apps/openfin_mobile/test/data/method_channel_player_cast_service_test.dart`** *(modified)*:
    - `loadMedia_authorizedActiveLanRelayUrl_dispatchesToNativeChannel`
    - `loadMedia_unauthorizedPrivateLanHttpUrl_returnsInsecureHttpUrlRejected`
    - `loadMedia_unauthorizedHttpSubtitleOrArtworkUrl_returnsInsecureHttpUrlRejected`
    - `sessionStateEvent_withIpAddress_populatesConnectedDeviceIpAddress`
11. **`apps/openfin_mobile/test/data/method_channel_vpn_cast_foreground_keeper_service_test.dart`** *(created)*:
    - `startForegroundRelay_invokesNativeChannelAndStreamsNotificationDisconnect`
    - `constructor_beforeStart_defersEventChannelAttachmentLazily`

### Widget Tests
1. **`packages/openfin_design_system/test/components/feedback/glass_compact_notice_strip_widget_test.dart`** *(created)*:
   - `build_rendersMessageWithZeroBackdropFilter`
   - `build_reducedTransparencyMode_rendersOpaqueWithoutBlur`
2. **`packages/openfin_design_system/test/components/player/player_cast_device_picker_sheet_widget_test.dart`** *(modified)*:
   - `build_withVpnBadgeAndInfoBanner_rendersBothWithinBlurBudget`
3. **`packages/openfin_design_system/test/components/player/player_cast_ambient_canvas_widget_test.dart`** *(created or modified)*:
   - `build_withVpnBadgeAndInfoBanner_rendersBothWithinBlurBudget`
4. **`packages/features/feature_player/test/presentation/pages/player_page_test.dart`** *(modified)*:
   - `build_iosVpnCastMode_showsVpnBadgeAndIosForegroundBanner`
   - `build_androidOrWebCastMode_hidesIosForegroundBanner`
5. **`packages/features/feature_settings/test/presentation/widgets/modules/settings_modules_detail_view_test.dart`** *(modified)*:
   - `build_displaysCastVpnRelayFlagInEnAndFrAndHotTogglesLive`

---

## 8. Execution Order

1. **Step 1 — `openfin_core` Contracts & Validation**:
   - Add `FeatureFlagIds.playerFeatureCastVpnRelay`, 4 error codes & localization keys, `IpCidrValidator.isRfc1918Ipv4*`, `OpenfinServerUrlValidator` LAN relay verification & `/c/` token redaction, `OpenfinError`/`WireguardTunnelTelemetry` redaction, `CastDeviceDescriptor.ipAddress`, `CastSessionState.wasDisconnectedFromNotification`, `VpnCastRelayAllowlist`, `VpnCastRelaySession`, all 6 `BaseRequest` subclasses, `VpnCastRelayService` (+ `UnsupportedVpnCastRelayService`), `VpnCastForegroundKeeperService` (+ `NoopVpnCastForegroundKeeperService`), and barrel exports.
2. **Step 2 — `openfin_design_system` Primitives**:
   - Extract `GlassCompactNoticeStripWidget` (0 blur, Reduced Transparency safe), extend `PlayerCastDevicePickerSheetWidget` and `PlayerCastAmbientCanvasWidget` with optional `vpnRelayBadgeLabel` & `infoBannerMessage`, and export via barrel.
3. **Step 3 — `openfin_tunnel_wireguard` Go Data-Plane & Dart Service**:
   - Implement `native/openfin_wg_netstack/cast_relay.go`, `cast_relay_test.go`, `main.go` C-ABI exports, and `bridge.go` `/c/` token redaction.
   - Implement `WireguardCastRelayStartSnapshot`, `LanIpv4AddressResolver`, `PlatformLanIpv4AddressResolver`, optional `providesSymbol` bindings in `FfiWireguardNativeBindings`, control-isolate commands in `FfiWireguardControlIsolate`, `WireguardNativeEngine` / `FfiWireguardNativeEngine`, `UserspaceVpnCastRelayService`, and barrel exports.
4. **Step 4 — `feature_player` & `feature_settings` Implementation + EN/FR Localization**:
   - Register `player.feature.cast_vpn_relay` in `PlayerModuleManifest`, update `PlayerCastArtworkUrlBuilder`, create `PlayerVpnCastRelayUrlRewriter`, `PlayerVpnCastRelayNoticeMapper`, `vpnCastRelayServiceProvider`, `vpnCastForegroundKeeperServiceProvider`, update `PlayerSessionNotifier`, `PlayerSessionViewState`, `PlayerHudContractMapper`, `PlayerPage`, and update EN + FR ARB files (and regenerate localizations) in `feature_player` and `feature_settings`.
5. **Step 5 — `apps/openfin_mobile` Composition Root & Android/iOS Native Bridges**:
   - Implement Android `OpenfinVpnCastRelayService.kt`, `OpenfinVpnCastForegroundBridge.kt`, `AndroidManifest.xml`, `MainActivity.kt`, `values/strings.xml`, `values-fr/strings.xml`, and IPv4 exposure in `OpenfinCastBridge.kt` & `OpenfinCastBridge.swift`.
   - Implement `MethodChannelVpnCastForegroundKeeperService`, update `MethodChannelPlayerCastService` (scoped `ADR-0005` relay validator + `ipAddress` parsing + redaction), wire everything in `OpenfinMobileBootstrap`, and update mobile EN + FR error localizations.
6. **Step 6 — ADR & Package README Documentation**:
   - Author `docs/adr/0015-embedded-lan-cast-relay-proxy-for-wireguard-vpn.md` and update all 6 touched package `README.md` files.
7. **Step 7 — Targeted Tests & Full Quality Gate**:
   - Add/update all Go, Dart unit, and Flutter widget tests, then verify `dart format --output=none --set-exit-if-changed .`, `melos run analyze`, `melos run test`, `melos run verify:boundaries`, and `go test ./...` (when Go toolchain is present).

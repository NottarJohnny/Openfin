# ADR-0015: Embedded LAN Cast Relay Proxy for WireGuard VPN

- **Status:** Accepted
- **Date:** 2026-12-20
- **Linked Issue:** `#55`
- **Related ADRs:** `ADR-0003`, `ADR-0005`, `ADR-0011`, `ADR-0013`, `ADR-0014`

---

## Context

Under `ADR-0013` and `ADR-0014`, Openfin connects to self-hosted Jellyfin and Seerr servers exclusively through an isolated userspace WireGuard tunnel (`wireguard-go` + `gVisor netstack`) exposed locally via a hardened `127.0.0.1:<ephemeral_port>/t/<256-bit-hex>/<slot>` capability bridge. This eliminates exposed public router ports while keeping all server traffic encrypted inside WireGuard.

However, local-network receivers (**Chromecast** and **Apple AirPlay**, introduced in `ADR-0011`) run on separate LAN devices and cannot dial Openfin's device-local `127.0.0.1` loopback bridge or private WireGuard tunnel addresses (`10.8.0.0/24`, etc.). Previously, casting was blocked whenever `VPN (WireGuard)` transport mode was active.

We need a secure, high-throughput, zero-public-port mechanism allowing Chromecast and AirPlay receivers to stream active Jellyfin media (Direct Play MP4/WebM with HTTP `Range` seeking, transcoded HLS `.m3u8` playlists + segments, external WebVTT subtitles, and active artwork) while upholding `ADR-0005` (no arbitrary cleartext HTTP), `ADR-0013` (fail-closed WireGuard confinement), and `ADR-0014` (zero per-chunk FFI overhead and zero idle footprint).

---

## Decision

### 1. Embedded Go LAN Cast Relay Inside `openfin_wg_netstack`
We embed a session-scoped HTTP LAN Cast Relay (`lanCastRelay` in `packages/openfin_tunnel_wireguard/native/openfin_wg_netstack/cast_relay.go`) directly inside the existing Go WireGuard data-plane, exposed over three optional C-ABI symbols (`openfin_wg_start_cast_relay`, `openfin_wg_update_cast_relay_allowlist`, `openfin_wg_stop_cast_relay`, resolved lazily via `DynamicLibrary.providesSymbol` for backward compatibility with older prebuilt binaries):

- **Zero Per-Chunk Dart↔Go FFI Overhead (`ADR-0014`):** All steady-state receiver HTTP traffic streams strictly inside Go (`gVisor netstack` → pooled `128 KiB` `sync.Pool` `io.CopyBuffer` → LAN TCP socket) with `r.Context()` cancellation on receiver seeks/disconnects and bounded `<= 8 MiB` in-memory HLS `.m3u8` rewriting.
- **Zero Idle Footprint:** The LAN TCP listener is created **strictly** while a VPN Cast session is active and torn down immediately on disconnect, transport switch (`VPN ↔ Web`), feature-flag disablement, WireGuard tunnel drop, Wi-Fi LAN IPv4 change, error, or player close.

### 2. Defense-in-Depth Security Model (9-Gate Request Pipeline)
1. **Strict RFC 1918 Bind Validation:** Binds exclusively to the host's active private RFC 1918 Wi-Fi/LAN IPv4 address (`10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`) on an OS-assigned ephemeral port (`tcp4`, `<lan-ipv4>:0`) — never `0.0.0.0`, loopback, cellular, CGNAT, or public interfaces.
2. **Hybrid Receiver IPv4 Pinning:** Always requires incoming client sockets to originate from RFC 1918 IPv4. Whenever the native Cast SDK exposes the connected Chromecast receiver's IPv4 address (`CastDevice.inetAddress` on Android, `GCKDevice.networkAddress` on iOS), the relay additionally pins access strictly to that exact IPv4 (`403 Forbidden` on mismatch). When receiver IPv4 is unavailable (Apple AirPlay), falls back cleanly to RFC 1918 + 256-bit constant-time token + active-media allowlist.
3. **Read-Only Method Gate:** Permits strictly `GET`, `HEAD`, and `OPTIONS` (Chromecast CORS preflight); rejects mutating methods (`POST`, `PUT`, `PATCH`, `DELETE`) with `405 Method Not Allowed`.
4. **256-Bit CSPRNG Constant-Time Capability Token:** Each relay session generates a fresh in-memory 32-byte (`64`-hex) token mounted at `/c/<64-hex-token>/...`, verified with `subtle.ConstantTimeCompare` prior to CORS or upstream dialing and revoked immediately on teardown.
5. **Active-Media-Only Atomic Allowlist:** Stored in `atomic.Pointer[castRelayAllowlistSnapshot]` for lock-free reads. Authorizes **strictly** the active item's exact paths (Direct Play stream, active `.m3u8`, active `.vtt` subtitles, active artwork) plus tightly scoped HLS directory prefixes (`>= 2` non-empty path segments, never `/` or `/Videos/`) restricted to `.m3u8`, `.ts`, `.m4s`, `.mp4`, `.aac`, `.vtt`, `.key`. Rejects all general Jellyfin APIs (`/Users`, `/Sessions`, `/System`, `/Plugins`, `/Library`), Seerr paths, traversal (`..`, `%2e`, `%2f`, `%5c`, `//`, `\`, `\x00`), and previously active items' paths (`403 Forbidden`). Switching episodes, quality, versions, or audio atomically swaps the allowlist and immediately invalidates prior item paths.
6. **Anti-SSRF `3xx` & HLS URI Verification:** Blocks cross-origin `3xx` redirects, out-of-allowlist same-origin redirects, and cross-origin or out-of-allowlist HLS `.m3u8` URIs (`403 Forbidden`).
7. **Mandatory Token Redaction:** All Go and Dart errors, logs, `toString()` methods, and Settings Diagnostics redact `/c/<64-hex>/` as `/c/<redacted-cast-token>/` via `OpenfinServerUrlValidator.redactCapabilityTokens` and Go's `redactCapabilityTokens`.

### 3. Narrowly Scoped Exceptions to `ADR-0005` & `ADR-0013`
- **Scoped `ADR-0005` Exception:** Local Cast receivers cannot trust self-signed LAN certificates. `MethodChannelPlayerCastService.loadMedia` retains strict `https://` enforcement for all external/Web URLs and permits cleartext `http://` **solely** when `VpnCastRelayService.isAuthorizedActiveRelayUrl` verifies that the URL (`mediaUrl`, every `subtitleTracks[i].url`, and `artworkUrl`) matches Openfin's own currently active RFC 1918 LAN relay host, ephemeral port, and `/c/<64-hex-token>/` prefix with zero traversal. Arbitrary cleartext `http://` URLs (including arbitrary RFC 1918 IPs or revoked tokens) continue failing with `OPENFIN_INSECURE_HTTP_URL_REJECTED`.
- **Scoped `ADR-0013` Exception:** Outbound Android and iOS app transport security remains unchanged (`AndroidManifest.xml` / `network_security_config.xml` keep global `cleartextTrafficPermitted="false"` with only `127.0.0.1` loopback; iOS ATS keeps `NSAllowsArbitraryLoads = false` + `NSAllowsLocalNetworking = true`). The LAN relay acts strictly as an inbound server listener on the local Wi-Fi interface forwarding allowlisted media into `gVisor netstack`.

### 4. Platform Background Lifecycle & Feature Flag Governance
- **Feature Flag:** Registered under `ModuleIds.player` as `FeatureFlagIds.playerFeatureCastVpnRelay` (`'player.feature.cast_vpn_relay'`, `permanent`, default `true`, `dependsOnFlags: [player.feature.cast, capability.vpn.wireguard.enabled]`). Hot-toggling OFF live or switching transport (`VPN ↔ Web`) immediately disconnects Cast, tears down the relay, stops the Android Foreground Service, releases locks, and resumes local playback at `T_remote`.
- **Android Foreground Service:** `OpenfinVpnCastRelayService` (`foregroundServiceType="mediaPlayback"`) runs strictly during active VPN Cast relaying, displays a localized ongoing notification (`values/strings.xml` + `values-fr/strings.xml`, `"Casting via VPN"` / `"Diffusion via VPN"` + quick **Disconnect** action), and holds non-reference-counted `WifiLock` (`WIFI_MODE_FULL_LOW_LATENCY` on API 29+, `WIFI_MODE_FULL_HIGH_PERF` on API 24–28) + partial `WakeLock`, unconditionally released in every exit path. Tapping **Disconnect** while backgrounded restores local playback **paused** at `T_remote`.
- **iOS Foreground Constraint UX:** Displays a non-blocking, zero-blur `GlassCompactNoticeStripWidget` (`0` added `BackdropFilter` layers) in `PlayerCastDevicePickerSheetWidget` and `PlayerCastAmbientCanvasWidget` advising the user to keep Openfin in the foreground while relaying over VPN.

---

## Consequences

### Positive
- Self-hosted Jellyfin users can cast movies and episodes (Direct Play, HLS, external WebVTT, artwork, full HUD controls) to Chromecast and AirPlay over WireGuard VPN with **zero exposed public ports**.
- Steady-state streaming maintains `0` Dart↔Go FFI calls/sec, `<= 2` active `BackdropFilter` layers, and `0` idle sockets/services/locks when not casting in VPN mode.
- Strict RFC 1918 bind, Hybrid Receiver IPv4 Pinning, 256-bit constant-time tokens, and atomic active-media-only allowlisting prevent unauthorized LAN probing or API/SSRF pivoting.

### Trade-offs & Limitations
- On iOS, backgrounded apps cannot sustain arbitrary inbound HTTP servers indefinitely; Openfin communicates this clearly upfront via a non-blocking localized Glass banner and recovers cleanly to local playback if suspended.
- LAN Wi-Fi AP Client Isolation (which blocks peer-to-peer Wi-Fi traffic between phone and TV) prevents the receiver from reaching the phone's LAN relay; Openfin detects load failure, tears down the relay, and rolls back cleanly to local playback.
- Existing prebuilt native `openfin_wg_netstack` binaries must be rebuilt with `tool/build_wireguard_native.{ps1,sh}` to enable the three new C-ABI symbols; older binaries fail closed cleanly with `OPENFIN_PLAYER_CAST_VPN_RELAY_UNAVAILABLE`.

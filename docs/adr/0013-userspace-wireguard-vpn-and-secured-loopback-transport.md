# ADR-0013 — Isolated Userspace WireGuard VPN Tunnel & Hardened Loopback Capability Transport

- **Status:** Accepted
- **Date:** 2026-12-16
- **Issue:** [#51 — Add isolated WireGuard VPN client and selectable Web vs VPN transport](https://github.com/NottarJohnny/Openfin/issues/51)

---

## Context

Under `ADR-0001`, `ADR-0005`, and `ADR-0006`, Openfin communicates directly with self-hosted Jellyfin and Seerr servers over mandatory public-CA `https://` endpoints. Many self-hosters prefer exposing **zero public HTTP/HTTPS ports** on their home router or VPS, instead placing Jellyfin and Seerr exclusively behind a standard WireGuard peer (`wg-quick`, `wg-easy`, `PiVPN`, `OPNsense`, `pfSense`, `UniFi`, `MikroTik`, etc.).

Integrating WireGuard directly inside Openfin must solve five architectural constraints simultaneously:

1. **Zero OS-Wide VPN Friction or Root/Entitlement Barriers:** Registering a kernel or OS-wide tunnel interface requires an interactive `Android VpnService` consent prompt (conflicting with any other VPN app on the phone), Apple's restricted `NEPacketTunnelProvider` Network Extension entitlement on iOS/macOS, and Administrator privileges plus a Wintun driver on Windows — while inadvertently affecting non-Openfin device apps.
2. **Zero Package Coupling:** Connectors (`openfin_connector_jellyfin`, `openfin_connector_seerr`), `openfin_player`, and all `feature_*` packages must remain 100% unaware of WireGuard, Go/FFI binaries, or `gVisor netstack`.
3. **Vault-Only Secret Storage & True Cryptographic Handshake Verification:** WireGuard `PrivateKey` and `PresharedKey` secrets must never touch plaintext `.conf` files on disk or `LocalKeyValueStore`. Moreover, UDP is connectionless: opening a local UDP socket and bringing up a virtual interface succeeds immediately even when keys are wrong or the peer is offline, so `Connected` must never be reported until a real `Noise_IKpsk2` handshake succeeds.
4. **Full Stack Coverage (`Dio` + Flutter `ImageProvider` + `libmpv` Media Engine):** While `Dio` supports custom Dart HTTP adapters, Flutter's `NetworkImage` and `openfin_player`'s native C/C++ `media_kit` (`libmpv` / `FFmpeg`) video engine open sockets directly in native code outside Dart HTTP interceptors, performing multi-gigabyte HTTP `Range` seeks and relative HLS `.m3u8` segment fetches.
5. **Pre-Frame-1 Fail-Closed Guarantee & DNS Leak Prevention:** If a user selects `VPN (WireGuard)` mode, cold-starting Openfin must arm the VPN gate **before Frame 1** and before `restoreSession()` executes so zero packets or private hostname DNS queries ever leak onto public/ISP networks.

---

## Decision

1. **Isolated Userspace `wireguard-go` + `gVisor netstack` Engine (`packages/openfin_tunnel_wireguard`):**
   - Introduce `packages/openfin_tunnel_wireguard`, a pure-Dart package depending strictly on `openfin_core`, `ffi`, and `meta`.
   - Embed official `golang.zx2c4.com/wireguard` (`wireguard-go`) paired with `gvisor.dev/gvisor` (`netstack`) compiled as a C-ABI shared/static library (`native/openfin_wg_netstack`, built via `tool/build_wireguard_native.ps1` and `tool/build_wireguard_native.sh`) and bridged into Dart via `WireguardNativeEngine` / `FfiWireguardNativeEngine`.
   - Because all IP/TCP/UDP/DNS packet framing runs strictly in Openfin's application userspace over a standard outbound UDP socket to `[Peer] Endpoint`, Openfin requires zero `Android VpnService`, zero Apple `NEPacketTunnelProvider` entitlement, zero Windows Administrator/Wintun driver, and zero routing interference with other apps.
   - When prebuilt native binaries are absent on an unbuilt developer host or CI runner, `FfiWireguardNativeEngine` catches `DynamicLibrary` load failures cleanly without crashing and returns a typed `OpenfinErrorCodes.wireguardNativeEngineUnavailable` result while keeping the VPN gate fail-closed.

2. **Vault-Only Secret Persistence, RFC 7748 Key Validation & `Noise_IKpsk2` Handshake Verification:**
   - Store `WireguardTunnelProfile` (`PrivateKey`, optional `PresharedKey`, `[Interface]`, `[Peer]`) exclusively in `SecureKeyValueStore` (`openfin.secure.wireguard_profile.v1`) via `EncryptedWireguardProfileVaultService`.
   - Derive the client's 32-byte Curve25519 public key in pure Dart (`Curve25519PublicKeyDeriver`, RFC 7748 `X25519`) to reject configurations where `[Peer] PublicKey` mistakenly equals the client's key.
   - Configure `wireguard-go` strictly in memory via hex-encoded UAPI (`IpcSet`), wiping temporary file-picker caches and paste buffers immediately and redacting `PrivateKey` and `PresharedKey` as `<redacted>` in `toString()` and diagnostics.
   - Require `UserspaceWireguardTunnelService` and `openfin_wg_netstack` to verify an actual `Noise_IKpsk2` handshake (`last_handshake_time_sec > 0` via UAPI `IpcGet`) within a bounded timeout before transitioning from `Connecting` to `Connected`; otherwise fail closed to `Handshake Failed` (`OPENFIN_WIREGUARD_HANDSHAKE_TIMEOUT`).

3. **Tunnel-Internal DNS Isolation & Dual Per-Mode Server URLs:**
   - Inside `openfin_wg_netstack`, custom `net.Resolver` dials configured `[Interface] DNS` servers exclusively through `tnet.DialContext` inside the encrypted WireGuard tunnel so internal VPN/LAN hostnames never leak to ISP or OS DNS resolvers.
   - Extend `JellyfinSessionCredentials` and `SeerrSessionCredentials` non-destructively with `vpnServerUrl` (`String?`) and `useSameUrlForVpn` (`bool`, default `true`), maintaining 100% backward compatibility with saved v1 JSON credentials.
   - Enforce strict public-CA `https://` in `Web` mode; inside `VPN` mode (routed exclusively through `netstack`), allow `https://` as well as private-tunnel `http://` strictly toward RFC 1918 (`10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`), CGNAT (`100.64.0.0/10`), IPv6 ULA (`fc00::/7`), non-wildcard profile `AllowedIPs`, or private hostnames resolved via `[Interface] DNS`.

4. **Pre-Frame-1 Fail-Closed Gate & Hardened `127.0.0.1` Loopback Capability Bridge (Governed Exception to `ADR-0005`):**
   - Hydrate `NetworkTransportMode` (`web` | `vpn`) prior to `runApp` in `LocalStartupPreferencesHydrationService` (`StartupPreferencesSnapshot`). If `LocalKeyValueStore` is corrupted while a WireGuard profile exists in `SecureKeyValueStore`, `PersistentNetworkTransportPreferencesService` fails closed to `NetworkTransportMode.vpn`.
   - While connected in `VPN` mode, `LoopbackCapabilityBridgeServer` binds exclusively to IPv4 loopback `127.0.0.1` on an OS-assigned ephemeral port (`port: 0`) and exposes capability-prefixed wire base URLs:
     `http://127.0.0.1:<port>/t/<64-char-256-bit-CSPRNG-hex-token>/<jellyfin|seerr>[/<subpath>]`
   - Placing the 256-bit session capability token in the URL path prefix enables `Dio`, Flutter `ImageProvider`, and native `libmpv` (including HTTP `Range` seeks and relative HLS requests) to authenticate uniformly without global `HttpOverrides`, while `MediaKitPlayerEngine` and core validators redact `/t/<64-hex>/` as `/t/<redacted-bridge-token>/` in logs.
   - Every loopback request enforces: (a) constant-time 256-bit token verification (`ConstantTimeTokenComparator`), (b) a strict registered-origin allowlist (`LoopbackOriginTarget` for active `jellyfin` and `seerr` VPN `scheme://host:port` origins only), (c) cross-origin `3xx` redirect blocking (`403 Forbidden`) to prevent SSRF/LAN scanning, (d) chunked `Stream<List<int>>` HTTP `Range` forwarding, and (e) HLS `.m3u8` URI rewriting (`HlsPlaylistLoopbackRewriter`).
   - Scope OS transport policies narrowly to loopback: Android `network_security_config.xml` keeps `<base-config cleartextTrafficPermitted="false" />` globally while whitelisting solely `<domain includeSubdomains="false">127.0.0.1</domain>`, and iOS `Info.plist` sets `NSAllowsArbitraryLoads = false` with `NSAllowsLocalNetworking = true`.
   - External LAN video casting (`Chromecast` / `AirPlay`, `ADR-0011`) never receives `127.0.0.1` or private tunnel URLs: tapping Cast in `VPN` mode displays a localized Glass explanation notice, and switching `Web → VPN` mid-Cast cleanly disconnects the remote Cast session and resumes local playback at the remote timestamp.

---

## Consequences

- **Positive:**
  - Users can self-host Jellyfin and Seerr with zero exposed public router ports while connecting from any standard WireGuard server without OS VPN permission prompts, Apple Network Extension entitlements, or Windows kernel drivers.
  - 100% of server-bound traffic (`Dio` APIs, self-hosted Jellyfin/Seerr artwork, and `libmpv` Direct Play, HLS `.m3u8`, external subtitles, local trailers, and `Range` seeks) transits the encrypted WireGuard tunnel with fail-closed startup protection and zero cross-package coupling.
  - Existing v1 Jellyfin and Seerr credentials upgrade seamlessly without re-authentication, and switching `Web ↔ VPN` or hot-toggling `capability.vpn.wireguard.enabled` is completely non-destructive.
- **Trade-offs:**
  - Full production WireGuard UDP tunneling requires compiling `native/openfin_wg_netstack` with a Go toolchain for each target ABI via `tool/build_wireguard_native.*` during native release packaging (while pure-Dart unit/widget tests and loopback socket tests run deterministically everywhere via `WireguardNativeEngine`).
  - Browser-only `openfin_web` builds cannot open raw WireGuard UDP sockets (`capability.vpn.wireguard.enabled` defaults to `false` on Web), and LAN Chromecast/AirPlay receivers cannot play device-local `127.0.0.1` WireGuard streams while VPN mode is active.

# `openfin_tunnel_wireguard`

Isolated pure-Dart userspace WireGuard tunnel adapter (`wireguard-go` + `gVisor netstack` via Dart FFI) and hardened `127.0.0.1` loopback capability bridge implementing `openfin_core`'s `WireguardTunnelService` (`ADR-0013`).

## Responsibility
- Parses and validates standard `wg-quick` `.conf` and QR payloads in memory (`WireguardQuickConfigParser`), safely ignoring host-only `PostUp`/`PostDown`/`PreUp`/`PreDown`/`SaveConfig`/`Table` hooks without shell execution, builds hex-encoded in-memory WireGuard UAPI configurations (`WireguardUapiConfigBuilder`, defaulting omitted `PersistentKeepalive` to `25s`), and resolves multi-candidate IPv4-first + IPv6 DDNS peer endpoints (`WireguardEndpointResolver`).
- Bridges Dart to the embedded userspace Go `wireguard-go` + `gVisor netstack` C-ABI engine (`native/openfin_wg_netstack`, split into `main.go`, `transport.go`, `bridge.go`, `hls_rewriter.go`, `bridge_test.go`, compiled via `tool/build_wireguard_native.ps1` and `tool/build_wireguard_native.sh`) through `WireguardNativeEngine`, `FfiWireguardNativeEngine`, `FfiWireguardLibraryCache`, and `FfiWireguardControlIsolate`. Verifies a real cryptographic `Noise_IKpsk2` peer handshake (`lastHandshakeEpochSeconds > 0`), supports non-destructive roaming UDP socket rebinding (`notifyNetworkChanged` / `openfin_wg_network_changed`), and performs family-aware multi-DNS and multi-IP dialing inside `netstack`.
- Hosts the hardened `127.0.0.1:<ephemeral_port>` loopback capability bridge natively inside Go (`openfin_wg_start_with_bridge` + `openfin_wg_update_origins`) with zero per-chunk Dart FFI overhead—and falls back seamlessly to Dart's `LoopbackCapabilityBridgeServer` when loading legacy prebuilt binaries—enforcing constant-time 256-bit CSPRNG session token verification (`ConstantTimeTokenComparator`), a strict registered-origin allowlist (`LoopbackOriginTarget`) with cross-origin `3xx` redirect blocking, zero-full-RAM-buffering HTTP `Range` streaming, and HLS `.m3u8` URI rewriting (`HlsPlaylistLoopbackRewriter`).

## Public API Surface
Exported exclusively through `package:openfin_tunnel_wireguard/openfin_tunnel_wireguard.dart`:
- **Domain**: `LoopbackOriginTarget`, `WireguardEngineStatsSnapshot`, `WireguardHttpProxyRequest`, `WireguardHttpProxyResponse`, `WireguardNativeEngine`.
- **Data / Services**: `UserspaceWireguardTunnelService`, `FfiWireguardNativeEngine`, `WireguardQuickConfigParser`, `WireguardUapiConfigBuilder`, `ConstantTimeTokenComparator`, `HlsPlaylistLoopbackRewriter`, `LoopbackCapabilityBridgeServer`.

## Allowed Dependencies & Invariants
- **Allowed internal Openfin dependencies**: `openfin_core` only.
- **Strict isolation**: Zero Flutter UI imports, zero `feature_*` dependencies, and zero imports from `openfin_connector_jellyfin`, `openfin_connector_seerr`, or `openfin_player` (`melos run verify:boundaries`).

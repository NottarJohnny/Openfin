# `openfin_tunnel_wireguard`

Isolated pure-Dart userspace WireGuard tunnel adapter (`wireguard-go` + `gVisor netstack` via Dart FFI) and hardened `127.0.0.1` loopback capability bridge implementing `openfin_core`'s `WireguardTunnelService` (`ADR-0013`).

## Responsibility
- Parses and validates standard `wg-quick` `.conf` and QR payloads in memory (`WireguardQuickConfigParser`), safely ignoring host-only `PostUp`/`PostDown`/`PreUp`/`PreDown`/`SaveConfig`/`Table` hooks without shell execution, and builds hex-encoded in-memory WireGuard UAPI configurations (`WireguardUapiConfigBuilder`).
- Bridges Dart to the embedded userspace Go `wireguard-go` + `gVisor netstack` C-ABI engine (`native/openfin_wg_netstack`, compiled via `tool/build_wireguard_native.ps1` and `tool/build_wireguard_native.sh`) through `WireguardNativeEngine` and `FfiWireguardNativeEngine`, verifying a real cryptographic `Noise_IKpsk2` peer handshake (`lastHandshakeEpochSeconds > 0`) before reporting `Connected`.
- Hosts `LoopbackCapabilityBridgeServer` bound strictly to `127.0.0.1:<ephemeral_port>`, enforcing constant-time 256-bit CSPRNG session token verification (`ConstantTimeTokenComparator`), a strict registered-origin allowlist (`LoopbackOriginTarget`) with cross-origin `3xx` redirect blocking, zero-full-RAM-buffering HTTP `Range` streaming, and HLS `.m3u8` URI rewriting (`HlsPlaylistLoopbackRewriter`).

## Public API Surface
Exported exclusively through `package:openfin_tunnel_wireguard/openfin_tunnel_wireguard.dart`:
- **Domain**: `LoopbackOriginTarget`, `WireguardEngineStatsSnapshot`, `WireguardHttpProxyRequest`, `WireguardHttpProxyResponse`, `WireguardNativeEngine`.
- **Data / Services**: `UserspaceWireguardTunnelService`, `FfiWireguardNativeEngine`, `WireguardQuickConfigParser`, `WireguardUapiConfigBuilder`, `ConstantTimeTokenComparator`, `HlsPlaylistLoopbackRewriter`, `LoopbackCapabilityBridgeServer`.

## Allowed Dependencies & Invariants
- **Allowed internal Openfin dependencies**: `openfin_core` only.
- **Strict isolation**: Zero Flutter UI imports, zero `feature_*` dependencies, and zero imports from `openfin_connector_jellyfin`, `openfin_connector_seerr`, or `openfin_player` (`melos run verify:boundaries`).

import 'package:openfin_core/openfin_core.dart';

import 'wireguard_cast_relay_start_snapshot.dart';
import 'wireguard_engine_stats_snapshot.dart';
import 'wireguard_http_proxy_request.dart';
import 'wireguard_http_proxy_response.dart';

/// Pure-Dart boundary decoupling `UserspaceWireguardTunnelService` and
/// `LoopbackCapabilityBridgeServer` from C/Go FFI bindings.
///
/// Production builds inject `FfiWireguardNativeEngine`, while unit and widget
/// test suites inject deterministic fake engines exercised against real
/// `127.0.0.1` loopback HTTP sockets without requiring Go compilation on CI.
abstract interface class WireguardNativeEngine {
  /// Returns `true` when the native `openfin_wg_netstack` library can be loaded
  /// on the current host ABI.
  bool get isNativeLibraryAvailable;

  /// Returns `true` when the loaded native `openfin_wg_netstack` library hosts
  /// the `127.0.0.1` loopback capability bridge directly inside Go
  /// (`openfin_wg_start_with_bridge` + `openfin_wg_update_origins`), removing
  /// per-chunk Dart FFI overhead.
  bool get supportsNativeLoopbackBridge;

  /// Returns `true` when the loaded native `openfin_wg_netstack` library
  /// exports the embedded LAN Cast relay C-ABI entrypoints
  /// (`openfin_wg_start_cast_relay`, `openfin_wg_update_cast_relay_allowlist`,
  /// `openfin_wg_stop_cast_relay`).
  bool get supportsLanCastRelay;

  /// Configures and brings up the userspace `wireguard-go` + `gVisor netstack`
  /// tunnel in memory via [uapiConfiguration] and waits up to [handshakeTimeout]
  /// for a verified `Noise_IKpsk2` peer handshake (`lastHandshakeEpochSeconds > 0`).
  ///
  /// When [supportsNativeLoopbackBridge] is `true`, seeds the Go-native
  /// loopback capability bridge with [allowedOriginsBySlot] and returns its
  /// capability base URL in [WireguardEngineStatsSnapshot.nativeLoopbackBridgeBaseUrl].
  Future<ObjectResult<WireguardEngineStatsSnapshot>> startTunnel({
    required WireguardTunnelProfile profile,
    required String uapiConfiguration,
    required Duration handshakeTimeout,
    Map<VpnOriginSlot, String> allowedOriginsBySlot =
        const <VpnOriginSlot, String>{},
  });

  /// Atomically updates the Go-native loopback capability bridge's strict
  /// upstream origin allowlist (`jellyfin` and `seerr`).
  Future<ActionResult> updateAllowedOrigins(
    Map<VpnOriginSlot, String> allowedOriginsBySlot,
  );

  /// Non-destructively rebinds UDP sockets (`BindUpdate`), evicts idle upstream
  /// HTTP connections, and probes peer liveness within [probeTimeout].
  Future<ObjectResult<WireguardEngineStatsSnapshot>> notifyNetworkChanged({
    required Duration probeTimeout,
  });

  /// Stops the active userspace WireGuard tunnel and closes all open `netstack`
  /// sockets.
  Future<ActionResult> stopTunnel();

  /// Queries live UAPI handshake and RX/TX byte counters from the active engine.
  Future<ObjectResult<WireguardEngineStatsSnapshot>> readStats();

  /// Executes an allowlisted HTTP request strictly inside `gVisor netstack`
  /// over the encrypted WireGuard tunnel and returns a chunked response stream.
  Future<ObjectResult<WireguardHttpProxyResponse>> sendHttpRequest(
    WireguardHttpProxyRequest request,
  );

  /// Binds and starts the session-scoped LAN Cast relay strictly on [bindIpv4]
  /// (RFC 1918) inside `openfin_wg_netstack`, returning its ephemeral port and
  /// 256-bit capability base URL.
  Future<ObjectResult<WireguardCastRelayStartSnapshot>> startCastRelay({
    required String bindIpv4,
    required String upstreamOrigin,
    required VpnCastRelayAllowlist allowlist,
    String? pinnedReceiverIpv4,
  });

  /// Atomically replaces the running LAN Cast relay's active-media allowlist.
  Future<ActionResult> updateCastRelayAllowlist({
    required VpnCastRelayAllowlist allowlist,
  });

  /// Immediately stops the running LAN Cast relay listener and revokes its
  /// 256-bit session token.
  Future<ActionResult> stopCastRelay();
}

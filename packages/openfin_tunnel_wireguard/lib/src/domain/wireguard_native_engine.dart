import 'package:openfin_core/openfin_core.dart';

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

  /// Configures and brings up the userspace `wireguard-go` + `gVisor netstack`
  /// tunnel in memory via [uapiConfiguration] and waits up to [handshakeTimeout]
  /// for a verified `Noise_IKpsk2` peer handshake (`lastHandshakeEpochSeconds > 0`).
  Future<ObjectResult<WireguardEngineStatsSnapshot>> startTunnel({
    required WireguardTunnelProfile profile,
    required String uapiConfiguration,
    required Duration handshakeTimeout,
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
}

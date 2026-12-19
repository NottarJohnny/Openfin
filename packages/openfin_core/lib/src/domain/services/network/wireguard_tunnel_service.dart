import '../../models/network/wireguard_tunnel_profile.dart';
import '../../models/network/wireguard_tunnel_telemetry.dart';
import '../../requests/network/connect_wireguard_tunnel_request.dart';
import '../../requests/network/disconnect_wireguard_tunnel_request.dart';
import '../../requests/network/get_wireguard_tunnel_telemetry_request.dart';
import '../../requests/network/notify_wireguard_network_changed_request.dart';
import '../../requests/network/parse_wireguard_config_request.dart';
import '../../requests/network/reconnect_wireguard_tunnel_request.dart';
import '../../requests/network/update_wireguard_allowed_origins_request.dart';
import '../../results/action_result.dart';
import '../../results/object_result.dart';

/// Pure-Dart service contract controlling Openfin's isolated userspace
/// WireGuard tunnel (`wireguard-go` + `gVisor netstack`), `.conf` parsing,
/// cryptographic `Noise_IKpsk2` handshake verification, and `127.0.0.1`
/// loopback capability-bridge origin allowlisting.
abstract interface class WireguardTunnelService {
  /// Broadcast stream emitting updated [WireguardTunnelTelemetry] snapshots
  /// whenever connection state, handshake timestamps, RX/TX byte counters, or
  /// allowlisted origins change.
  Stream<WireguardTunnelTelemetry> get telemetryStream;

  /// Most recent synchronous [WireguardTunnelTelemetry] snapshot.
  WireguardTunnelTelemetry get currentTelemetry;

  /// Parses and validates a standard `wg-quick` `.conf` or QR string in memory.
  Future<ObjectResult<WireguardTunnelProfile>> parseConfig(
    ParseWireguardConfigRequest request,
  );

  /// Starts userspace `wireguard-go` + `gVisor netstack`, verifies a real
  /// `Noise_IKpsk2` peer handshake (`lastHandshakeTime > 0`) within the bounded
  /// timeout, and starts the `127.0.0.1` loopback capability bridge.
  Future<ObjectResult<WireguardTunnelTelemetry>> connectTunnel(
    ConnectWireguardTunnelRequest request,
  );

  /// Rebinds and re-verifies the active WireGuard tunnel with a rotated
  /// 256-bit loopback capability token.
  Future<ObjectResult<WireguardTunnelTelemetry>> reconnectTunnel(
    ReconnectWireguardTunnelRequest request,
  );

  /// Non-destructively rebinds UDP sockets (`BindUpdate`), flushes idle
  /// upstream HTTP connections (`CloseIdleConnections`), and runs a fast peer
  /// liveness probe within [NotifyWireguardNetworkChangedRequest.probeTimeout]
  /// without tearing down the active loopback port or capability token.
  ///
  /// Returns `ObjectResult.success` with refreshed telemetry when the peer
  /// remains reachable, or `ObjectResult.failure` (`ResultStatus.offline`) when
  /// the caller should fall back to a full [reconnectTunnel].
  Future<ObjectResult<WireguardTunnelTelemetry>> notifyNetworkChanged(
    NotifyWireguardNetworkChangedRequest request,
  );

  /// Tears down the active loopback capability bridge, invalidates the session
  /// token, and stops the userspace WireGuard engine without deleting the
  /// stored profile.
  Future<ActionResult> disconnectTunnel(
    DisconnectWireguardTunnelRequest request,
  );

  /// Atomically updates the loopback capability bridge's strict anti-SSRF
  /// upstream origin allowlist (`jellyfin` and `seerr`).
  Future<ObjectResult<WireguardTunnelTelemetry>> updateAllowedOrigins(
    UpdateWireguardAllowedOriginsRequest request,
  );

  /// Queries live handshake timestamp and RX/TX byte counters from the active
  /// tunnel engine.
  Future<ObjectResult<WireguardTunnelTelemetry>> getTelemetry(
    GetWireguardTunnelTelemetryRequest request,
  );
}

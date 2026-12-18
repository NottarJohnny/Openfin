import 'package:meta/meta.dart';

import '../../models/network/vpn_origin_slot.dart';
import '../../models/network/wireguard_tunnel_profile.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to bring up the isolated userspace WireGuard tunnel,
/// verify a real cryptographic `Noise_IKpsk2` peer handshake within
/// [handshakeTimeout], and start the `127.0.0.1` loopback capability bridge
/// locked to [allowedOriginsBySlot].
@immutable
final class ConnectWireguardTunnelRequest extends BaseRequest {
  /// Creates a [ConnectWireguardTunnelRequest].
  ConnectWireguardTunnelRequest({
    required this.profile,
    Map<VpnOriginSlot, String> allowedOriginsBySlot =
        const <VpnOriginSlot, String>{},
    this.handshakeTimeout = defaultHandshakeTimeout,
    super.correlationId,
    super.serverId,
  }) : allowedOriginsBySlot = Map<VpnOriginSlot, String>.unmodifiable(
         allowedOriginsBySlot,
       ),
       super(actionType: ResultActionType.command);

  /// Default bounded timeout awaiting a verified `Noise_IKpsk2` peer handshake.
  static const Duration defaultHandshakeTimeout = Duration(seconds: 12);

  /// Validated WireGuard profile supplying keys, tunnel IPs, DNS, and peer
  /// endpoint.
  final WireguardTunnelProfile profile;

  /// Map of active `VpnOriginSlot` (`jellyfin`, `seerr`) to canonical upstream
  /// `scheme://host[:port]` origin allowlisted on the loopback bridge.
  final Map<VpnOriginSlot, String> allowedOriginsBySlot;

  /// Maximum duration to wait for `lastHandshakeTime > 0` before failing closed
  /// with `wireguardHandshakeTimeout`.
  final Duration handshakeTimeout;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! ConnectWireguardTunnelRequest ||
        other.profile != profile ||
        other.handshakeTimeout != handshakeTimeout ||
        other.correlationId != correlationId ||
        other.serverId != serverId ||
        other.allowedOriginsBySlot.length != allowedOriginsBySlot.length) {
      return false;
    }
    for (final MapEntry<VpnOriginSlot, String> entry
        in allowedOriginsBySlot.entries) {
      if (other.allowedOriginsBySlot[entry.key] != entry.value) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    profile,
    Object.hashAll(
      allowedOriginsBySlot.entries.map(
        (MapEntry<VpnOriginSlot, String> entry) =>
            Object.hash(entry.key, entry.value),
      ),
    ),
    handshakeTimeout,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'ConnectWireguardTunnelRequest('
        'profile: $profile, '
        'allowedOriginsBySlot: $allowedOriginsBySlot, '
        'handshakeTimeout: $handshakeTimeout, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

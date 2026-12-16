import 'package:meta/meta.dart';

import '../../models/network/vpn_origin_slot.dart';
import '../../models/network/wireguard_tunnel_profile.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';
import 'connect_wireguard_tunnel_request.dart';

/// Request contract used to rebind the active userspace WireGuard UDP socket,
/// rotate the loopback capability token, and re-verify a live `Noise_IKpsk2`
/// peer handshake after app resume or Wi-Fi/cellular roaming.
@immutable
final class ReconnectWireguardTunnelRequest extends BaseRequest {
  /// Creates a [ReconnectWireguardTunnelRequest].
  ReconnectWireguardTunnelRequest({
    required this.profile,
    Map<VpnOriginSlot, String> allowedOriginsBySlot =
        const <VpnOriginSlot, String>{},
    this.handshakeTimeout =
        ConnectWireguardTunnelRequest.defaultHandshakeTimeout,
    super.correlationId,
    super.serverId,
  }) : allowedOriginsBySlot = Map<VpnOriginSlot, String>.unmodifiable(
         allowedOriginsBySlot,
       ),
       super(actionType: ResultActionType.command);

  /// Active WireGuard tunnel profile to rebind and verify.
  final WireguardTunnelProfile profile;

  /// Map of active `VpnOriginSlot` (`jellyfin`, `seerr`) to canonical upstream
  /// `scheme://host[:port]` origin allowlisted on the loopback bridge.
  final Map<VpnOriginSlot, String> allowedOriginsBySlot;

  /// Bounded duration awaiting a verified peer handshake.
  final Duration handshakeTimeout;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! ReconnectWireguardTunnelRequest ||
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
    return 'ReconnectWireguardTunnelRequest('
        'profile: $profile, '
        'allowedOriginsBySlot: $allowedOriginsBySlot, '
        'handshakeTimeout: $handshakeTimeout, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

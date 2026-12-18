import 'package:meta/meta.dart';

import '../../models/network/vpn_origin_slot.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to atomically update the loopback capability bridge's
/// strict anti-SSRF origin allowlist (`jellyfin` and `seerr` active VPN
/// `scheme://host[:port]` origins).
@immutable
final class UpdateWireguardAllowedOriginsRequest extends BaseRequest {
  /// Creates an [UpdateWireguardAllowedOriginsRequest].
  UpdateWireguardAllowedOriginsRequest({
    required Map<VpnOriginSlot, String> allowedOriginsBySlot,
    super.correlationId,
    super.serverId,
  }) : allowedOriginsBySlot = Map<VpnOriginSlot, String>.unmodifiable(
         allowedOriginsBySlot,
       ),
       super(actionType: ResultActionType.update);

  /// Map of [VpnOriginSlot] to canonical upstream `scheme://host[:port]` origin.
  final Map<VpnOriginSlot, String> allowedOriginsBySlot;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! UpdateWireguardAllowedOriginsRequest ||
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
    Object.hashAll(
      allowedOriginsBySlot.entries.map(
        (MapEntry<VpnOriginSlot, String> entry) =>
            Object.hash(entry.key, entry.value),
      ),
    ),
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'UpdateWireguardAllowedOriginsRequest('
        'allowedOriginsBySlot: $allowedOriginsBySlot, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

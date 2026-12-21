import 'package:meta/meta.dart';

import '../../models/network/vpn_cast_relay_allowlist.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Typed request to bind and start an ephemeral session-scoped LAN Cast relay
/// inside `openfin_wg_netstack` for an active WireGuard VPN Cast session.
@immutable
final class StartVpnCastRelayRequest extends BaseRequest {
  /// Creates a [StartVpnCastRelayRequest].
  const StartVpnCastRelayRequest({
    required this.upstreamOrigin,
    required this.allowlist,
    this.pinnedReceiverIpv4,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.command);

  /// Canonical upstream Jellyfin origin (`scheme://host[:port]`) dialed inside
  /// `gVisor netstack` through the encrypted WireGuard tunnel.
  final String upstreamOrigin;

  /// Active-media-only path allowlist permitted through this relay session.
  final VpnCastRelayAllowlist allowlist;

  /// Optional exact Chromecast LAN IPv4 address for Hybrid Receiver IPv4
  /// Pinning (`null` when unavailable, such as Apple AirPlay).
  final String? pinnedReceiverIpv4;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is StartVpnCastRelayRequest &&
        other.upstreamOrigin == upstreamOrigin &&
        other.allowlist == allowlist &&
        other.pinnedReceiverIpv4 == pinnedReceiverIpv4 &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    upstreamOrigin,
    allowlist,
    pinnedReceiverIpv4,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'StartVpnCastRelayRequest('
        'upstreamOrigin: $upstreamOrigin, '
        'allowlist: $allowlist, '
        'pinnedReceiverIpv4: $pinnedReceiverIpv4, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to tear down the active loopback capability bridge,
/// invalidate the 256-bit session token, and stop the userspace WireGuard
/// engine without deleting the stored profile from `SecureKeyValueStore`.
@immutable
final class DisconnectWireguardTunnelRequest extends BaseRequest {
  /// Creates a [DisconnectWireguardTunnelRequest].
  const DisconnectWireguardTunnelRequest({super.correlationId, super.serverId})
    : super(actionType: ResultActionType.command);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is DisconnectWireguardTunnelRequest &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(correlationId, serverId);

  @override
  String toString() =>
      'DisconnectWireguardTunnelRequest(correlationId: $correlationId, serverId: $serverId)';
}

import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to query live handshake timestamp, RX/TX byte
/// counters, client tunnel IPs, peer endpoint, and loopback bridge telemetry
/// from `WireguardTunnelService`.
@immutable
final class GetWireguardTunnelTelemetryRequest extends BaseRequest {
  /// Creates a [GetWireguardTunnelTelemetryRequest].
  const GetWireguardTunnelTelemetryRequest({
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.fetch);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GetWireguardTunnelTelemetryRequest &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(correlationId, serverId);

  @override
  String toString() =>
      'GetWireguardTunnelTelemetryRequest(correlationId: $correlationId, serverId: $serverId)';
}

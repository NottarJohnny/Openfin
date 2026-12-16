import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to read the persisted `NetworkTransportMode` (`web` or
/// `vpn`) from `NetworkTransportPreferencesService`.
@immutable
final class GetNetworkTransportModeRequest extends BaseRequest {
  /// Creates a [GetNetworkTransportModeRequest].
  const GetNetworkTransportModeRequest({super.correlationId, super.serverId})
    : super(actionType: ResultActionType.fetch);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GetNetworkTransportModeRequest &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(correlationId, serverId);

  @override
  String toString() =>
      'GetNetworkTransportModeRequest(correlationId: $correlationId, serverId: $serverId)';
}

import 'package:meta/meta.dart';

import '../../models/network/network_transport_mode.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to persist the user's selected [NetworkTransportMode]
/// (`web` or `vpn`) inside `NetworkTransportPreferencesService`.
@immutable
final class SetNetworkTransportModeRequest extends BaseRequest {
  /// Creates a [SetNetworkTransportModeRequest] targeting [mode].
  const SetNetworkTransportModeRequest({
    required this.mode,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.update);

  /// Target network transport mode (`web` or `vpn`) to persist.
  final NetworkTransportMode mode;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SetNetworkTransportModeRequest &&
        other.mode == mode &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(mode, correlationId, serverId);

  @override
  String toString() {
    return 'SetNetworkTransportModeRequest('
        'mode: $mode, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

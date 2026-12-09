import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to retrieve or generate Openfin's stable
/// per-installation Jellyfin `DeviceId`.
@immutable
final class GetOrCreateJellyfinDeviceIdRequest extends BaseRequest {
  /// Creates a [GetOrCreateJellyfinDeviceIdRequest].
  const GetOrCreateJellyfinDeviceIdRequest({
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.fetch);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GetOrCreateJellyfinDeviceIdRequest &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(correlationId, serverId);

  @override
  String toString() {
    return 'GetOrCreateJellyfinDeviceIdRequest('
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

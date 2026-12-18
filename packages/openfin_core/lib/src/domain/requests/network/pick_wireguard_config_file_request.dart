import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to pick a WireGuard `.conf` file directly into memory
/// and delete any transient platform picker cache copy.
@immutable
final class PickWireguardConfigFileRequest extends BaseRequest {
  /// Creates a [PickWireguardConfigFileRequest].
  const PickWireguardConfigFileRequest({super.correlationId, super.serverId})
    : super(actionType: ResultActionType.fetch);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is PickWireguardConfigFileRequest &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(correlationId, serverId);

  @override
  String toString() =>
      'PickWireguardConfigFileRequest(correlationId: $correlationId, serverId: $serverId)';
}

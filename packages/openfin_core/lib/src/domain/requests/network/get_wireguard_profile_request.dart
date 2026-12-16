import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to read and schema-validate the encrypted
/// `WireguardTunnelProfile` stored in `WireguardProfileVaultService`.
@immutable
final class GetWireguardProfileRequest extends BaseRequest {
  /// Creates a [GetWireguardProfileRequest].
  const GetWireguardProfileRequest({super.correlationId, super.serverId})
    : super(actionType: ResultActionType.fetch);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GetWireguardProfileRequest &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(correlationId, serverId);

  @override
  String toString() =>
      'GetWireguardProfileRequest(correlationId: $correlationId, serverId: $serverId)';
}

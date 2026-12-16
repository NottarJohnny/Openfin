import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to permanently delete the encrypted WireGuard profile
/// from `WireguardProfileVaultService` without touching Jellyfin or Seerr
/// session credentials.
@immutable
final class ClearWireguardProfileRequest extends BaseRequest {
  /// Creates a [ClearWireguardProfileRequest].
  const ClearWireguardProfileRequest({super.correlationId, super.serverId})
    : super(actionType: ResultActionType.delete);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ClearWireguardProfileRequest &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(correlationId, serverId);

  @override
  String toString() =>
      'ClearWireguardProfileRequest(correlationId: $correlationId, serverId: $serverId)';
}

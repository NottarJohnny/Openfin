import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Typed request to shut down the active LAN Cast relay listener, revoke its
/// 256-bit capability token, and clear its active-media allowlist.
@immutable
final class StopVpnCastRelayRequest extends BaseRequest {
  /// Creates a [StopVpnCastRelayRequest].
  const StopVpnCastRelayRequest({
    this.reason,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.command);

  /// Optional diagnostic reason explaining why the relay is being torn down.
  final String? reason;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is StopVpnCastRelayRequest &&
        other.reason == reason &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(reason, correlationId, serverId);

  @override
  String toString() {
    return 'StopVpnCastRelayRequest('
        'reason: $reason, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Typed request to stop the Android VPN Cast Foreground Service, dismiss its
/// persistent notification, and immediately release `WifiLock` and partial
/// `WakeLock`.
@immutable
final class StopVpnCastForegroundRequest extends BaseRequest {
  /// Creates a [StopVpnCastForegroundRequest].
  const StopVpnCastForegroundRequest({
    this.reason,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.command);

  /// Optional diagnostic reason explaining why the foreground keeper is
  /// stopping.
  final String? reason;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is StopVpnCastForegroundRequest &&
        other.reason == reason &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(reason, correlationId, serverId);

  @override
  String toString() {
    return 'StopVpnCastForegroundRequest('
        'reason: $reason, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

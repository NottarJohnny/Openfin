import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Typed request querying whether the current runtime and loaded native
/// `openfin_wg_netstack` library support embedded LAN Cast relaying.
@immutable
final class CheckVpnCastRelaySupportRequest extends BaseRequest {
  /// Creates a [CheckVpnCastRelaySupportRequest].
  const CheckVpnCastRelaySupportRequest({super.correlationId, super.serverId})
    : super(actionType: ResultActionType.fetch);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is CheckVpnCastRelaySupportRequest &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(correlationId, serverId);

  @override
  String toString() {
    return 'CheckVpnCastRelaySupportRequest('
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

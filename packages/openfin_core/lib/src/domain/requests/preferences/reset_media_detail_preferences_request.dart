import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to reset all 10 Media Detail metadata pill visibility
/// preferences back to `true` (`MediaDetailDisplayPreferences.defaults`).
@immutable
final class ResetMediaDetailPreferencesRequest extends BaseRequest {
  /// Creates a [ResetMediaDetailPreferencesRequest].
  const ResetMediaDetailPreferencesRequest({
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.update);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ResetMediaDetailPreferencesRequest &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(correlationId, serverId);

  @override
  String toString() {
    return 'ResetMediaDetailPreferencesRequest('
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

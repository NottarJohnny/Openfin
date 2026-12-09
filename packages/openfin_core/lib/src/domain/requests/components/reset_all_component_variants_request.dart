import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to clear all persisted component variant overrides
/// across every registered slot, restoring all defaults.
@immutable
final class ResetAllComponentVariantsRequest extends BaseRequest {
  /// Creates a [ResetAllComponentVariantsRequest].
  const ResetAllComponentVariantsRequest({super.correlationId, super.serverId})
    : super(actionType: ResultActionType.delete);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ResetAllComponentVariantsRequest &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(correlationId, serverId);

  @override
  String toString() {
    return 'ResetAllComponentVariantsRequest('
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

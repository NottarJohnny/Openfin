import 'package:meta/meta.dart';

import 'base_result.dart';
import 'openfin_error.dart';
import 'result_status.dart';

/// Concrete payload-free [BaseResult] for operations that do not return data
/// (for example, logout, cache clearing, or resource deletion).
@immutable
final class ActionResult extends BaseResult {
  /// Creates an [ActionResult] with an explicit [status], [actionType], and
  /// optional [error].
  const ActionResult({
    required super.status,
    required super.actionType,
    super.error,
  });

  /// Creates a successful [ActionResult] for [actionType].
  const ActionResult.success({
    required super.actionType,
    super.status = ResultStatus.success,
  });

  /// Creates a failed [ActionResult] carrying a structured [error].
  const ActionResult.failure({
    required super.actionType,
    required OpenfinError super.error,
    super.status = ResultStatus.failure,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ActionResult &&
        other.status == status &&
        other.actionType == actionType &&
        other.error == error;
  }

  @override
  int get hashCode => Object.hash(status, actionType, error);

  @override
  String toString() {
    return 'ActionResult('
        'status: $status, '
        'actionType: $actionType, '
        'error: $error'
        ')';
  }
}

import 'package:meta/meta.dart';

import 'base_result.dart';
import 'openfin_error.dart';
import 'result_status.dart';

/// Generic single-payload [BaseResult] returned by operations that resolve,
/// create, or update a single domain entity of type [T].
@immutable
final class ObjectResult<T> extends BaseResult {
  /// Creates an [ObjectResult] with explicit [status], [actionType], optional
  /// [data], and optional [error].
  const ObjectResult({
    required super.status,
    required super.actionType,
    this.data,
    super.error,
  });

  /// Creates a successful [ObjectResult] wrapping a typed [data] payload.
  const ObjectResult.success({
    required super.actionType,
    required T this.data,
    super.status = ResultStatus.success,
    super.error,
  });

  /// Creates a failed [ObjectResult] with a `null` [data] payload and a
  /// structured [error].
  const ObjectResult.failure({
    required super.actionType,
    required OpenfinError super.error,
    super.status = ResultStatus.failure,
  }) : data = null;

  /// Single typed payload returned on success, or `null` when the operation
  /// failed.
  final T? data;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ObjectResult<T> &&
        other.status == status &&
        other.actionType == actionType &&
        other.data == data &&
        other.error == error;
  }

  @override
  int get hashCode => Object.hash(status, actionType, data, error);

  @override
  String toString() {
    return 'ObjectResult<$T>('
        'status: $status, '
        'actionType: $actionType, '
        'data: $data, '
        'error: $error'
        ')';
  }
}

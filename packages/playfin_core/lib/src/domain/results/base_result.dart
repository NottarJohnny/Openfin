import 'package:meta/meta.dart';

import 'playfin_error.dart';
import 'result_action_type.dart';
import 'result_status.dart';

/// Abstract base contract for every operation outcome returned across Playfin
/// package boundaries.
///
/// Concrete subclasses (`ActionResult`, `ObjectResult<T>`, and
/// `CollectionResult<T>`) eliminate uncaught cross-package exceptions by
/// packaging [status], [actionType], and optional structured [error] alongside
/// any typed payload.
@immutable
abstract base class BaseResult {
  /// Creates a [BaseResult] carrying [status], [actionType], and optional
  /// [error].
  const BaseResult({
    required this.status,
    required this.actionType,
    this.error,
  });

  /// Outcome status describing whether the operation succeeded or why it failed.
  final ResultStatus status;

  /// Classification of the operation that produced this result.
  final ResultActionType actionType;

  /// Optional structured error details present on failure or partial failure.
  final PlayfinError? error;

  /// Returns `true` when [status] is [ResultStatus.success] or
  /// [ResultStatus.partialSuccess].
  bool get isSuccess =>
      status == ResultStatus.success || status == ResultStatus.partialSuccess;

  /// Returns `true` when [isSuccess] is `false`.
  bool get isFailure => !isSuccess;

  /// Returns `true` when a structured [PlayfinError] is attached to this result.
  bool get hasError => error != null;
}

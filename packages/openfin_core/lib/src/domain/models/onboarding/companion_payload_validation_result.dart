import 'package:meta/meta.dart';

import 'companion_field_validation_error.dart';
import 'companion_submitted_payload.dart';

/// Immutable validation outcome produced by `CompanionSubmissionValidator`,
/// pairing either a normalized [payload] or a non-empty list of structured
/// field-level [errors].
@immutable
final class CompanionPayloadValidationResult {
  /// Creates a valid [CompanionPayloadValidationResult] wrapping [payload].
  CompanionPayloadValidationResult.valid(CompanionSubmittedPayload this.payload)
    : errors = const <CompanionFieldValidationError>[];

  /// Creates an invalid [CompanionPayloadValidationResult] wrapping [errors].
  CompanionPayloadValidationResult.invalid(
    Iterable<CompanionFieldValidationError> errors,
  ) : payload = null,
      errors = List<CompanionFieldValidationError>.unmodifiable(errors);

  /// Normalized companion submission payload when [isValid] is `true`.
  final CompanionSubmittedPayload? payload;

  /// Unmodifiable field-level validation errors when [isValid] is `false`.
  final List<CompanionFieldValidationError> errors;

  /// Returns `true` when validation succeeded with zero field errors.
  bool get isValid => payload != null && errors.isEmpty;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! CompanionPayloadValidationResult ||
        other.payload != payload ||
        other.errors.length != errors.length) {
      return false;
    }
    for (int index = 0; index < errors.length; index++) {
      if (other.errors[index] != errors[index]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(payload, Object.hashAll(errors));

  @override
  String toString() {
    return 'CompanionPayloadValidationResult('
        'isValid: $isValid, '
        'errorCount: ${errors.length}'
        ')';
  }
}

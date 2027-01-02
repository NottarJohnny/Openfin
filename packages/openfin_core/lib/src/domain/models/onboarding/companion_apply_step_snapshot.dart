import 'package:meta/meta.dart';

import 'companion_apply_step_id.dart';
import 'companion_apply_step_status.dart';

/// Secret-free progress snapshot for one step of the Phone Companion automated
/// Apply & Connect pipeline.
///
/// Serialized safely into `GET /pair/<TOKEN>/status` JSON using strictly enum
/// wire values and localization keys — never containing URLs, tokens, keys, or
/// passwords.
@immutable
final class CompanionApplyStepSnapshot {
  /// Creates a [CompanionApplyStepSnapshot].
  const CompanionApplyStepSnapshot({
    required this.stepId,
    required this.status,
    required this.messageKey,
    this.errorLocalizationKey,
  });

  /// Identifier of the service step (`wireguard`, `jellyfin`, or `seerr`).
  final CompanionApplyStepId stepId;

  /// Current execution outcome of this step.
  final CompanionApplyStepStatus status;

  /// Stable localization key describing the current step state on both TV and
  /// the companion browser page.
  final String messageKey;

  /// Optional structured error localization key when [status] is
  /// [CompanionApplyStepStatus.failed] or [CompanionApplyStepStatus.skipped].
  final String? errorLocalizationKey;

  /// Serializes this secret-free snapshot into a JSON-compatible map for
  /// `GET /pair/<TOKEN>/status`.
  Map<String, Object?> toJson() {
    return <String, Object?>{
      'stepId': stepId.wireValue,
      'status': status.wireValue,
      'messageKey': messageKey,
      if (errorLocalizationKey != null)
        'errorLocalizationKey': errorLocalizationKey,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is CompanionApplyStepSnapshot &&
        other.stepId == stepId &&
        other.status == status &&
        other.messageKey == messageKey &&
        other.errorLocalizationKey == errorLocalizationKey;
  }

  @override
  int get hashCode =>
      Object.hash(stepId, status, messageKey, errorLocalizationKey);

  @override
  String toString() {
    return 'CompanionApplyStepSnapshot('
        'stepId: $stepId, '
        'status: $status, '
        'messageKey: $messageKey, '
        'errorLocalizationKey: $errorLocalizationKey'
        ')';
  }
}

import 'package:meta/meta.dart';

import '../../models/onboarding/companion_apply_progress_snapshot.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to publish a secret-free live Apply & Connect progress
/// snapshot to `GET /pair/<TOKEN>/status`.
///
/// When `progressSnapshot.phase == CompanionApplyPhase.completed`, the server
/// arms immediate teardown as soon as the phone browser polls the final state
/// (or once [finalDeliveryGraceWindow] elapses).
@immutable
final class UpdateCompanionApplyProgressRequest extends BaseRequest {
  /// Creates an [UpdateCompanionApplyProgressRequest].
  const UpdateCompanionApplyProgressRequest({
    required this.sessionId,
    required this.progressSnapshot,
    this.finalDeliveryGraceWindow = defaultFinalDeliveryGraceWindow,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.update);

  /// Upper-bound grace window (`5 s`) waiting for the companion browser to
  /// fetch the terminal completion status before forcing shutdown.
  static const Duration defaultFinalDeliveryGraceWindow = Duration(seconds: 5);

  /// Target session identifier returned by `startSession`.
  final String sessionId;

  /// Latest secret-free Apply & Connect progress snapshot.
  final CompanionApplyProgressSnapshot progressSnapshot;

  /// Maximum duration to keep the listener open after entering a terminal
  /// phase if the phone never polls the final status.
  final Duration finalDeliveryGraceWindow;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is UpdateCompanionApplyProgressRequest &&
        other.sessionId == sessionId &&
        other.progressSnapshot == progressSnapshot &&
        other.finalDeliveryGraceWindow == finalDeliveryGraceWindow &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    sessionId,
    progressSnapshot,
    finalDeliveryGraceWindow,
    correlationId,
    serverId,
  );
}

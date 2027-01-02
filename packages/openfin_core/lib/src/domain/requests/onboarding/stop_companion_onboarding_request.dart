import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to stop the active Phone Companion LAN HTTP listener,
/// revoke its 256-bit single-use token, and release all timers and sockets.
@immutable
final class StopCompanionOnboardingRequest extends BaseRequest {
  /// Creates a [StopCompanionOnboardingRequest].
  const StopCompanionOnboardingRequest({
    required this.reason,
    this.sessionId,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.command);

  /// Non-sensitive machine reason describing why the pairing session stopped
  /// (e.g., `user_cancelled`, `feature_flag_disabled`, `app_backgrounded`,
  /// `network_changed`, `completed`).
  final String reason;

  /// Optional session identifier; when omitted, stops whichever session is
  /// currently active.
  final String? sessionId;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is StopCompanionOnboardingRequest &&
        other.reason == reason &&
        other.sessionId == sessionId &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(reason, sessionId, correlationId, serverId);
}

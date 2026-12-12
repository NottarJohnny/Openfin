import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to enable or release the host device screen wakelock
/// during active video playback.
@immutable
final class SetPlayerWakelockRequest extends BaseRequest {
  /// Creates a [SetPlayerWakelockRequest].
  const SetPlayerWakelockRequest({
    required this.isEnabled,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.command);

  /// Whether the screen wakelock should be active (`true`) or released
  /// (`false`).
  final bool isEnabled;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SetPlayerWakelockRequest &&
        other.isEnabled == isEnabled &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(isEnabled, correlationId, serverId);

  @override
  String toString() {
    return 'SetPlayerWakelockRequest(isEnabled: $isEnabled)';
  }
}

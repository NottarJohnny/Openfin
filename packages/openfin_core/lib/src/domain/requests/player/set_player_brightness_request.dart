import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to adjust session-local screen brightness (`0.0`–`1.0`)
/// while the fullscreen video player is active.
@immutable
final class SetPlayerBrightnessRequest extends BaseRequest {
  /// Creates a [SetPlayerBrightnessRequest].
  const SetPlayerBrightnessRequest({
    required this.brightness,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.update);

  /// Normalized target screen brightness (`0.0`–`1.0`).
  final double brightness;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SetPlayerBrightnessRequest &&
        other.brightness == brightness &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(brightness, correlationId, serverId);

  @override
  String toString() {
    return 'SetPlayerBrightnessRequest(brightness: $brightness)';
  }
}

import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to restore the host device's system brightness upon
/// exiting the video player.
@immutable
final class RestorePlayerBrightnessRequest extends BaseRequest {
  /// Creates a [RestorePlayerBrightnessRequest].
  const RestorePlayerBrightnessRequest({super.correlationId, super.serverId})
    : super(actionType: ResultActionType.command);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is RestorePlayerBrightnessRequest &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(correlationId, serverId);

  @override
  String toString() {
    return 'RestorePlayerBrightnessRequest(correlationId: $correlationId)';
  }
}

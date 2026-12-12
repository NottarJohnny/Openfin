import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used for parameterless playback engine lifecycle commands
/// (`play`, `pause`, `stop`, and `disposeEngine`).
@immutable
final class PlayerPlaybackCommandRequest extends BaseRequest {
  /// Creates a [PlayerPlaybackCommandRequest].
  const PlayerPlaybackCommandRequest({
    super.actionType = ResultActionType.command,
    super.correlationId,
    super.serverId,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is PlayerPlaybackCommandRequest &&
        other.actionType == actionType &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(actionType, correlationId, serverId);

  @override
  String toString() {
    return 'PlayerPlaybackCommandRequest('
        'actionType: $actionType, '
        'correlationId: $correlationId'
        ')';
  }
}

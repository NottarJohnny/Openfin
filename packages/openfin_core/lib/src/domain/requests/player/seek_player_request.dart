import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to seek an `OpenfinPlayerEngine` to [targetPosition].
@immutable
final class SeekPlayerRequest extends BaseRequest {
  /// Creates a [SeekPlayerRequest].
  const SeekPlayerRequest({
    required this.targetPosition,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.command);

  /// Target playback timestamp to seek toward.
  final Duration targetPosition;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SeekPlayerRequest &&
        other.targetPosition == targetPosition &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(targetPosition, correlationId, serverId);

  @override
  String toString() {
    return 'SeekPlayerRequest(targetPosition: $targetPosition)';
  }
}

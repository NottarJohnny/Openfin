import 'package:meta/meta.dart';

import '../../models/player/player_video_fit_mode.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to update the active video surface scaling mode on an
/// `OpenfinPlayerEngine`.
@immutable
final class SetPlayerVideoFitRequest extends BaseRequest {
  /// Creates a [SetPlayerVideoFitRequest].
  const SetPlayerVideoFitRequest({
    required this.fitMode,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.update);

  /// Target video surface aspect-ratio / fit mode.
  final PlayerVideoFitMode fitMode;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SetPlayerVideoFitRequest &&
        other.fitMode == fitMode &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(fitMode, correlationId, serverId);

  @override
  String toString() {
    return 'SetPlayerVideoFitRequest(fitMode: $fitMode)';
  }
}

import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to select an active audio track on an
/// `OpenfinPlayerEngine`.
@immutable
final class SetPlayerAudioTrackRequest extends BaseRequest {
  /// Creates a [SetPlayerAudioTrackRequest].
  const SetPlayerAudioTrackRequest({
    required this.trackId,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.update);

  /// Engine-native audio track identifier to activate.
  final String trackId;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SetPlayerAudioTrackRequest &&
        other.trackId == trackId &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(trackId, correlationId, serverId);

  @override
  String toString() {
    return 'SetPlayerAudioTrackRequest(trackId: $trackId)';
  }
}

import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to adjust host device media volume (`0.0`–`1.0`)
/// during fullscreen video playback.
@immutable
final class SetPlayerVolumeRequest extends BaseRequest {
  /// Creates a [SetPlayerVolumeRequest].
  const SetPlayerVolumeRequest({
    required this.volume,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.update);

  /// Normalized target media volume (`0.0`–`1.0`).
  final double volume;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SetPlayerVolumeRequest &&
        other.volume == volume &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(volume, correlationId, serverId);

  @override
  String toString() {
    return 'SetPlayerVolumeRequest(volume: $volume)';
  }
}

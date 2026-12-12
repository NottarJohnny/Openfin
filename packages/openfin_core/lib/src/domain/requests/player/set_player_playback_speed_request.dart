import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to update playback speed on an `OpenfinPlayerEngine`.
@immutable
final class SetPlayerPlaybackSpeedRequest extends BaseRequest {
  /// Creates a [SetPlayerPlaybackSpeedRequest].
  const SetPlayerPlaybackSpeedRequest({
    required this.speed,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.update);

  /// Minimum supported playback speed multiplier (`0.5x`).
  static const double minSpeed = 0.5;

  /// Maximum supported playback speed multiplier (`2.0x`).
  static const double maxSpeed = 2.0;

  /// Requested playback speed multiplier (`0.5`–`2.0`).
  final double speed;

  /// Returns `true` when [speed] is finite and within `[minSpeed, maxSpeed]`.
  bool get isValidSpeed =>
      speed.isFinite && speed >= minSpeed && speed <= maxSpeed;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SetPlayerPlaybackSpeedRequest &&
        other.speed == speed &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(speed, correlationId, serverId);

  @override
  String toString() {
    return 'SetPlayerPlaybackSpeedRequest(speed: $speed)';
  }
}

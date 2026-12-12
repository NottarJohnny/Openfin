import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to update the software output gain of an
/// `OpenfinPlayerEngine` without mutating the device's system media volume.
@immutable
final class SetPlayerEngineVolumeRequest extends BaseRequest {
  /// Creates a [SetPlayerEngineVolumeRequest].
  ///
  /// [volume] must be in the inclusive range `0.0` (muted) to `100.0` (full
  /// engine gain).
  const SetPlayerEngineVolumeRequest({
    required this.volume,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.command);

  /// Minimum valid engine volume (completely muted).
  static const double minVolume = 0.0;

  /// Maximum valid engine volume (full gain).
  static const double maxVolume = 100.0;

  /// Target player engine gain (`0.0`–`100.0`).
  final double volume;

  /// Returns `true` when [volume] is finite and within `0.0..100.0`.
  bool get isValid =>
      volume.isFinite && volume >= minVolume && volume <= maxVolume;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SetPlayerEngineVolumeRequest &&
        other.volume == volume &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(volume, correlationId, serverId);

  @override
  String toString() {
    return 'SetPlayerEngineVolumeRequest('
        'volume: $volume, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

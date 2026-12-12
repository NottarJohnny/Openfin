import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to enter OS Picture-in-Picture mode manually on
/// supported platforms (for example Android API 26+).
@immutable
final class EnterPlayerPipRequest extends BaseRequest {
  /// Creates an [EnterPlayerPipRequest].
  const EnterPlayerPipRequest({
    this.aspectRatioNumerator = 16,
    this.aspectRatioDenominator = 9,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.command);

  /// Aspect ratio numerator supplied to the OS PiP window.
  final int aspectRatioNumerator;

  /// Aspect ratio denominator supplied to the OS PiP window.
  final int aspectRatioDenominator;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is EnterPlayerPipRequest &&
        other.aspectRatioNumerator == aspectRatioNumerator &&
        other.aspectRatioDenominator == aspectRatioDenominator &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    aspectRatioNumerator,
    aspectRatioDenominator,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'EnterPlayerPipRequest('
        'aspectRatio: $aspectRatioNumerator:$aspectRatioDenominator'
        ')';
  }
}

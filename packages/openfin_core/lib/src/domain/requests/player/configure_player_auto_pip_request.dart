import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to enable or disable automatic Picture-in-Picture on
/// supported platforms (for example Android 12+ `setAutoEnterEnabled`).
@immutable
final class ConfigurePlayerAutoPipRequest extends BaseRequest {
  /// Creates a [ConfigurePlayerAutoPipRequest].
  const ConfigurePlayerAutoPipRequest({
    required this.isEnabled,
    this.aspectRatioNumerator = 16,
    this.aspectRatioDenominator = 9,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.update);

  /// Whether auto-PiP should trigger when the user leaves the app while video
  /// is actively playing.
  final bool isEnabled;

  /// Aspect ratio numerator supplied to the OS PiP parameters.
  final int aspectRatioNumerator;

  /// Aspect ratio denominator supplied to the OS PiP parameters.
  final int aspectRatioDenominator;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ConfigurePlayerAutoPipRequest &&
        other.isEnabled == isEnabled &&
        other.aspectRatioNumerator == aspectRatioNumerator &&
        other.aspectRatioDenominator == aspectRatioDenominator &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    isEnabled,
    aspectRatioNumerator,
    aspectRatioDenominator,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'ConfigurePlayerAutoPipRequest('
        'isEnabled: $isEnabled, '
        'aspectRatio: $aspectRatioNumerator:$aspectRatioDenominator'
        ')';
  }
}

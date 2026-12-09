import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to enable or disable Openfin's global Reduced
/// Transparency accessibility and GPU-budget preference.
///
/// When [reducedTransparency] is `true`, presentation layers disable Glass
/// backdrop blur globally and switch to high-contrast opaque frosted surfaces.
@immutable
final class UpdateReducedTransparencyRequest extends BaseRequest {
  /// Creates an [UpdateReducedTransparencyRequest].
  const UpdateReducedTransparencyRequest({
    required this.reducedTransparency,
    super.correlationId,
  }) : super(actionType: ResultActionType.update);

  /// Target Reduced Transparency preference value (`true` disables Glass blur).
  final bool reducedTransparency;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is UpdateReducedTransparencyRequest &&
        other.reducedTransparency == reducedTransparency &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(reducedTransparency, correlationId, serverId);

  @override
  String toString() {
    return 'UpdateReducedTransparencyRequest('
        'reducedTransparency: $reducedTransparency'
        ')';
  }
}

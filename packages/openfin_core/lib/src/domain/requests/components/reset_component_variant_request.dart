import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to reset a single customizable component [slotId] back
/// to its registered default variant by removing its persisted override.
@immutable
final class ResetComponentVariantRequest extends BaseRequest {
  /// Creates a [ResetComponentVariantRequest].
  const ResetComponentVariantRequest({
    required this.slotId,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.delete);

  /// Target customizable component slot identifier to reset to default.
  final String slotId;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ResetComponentVariantRequest &&
        other.slotId == slotId &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(slotId, correlationId, serverId);

  @override
  String toString() {
    return 'ResetComponentVariantRequest('
        'slotId: $slotId, '
        'correlationId: $correlationId'
        ')';
  }
}

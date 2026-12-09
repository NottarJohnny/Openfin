import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to persist a user-selected UI component [variantId]
/// for a target [slotId] via `ComponentVariantPreferencesService`.
@immutable
final class SelectComponentVariantRequest extends BaseRequest {
  /// Creates a [SelectComponentVariantRequest].
  const SelectComponentVariantRequest({
    required this.slotId,
    required this.variantId,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.update);

  /// Target customizable component slot identifier (e.g., `media.carousel`).
  final String slotId;

  /// Selected component variant identifier (e.g.,
  /// `carousel.spotlight_backdrop`).
  final String variantId;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SelectComponentVariantRequest &&
        other.slotId == slotId &&
        other.variantId == variantId &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(slotId, variantId, correlationId, serverId);

  @override
  String toString() {
    return 'SelectComponentVariantRequest('
        'slotId: $slotId, '
        'variantId: $variantId, '
        'correlationId: $correlationId'
        ')';
  }
}

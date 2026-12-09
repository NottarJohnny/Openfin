import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to read persisted `ComponentVariantPreferences` from
/// `ComponentVariantPreferencesService`.
@immutable
final class GetComponentVariantPreferencesRequest extends BaseRequest {
  /// Creates a [GetComponentVariantPreferencesRequest].
  const GetComponentVariantPreferencesRequest({
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.fetch);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GetComponentVariantPreferencesRequest &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(correlationId, serverId);

  @override
  String toString() {
    return 'GetComponentVariantPreferencesRequest('
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

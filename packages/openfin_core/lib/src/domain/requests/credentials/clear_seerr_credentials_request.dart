import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to remove persisted Seerr session credentials from
/// `ServerCredentialsVaultService` without touching Jellyfin credentials or
/// cleartext UI preferences.
@immutable
final class ClearSeerrCredentialsRequest extends BaseRequest {
  /// Creates a [ClearSeerrCredentialsRequest].
  const ClearSeerrCredentialsRequest({super.correlationId, super.serverId})
    : super(actionType: ResultActionType.delete);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ClearSeerrCredentialsRequest &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(correlationId, serverId);

  @override
  String toString() {
    return 'ClearSeerrCredentialsRequest('
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

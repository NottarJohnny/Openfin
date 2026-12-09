import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to remove persisted Jellyfin session credentials from
/// `ServerCredentialsVaultService` without touching Seerr credentials or
/// cleartext UI preferences.
@immutable
final class ClearJellyfinCredentialsRequest extends BaseRequest {
  /// Creates a [ClearJellyfinCredentialsRequest].
  const ClearJellyfinCredentialsRequest({super.correlationId, super.serverId})
    : super(actionType: ResultActionType.delete);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ClearJellyfinCredentialsRequest &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(correlationId, serverId);

  @override
  String toString() {
    return 'ClearJellyfinCredentialsRequest('
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

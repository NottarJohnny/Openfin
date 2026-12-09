import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to read persisted Jellyfin session credentials from
/// `ServerCredentialsVaultService`.
@immutable
final class GetJellyfinCredentialsRequest extends BaseRequest {
  /// Creates a [GetJellyfinCredentialsRequest].
  const GetJellyfinCredentialsRequest({super.correlationId, super.serverId})
    : super(actionType: ResultActionType.fetch);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GetJellyfinCredentialsRequest &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(correlationId, serverId);

  @override
  String toString() {
    return 'GetJellyfinCredentialsRequest('
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

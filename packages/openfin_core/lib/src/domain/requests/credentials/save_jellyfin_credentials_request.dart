import 'package:meta/meta.dart';

import '../../models/credentials/jellyfin_session_credentials.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to validate, normalize, and persist passwordless
/// [JellyfinSessionCredentials] inside `ServerCredentialsVaultService`.
@immutable
final class SaveJellyfinCredentialsRequest extends BaseRequest {
  /// Creates a [SaveJellyfinCredentialsRequest] wrapping candidate
  /// [credentials].
  const SaveJellyfinCredentialsRequest({
    required this.credentials,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.update);

  /// Candidate Jellyfin session credentials to validate and persist.
  final JellyfinSessionCredentials credentials;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SaveJellyfinCredentialsRequest &&
        other.credentials == credentials &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(credentials, correlationId, serverId);

  @override
  String toString() {
    return 'SaveJellyfinCredentialsRequest('
        'credentials: $credentials, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

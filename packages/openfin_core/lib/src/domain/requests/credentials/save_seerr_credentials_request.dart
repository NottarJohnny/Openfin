import 'package:meta/meta.dart';

import '../../models/credentials/seerr_session_credentials.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to validate, normalize, and persist passwordless
/// [SeerrSessionCredentials] inside `ServerCredentialsVaultService`.
@immutable
final class SaveSeerrCredentialsRequest extends BaseRequest {
  /// Creates a [SaveSeerrCredentialsRequest] wrapping candidate [credentials].
  const SaveSeerrCredentialsRequest({
    required this.credentials,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.update);

  /// Candidate Seerr session credentials to validate and persist.
  final SeerrSessionCredentials credentials;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SaveSeerrCredentialsRequest &&
        other.credentials == credentials &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(credentials, correlationId, serverId);

  @override
  String toString() {
    return 'SaveSeerrCredentialsRequest('
        'credentials: $credentials, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

import 'package:meta/meta.dart';

import '../../models/credentials/seerr_session_credentials.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to notify a Seerr server to invalidate an active
/// session (`POST /api/v1/auth/logout`).
///
/// ### Security Invariant
/// [toString] always replaces [sessionCredential] with
/// [SeerrSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class LogoutSeerrRequest extends BaseRequest {
  /// Creates a [LogoutSeerrRequest] targeting [serverUrl].
  const LogoutSeerrRequest({
    required this.serverUrl,
    required this.sessionCredential,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.authenticate);

  /// Canonical HTTPS Seerr server base URL.
  final String serverUrl;

  /// Persisted Seerr `connect.sid=<value>` cookie header value to revoke.
  final String sessionCredential;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is LogoutSeerrRequest &&
        other.serverUrl == serverUrl &&
        other.sessionCredential == sessionCredential &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode =>
      Object.hash(serverUrl, sessionCredential, correlationId, serverId);

  @override
  String toString() {
    return 'LogoutSeerrRequest('
        'serverUrl: $serverUrl, '
        'sessionCredential: ${SeerrSessionCredentials.redactedSecretPlaceholder}, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

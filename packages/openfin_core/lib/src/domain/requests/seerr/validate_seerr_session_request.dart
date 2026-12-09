import 'package:meta/meta.dart';

import '../../models/credentials/seerr_session_credentials.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to validate an existing persisted Seerr session
/// cookie against `GET /api/v1/auth/me` and refresh server status metadata.
///
/// ### Security Invariant
/// [toString] always replaces [sessionCredential] with
/// [SeerrSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class ValidateSeerrSessionRequest extends BaseRequest {
  /// Creates a [ValidateSeerrSessionRequest] for [serverUrl] and
  /// [sessionCredential].
  const ValidateSeerrSessionRequest({
    required this.serverUrl,
    required this.sessionCredential,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.fetch);

  /// Canonical HTTPS Seerr server base URL.
  final String serverUrl;

  /// Persisted Seerr `connect.sid=<value>` cookie header value.
  final String sessionCredential;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ValidateSeerrSessionRequest &&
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
    return 'ValidateSeerrSessionRequest('
        'serverUrl: $serverUrl, '
        'sessionCredential: ${SeerrSessionCredentials.redactedSecretPlaceholder}, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

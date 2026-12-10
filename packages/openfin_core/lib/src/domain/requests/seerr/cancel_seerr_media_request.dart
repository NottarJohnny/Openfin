import 'package:meta/meta.dart';

import '../../models/credentials/seerr_session_credentials.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to cancel a pending Seerr media request via
/// `DELETE /api/v1/request/{requestId}`.
///
/// ### Security Invariant
/// [toString] always replaces [sessionCredential] with
/// [SeerrSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class CancelSeerrMediaRequest extends BaseRequest {
  /// Creates a [CancelSeerrMediaRequest].
  const CancelSeerrMediaRequest({
    required this.serverUrl,
    required this.sessionCredential,
    required this.requestId,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.delete);

  /// Canonical HTTPS Seerr server base URL.
  final String serverUrl;

  /// Persisted Seerr `connect.sid=<value>` cookie header value.
  final String sessionCredential;

  /// Numeric Seerr request identifier to cancel.
  final int requestId;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is CancelSeerrMediaRequest &&
        other.serverUrl == serverUrl &&
        other.sessionCredential == sessionCredential &&
        other.requestId == requestId &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    serverUrl,
    sessionCredential,
    requestId,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'CancelSeerrMediaRequest('
        'serverUrl: $serverUrl, '
        'sessionCredential: ${SeerrSessionCredentials.redactedSecretPlaceholder}, '
        'requestId: $requestId, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

import 'package:meta/meta.dart';

import '../../models/credentials/seerr_session_credentials.dart';
import '../base/paginated_request.dart';

/// Paginated request contract for fetching media requests strictly scoped to
/// the signed-in Seerr user (`GET /api/v1/user/{userId}/requests`).
///
/// ### Security Invariant
/// [toString] always replaces [sessionCredential] with
/// [SeerrSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class GetSeerrUserRequestsRequest extends PaginatedRequest {
  /// Creates a [GetSeerrUserRequestsRequest].
  const GetSeerrUserRequestsRequest({
    required this.serverUrl,
    required this.sessionCredential,
    required this.userId,
    required this.languageCode,
    super.page = PaginatedRequest.defaultPage,
    super.pageSize = 20,
    super.correlationId,
    super.serverId,
  });

  /// Canonical HTTPS Seerr server base URL.
  final String serverUrl;

  /// Persisted Seerr `connect.sid=<value>` cookie header value.
  final String sessionCredential;

  /// Positive numeric Seerr identifier of the signed-in user.
  final int userId;

  /// Active BCP-47 / ISO 639-1 app locale code forwarded to Seerr (`en`, `fr`).
  final String languageCode;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GetSeerrUserRequestsRequest &&
        other.serverUrl == serverUrl &&
        other.sessionCredential == sessionCredential &&
        other.userId == userId &&
        other.languageCode == languageCode &&
        other.page == page &&
        other.pageSize == pageSize &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    serverUrl,
    sessionCredential,
    userId,
    languageCode,
    page,
    pageSize,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'GetSeerrUserRequestsRequest('
        'serverUrl: $serverUrl, '
        'sessionCredential: ${SeerrSessionCredentials.redactedSecretPlaceholder}, '
        'userId: $userId, '
        'languageCode: $languageCode, '
        'page: $page, '
        'pageSize: $pageSize, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

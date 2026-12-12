import 'package:meta/meta.dart';

import '../../models/credentials/seerr_session_credentials.dart';
import '../../models/seerr/seerr_media_type.dart';
import '../base/paginated_request.dart';

/// Paginated request contract for fetching upcoming movies or TV series from
/// Seerr (`GET /api/v1/discover/movies/upcoming` or
/// `GET /api/v1/discover/tv/upcoming`).
///
/// ### Security Invariant
/// [toString] always replaces [sessionCredential] with
/// [SeerrSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class GetSeerrUpcomingMediaRequest extends PaginatedRequest {
  /// Creates a [GetSeerrUpcomingMediaRequest].
  const GetSeerrUpcomingMediaRequest({
    required this.serverUrl,
    required this.sessionCredential,
    required this.mediaType,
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

  /// Target media type (`movie` or `tv`).
  final SeerrMediaType mediaType;

  /// Active BCP-47 / ISO 639-1 app locale code forwarded to Seerr (`en`, `fr`).
  final String languageCode;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GetSeerrUpcomingMediaRequest &&
        other.serverUrl == serverUrl &&
        other.sessionCredential == sessionCredential &&
        other.mediaType == mediaType &&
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
    mediaType,
    languageCode,
    page,
    pageSize,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'GetSeerrUpcomingMediaRequest('
        'serverUrl: $serverUrl, '
        'sessionCredential: ${SeerrSessionCredentials.redactedSecretPlaceholder}, '
        'mediaType: $mediaType, '
        'languageCode: $languageCode, '
        'page: $page, '
        'pageSize: $pageSize, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

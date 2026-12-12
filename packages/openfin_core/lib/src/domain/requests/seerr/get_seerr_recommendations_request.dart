import 'package:meta/meta.dart';

import '../../models/credentials/seerr_session_credentials.dart';
import '../../models/seerr/seerr_media_type.dart';
import '../base/paginated_request.dart';

/// Paginated request contract for fetching TMDB-seeded recommendations from
/// Seerr (`GET /api/v1/movie/{tmdbId}/recommendations` or
/// `GET /api/v1/tv/{tmdbId}/recommendations`).
///
/// ### Security Invariant
/// [toString] always replaces [sessionCredential] with
/// [SeerrSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class GetSeerrRecommendationsRequest extends PaginatedRequest {
  /// Creates a [GetSeerrRecommendationsRequest].
  const GetSeerrRecommendationsRequest({
    required this.serverUrl,
    required this.sessionCredential,
    required this.mediaType,
    required this.tmdbId,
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

  /// Media type of the seed title (`movie` or `tv`).
  final SeerrMediaType mediaType;

  /// Positive numeric TMDB identifier of the seed title.
  final int tmdbId;

  /// Active BCP-47 / ISO 639-1 app locale code forwarded to Seerr (`en`, `fr`).
  final String languageCode;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GetSeerrRecommendationsRequest &&
        other.serverUrl == serverUrl &&
        other.sessionCredential == sessionCredential &&
        other.mediaType == mediaType &&
        other.tmdbId == tmdbId &&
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
    tmdbId,
    languageCode,
    page,
    pageSize,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'GetSeerrRecommendationsRequest('
        'serverUrl: $serverUrl, '
        'sessionCredential: ${SeerrSessionCredentials.redactedSecretPlaceholder}, '
        'mediaType: $mediaType, '
        'tmdbId: $tmdbId, '
        'languageCode: $languageCode, '
        'page: $page, '
        'pageSize: $pageSize, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

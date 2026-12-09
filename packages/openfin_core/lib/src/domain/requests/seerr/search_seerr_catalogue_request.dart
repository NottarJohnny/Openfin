import 'package:meta/meta.dart';

import '../../models/credentials/seerr_session_credentials.dart';
import '../../models/seerr/seerr_media_type.dart';
import '../base/paginated_request.dart';

/// Paginated request contract for full-text Seerr catalogue search
/// (`GET /api/v1/search`), optionally scoped to a single [mediaTypeFilter].
///
/// ### Security Invariant
/// [toString] always replaces [sessionCredential] with
/// [SeerrSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class SearchSeerrCatalogueRequest extends PaginatedRequest {
  /// Creates a [SearchSeerrCatalogueRequest].
  const SearchSeerrCatalogueRequest({
    required this.serverUrl,
    required this.sessionCredential,
    required this.query,
    required this.languageCode,
    this.mediaTypeFilter,
    super.page = PaginatedRequest.defaultPage,
    super.pageSize = 20,
    super.correlationId,
    super.serverId,
  });

  /// Canonical HTTPS Seerr server base URL.
  final String serverUrl;

  /// Persisted Seerr `connect.sid=<value>` cookie header value.
  final String sessionCredential;

  /// User-entered search text.
  final String query;

  /// Active BCP-47 / ISO 639-1 app locale code forwarded to Seerr (`en`, `fr`).
  final String languageCode;

  /// Optional client-side scope filter restricting returned items to movies or
  /// TV series. When `null`, both movies and TV series are returned.
  final SeerrMediaType? mediaTypeFilter;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SearchSeerrCatalogueRequest &&
        other.serverUrl == serverUrl &&
        other.sessionCredential == sessionCredential &&
        other.query == query &&
        other.languageCode == languageCode &&
        other.mediaTypeFilter == mediaTypeFilter &&
        other.page == page &&
        other.pageSize == pageSize &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    serverUrl,
    sessionCredential,
    query,
    languageCode,
    mediaTypeFilter,
    page,
    pageSize,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'SearchSeerrCatalogueRequest('
        'serverUrl: $serverUrl, '
        'sessionCredential: ${SeerrSessionCredentials.redactedSecretPlaceholder}, '
        'query: $query, '
        'languageCode: $languageCode, '
        'mediaTypeFilter: $mediaTypeFilter, '
        'page: $page, '
        'pageSize: $pageSize, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

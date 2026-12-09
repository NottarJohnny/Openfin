import 'package:meta/meta.dart';

import '../../models/credentials/seerr_session_credentials.dart';
import '../../models/seerr/seerr_catalogue_filter_criteria.dart';
import '../../models/seerr/seerr_media_type.dart';
import '../base/paginated_request.dart';

/// Paginated request contract for discovering movies or TV series from Seerr
/// (`/api/v1/discover/movies` or `/api/v1/discover/tv`) with optional sort and
/// TMDB filter criteria.
///
/// ### Security Invariant
/// [toString] always replaces [sessionCredential] with
/// [SeerrSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class DiscoverSeerrCatalogueRequest extends PaginatedRequest {
  /// Creates a [DiscoverSeerrCatalogueRequest].
  const DiscoverSeerrCatalogueRequest({
    required this.serverUrl,
    required this.sessionCredential,
    required this.mediaType,
    required this.languageCode,
    this.filters = SeerrCatalogueFilterCriteria.defaults,
    super.page = PaginatedRequest.defaultPage,
    super.pageSize = 20,
    super.correlationId,
    super.serverId,
  });

  /// Canonical HTTPS Seerr server base URL.
  final String serverUrl;

  /// Persisted Seerr `connect.sid=<value>` cookie header value.
  final String sessionCredential;

  /// Target media category (`movie` or `tv`).
  final SeerrMediaType mediaType;

  /// Active BCP-47 / ISO 639-1 app locale code forwarded to Seerr (`en`, `fr`).
  final String languageCode;

  /// Sort and TMDB discovery filter criteria applied to this query.
  final SeerrCatalogueFilterCriteria filters;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is DiscoverSeerrCatalogueRequest &&
        other.serverUrl == serverUrl &&
        other.sessionCredential == sessionCredential &&
        other.mediaType == mediaType &&
        other.languageCode == languageCode &&
        other.filters == filters &&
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
    filters,
    page,
    pageSize,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'DiscoverSeerrCatalogueRequest('
        'serverUrl: $serverUrl, '
        'sessionCredential: ${SeerrSessionCredentials.redactedSecretPlaceholder}, '
        'mediaType: $mediaType, '
        'languageCode: $languageCode, '
        'filters: $filters, '
        'page: $page, '
        'pageSize: $pageSize, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

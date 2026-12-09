import 'package:meta/meta.dart';

import '../../models/credentials/jellyfin_session_credentials.dart';
import '../../models/jellyfin/jellyfin_movie_filter_criteria.dart';
import '../base/paginated_request.dart';

/// Paginated request contract used to fetch Jellyfin movies via
/// `GET Users/{userId}/Items` combining library scope, search term, sort
/// order, genre, watched status, and favorites filters simultaneously.
///
/// ### Security Invariant
/// [toString] always replaces [accessToken] with
/// [JellyfinSessionCredentials.redactedSecretPlaceholder] (`<redacted>`) so
/// live bearer tokens are never emitted into logs or diagnostics.
@immutable
final class GetJellyfinMoviesRequest extends PaginatedRequest {
  /// Creates a [GetJellyfinMoviesRequest].
  const GetJellyfinMoviesRequest({
    required this.serverUrl,
    required this.userId,
    required this.deviceId,
    required this.accessToken,
    this.libraryId,
    this.searchQuery,
    this.filters = JellyfinMovieFilterCriteria.defaults,
    super.page = PaginatedRequest.defaultPage,
    super.pageSize = defaultMoviesPageSize,
    super.correlationId,
    super.serverId,
  });

  /// Default number of movies requested per Jellyfin page (`30`).
  static const int defaultMoviesPageSize = 30;

  /// Canonical HTTPS Jellyfin server base URL (without trailing `/`).
  final String serverUrl;

  /// Authenticated Jellyfin user identifier.
  final String userId;

  /// Stable per-installation Openfin `DeviceId` associated with [accessToken].
  final String deviceId;

  /// Persisted Jellyfin API access token.
  final String accessToken;

  /// Optional Jellyfin movie library identifier (`ParentId`). When `null`,
  /// queries span all movie libraries accessible to [userId].
  final String? libraryId;

  /// Optional search string forwarded to Jellyfin's `SearchTerm` parameter.
  final String? searchQuery;

  /// Sort and filter criteria combined natively on the Jellyfin server.
  final JellyfinMovieFilterCriteria filters;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GetJellyfinMoviesRequest &&
        other.serverUrl == serverUrl &&
        other.userId == userId &&
        other.deviceId == deviceId &&
        other.accessToken == accessToken &&
        other.libraryId == libraryId &&
        other.searchQuery == searchQuery &&
        other.filters == filters &&
        other.page == page &&
        other.pageSize == pageSize &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    serverUrl,
    userId,
    deviceId,
    accessToken,
    libraryId,
    searchQuery,
    filters,
    page,
    pageSize,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'GetJellyfinMoviesRequest('
        'serverUrl: $serverUrl, '
        'userId: $userId, '
        'deviceId: $deviceId, '
        'accessToken: ${JellyfinSessionCredentials.redactedSecretPlaceholder}, '
        'libraryId: $libraryId, '
        'searchQuery: $searchQuery, '
        'filters: $filters, '
        'page: $page, '
        'pageSize: $pageSize, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

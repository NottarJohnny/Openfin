import 'package:meta/meta.dart';

import '../../models/credentials/jellyfin_session_credentials.dart';
import '../../models/jellyfin/jellyfin_series_filter_criteria.dart';
import '../base/paginated_request.dart';

/// Paginated request contract used to fetch Jellyfin TV series via
/// `GET Users/{userId}/Items` (`IncludeItemTypes=Series`) combining library
/// scope, search term, sort order, genre, watched status, and favorites filters
/// simultaneously.
///
/// ### Security Invariant
/// [toString] always replaces [accessToken] with
/// [JellyfinSessionCredentials.redactedSecretPlaceholder] (`<redacted>`) so
/// live bearer tokens are never emitted into logs or diagnostics.
@immutable
final class GetJellyfinSeriesRequest extends PaginatedRequest {
  /// Creates a [GetJellyfinSeriesRequest].
  const GetJellyfinSeriesRequest({
    required this.serverUrl,
    required this.userId,
    required this.deviceId,
    required this.accessToken,
    this.libraryId,
    this.searchQuery,
    this.filters = JellyfinSeriesFilterCriteria.defaults,
    super.page = PaginatedRequest.defaultPage,
    super.pageSize = defaultSeriesPageSize,
    super.correlationId,
    super.serverId,
  });

  /// Default number of TV series requested per Jellyfin page (`30`).
  static const int defaultSeriesPageSize = 30;

  /// Canonical HTTPS Jellyfin server base URL (without trailing `/`).
  final String serverUrl;

  /// Authenticated Jellyfin user identifier.
  final String userId;

  /// Stable per-installation Openfin `DeviceId` associated with [accessToken].
  final String deviceId;

  /// Persisted Jellyfin API access token.
  final String accessToken;

  /// Optional Jellyfin TV library identifier (`ParentId`). When `null`,
  /// queries span all TV series libraries accessible to [userId].
  final String? libraryId;

  /// Optional search string forwarded to Jellyfin's `SearchTerm` parameter.
  final String? searchQuery;

  /// Sort and filter criteria combined natively on the Jellyfin server.
  final JellyfinSeriesFilterCriteria filters;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GetJellyfinSeriesRequest &&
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
    return 'GetJellyfinSeriesRequest('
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

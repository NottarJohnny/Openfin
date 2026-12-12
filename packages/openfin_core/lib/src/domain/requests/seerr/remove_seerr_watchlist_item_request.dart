import 'package:meta/meta.dart';

import '../../models/credentials/seerr_session_credentials.dart';
import '../../models/seerr/seerr_media_type.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to remove a title from the signed-in user's native
/// Seerr Watchlist via `DELETE /api/v1/watchlist/{tmdbId}`.
///
/// ### Security Invariant
/// [toString] always replaces [sessionCredential] with
/// [SeerrSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class RemoveSeerrWatchlistItemRequest extends BaseRequest {
  /// Creates a [RemoveSeerrWatchlistItemRequest].
  const RemoveSeerrWatchlistItemRequest({
    required this.serverUrl,
    required this.sessionCredential,
    required this.tmdbId,
    required this.mediaType,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.delete);

  /// Canonical HTTPS Seerr server base URL.
  final String serverUrl;

  /// Persisted Seerr `connect.sid=<value>` cookie header value.
  final String sessionCredential;

  /// Positive numeric TMDB identifier of the title to remove.
  final int tmdbId;

  /// Media type (`movie` or `tv`) used for client-side cache synchronization.
  final SeerrMediaType mediaType;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is RemoveSeerrWatchlistItemRequest &&
        other.serverUrl == serverUrl &&
        other.sessionCredential == sessionCredential &&
        other.tmdbId == tmdbId &&
        other.mediaType == mediaType &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    serverUrl,
    sessionCredential,
    tmdbId,
    mediaType,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'RemoveSeerrWatchlistItemRequest('
        'serverUrl: $serverUrl, '
        'sessionCredential: ${SeerrSessionCredentials.redactedSecretPlaceholder}, '
        'tmdbId: $tmdbId, '
        'mediaType: $mediaType, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

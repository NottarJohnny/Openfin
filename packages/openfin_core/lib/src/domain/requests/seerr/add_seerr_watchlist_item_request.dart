import 'package:meta/meta.dart';

import '../../models/credentials/seerr_session_credentials.dart';
import '../../models/seerr/seerr_media_type.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to add a title to the signed-in user's native Seerr
/// Watchlist via `POST /api/v1/watchlist`.
///
/// ### Security Invariant
/// [toString] always replaces [sessionCredential] with
/// [SeerrSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class AddSeerrWatchlistItemRequest extends BaseRequest {
  /// Creates an [AddSeerrWatchlistItemRequest].
  const AddSeerrWatchlistItemRequest({
    required this.serverUrl,
    required this.sessionCredential,
    required this.tmdbId,
    required this.mediaType,
    required this.title,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.create);

  /// Canonical HTTPS Seerr server base URL.
  final String serverUrl;

  /// Persisted Seerr `connect.sid=<value>` cookie header value.
  final String sessionCredential;

  /// Positive numeric TMDB identifier of the title to add.
  final int tmdbId;

  /// Media type (`movie` or `tv`).
  final SeerrMediaType mediaType;

  /// Localized display title required by Seerr's `POST /api/v1/watchlist`
  /// payload.
  final String title;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is AddSeerrWatchlistItemRequest &&
        other.serverUrl == serverUrl &&
        other.sessionCredential == sessionCredential &&
        other.tmdbId == tmdbId &&
        other.mediaType == mediaType &&
        other.title == title &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    serverUrl,
    sessionCredential,
    tmdbId,
    mediaType,
    title,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'AddSeerrWatchlistItemRequest('
        'serverUrl: $serverUrl, '
        'sessionCredential: ${SeerrSessionCredentials.redactedSecretPlaceholder}, '
        'tmdbId: $tmdbId, '
        'mediaType: $mediaType, '
        'title: $title, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

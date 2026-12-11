import 'package:meta/meta.dart';

import '../../models/credentials/seerr_session_credentials.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to fetch full movie details from Seerr via
/// `GET /api/v1/movie/{tmdbId}`.
///
/// ### Security Invariant
/// [toString] always replaces [sessionCredential] with
/// [SeerrSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class GetSeerrMovieDetailRequest extends BaseRequest {
  /// Creates a [GetSeerrMovieDetailRequest].
  const GetSeerrMovieDetailRequest({
    required this.serverUrl,
    required this.sessionCredential,
    required this.tmdbId,
    required this.languageCode,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.fetch);

  /// Canonical HTTPS Seerr server base URL.
  final String serverUrl;

  /// Persisted Seerr `connect.sid=<value>` cookie header value.
  final String sessionCredential;

  /// Numeric TMDB movie identifier.
  final int tmdbId;

  /// Active BCP-47 / ISO 639-1 locale code forwarded to Seerr (`en`, `fr`).
  final String languageCode;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GetSeerrMovieDetailRequest &&
        other.serverUrl == serverUrl &&
        other.sessionCredential == sessionCredential &&
        other.tmdbId == tmdbId &&
        other.languageCode == languageCode &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    serverUrl,
    sessionCredential,
    tmdbId,
    languageCode,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'GetSeerrMovieDetailRequest('
        'serverUrl: $serverUrl, '
        'sessionCredential: ${SeerrSessionCredentials.redactedSecretPlaceholder}, '
        'tmdbId: $tmdbId, '
        'languageCode: $languageCode, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

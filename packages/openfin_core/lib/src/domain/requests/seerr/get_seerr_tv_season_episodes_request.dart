import 'package:meta/meta.dart';

import '../../models/credentials/seerr_session_credentials.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to fetch episodes for a specific Seerr TV season via
/// `GET /api/v1/tv/{tmdbId}/season/{seasonNumber}`.
///
/// ### Security Invariant
/// [toString] always replaces [sessionCredential] with
/// [SeerrSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class GetSeerrTvSeasonEpisodesRequest extends BaseRequest {
  /// Creates a [GetSeerrTvSeasonEpisodesRequest].
  const GetSeerrTvSeasonEpisodesRequest({
    required this.serverUrl,
    required this.sessionCredential,
    required this.tmdbId,
    required this.seasonNumber,
    required this.languageCode,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.fetch);

  /// Canonical HTTPS Seerr server base URL.
  final String serverUrl;

  /// Persisted Seerr `connect.sid=<value>` cookie header value.
  final String sessionCredential;

  /// Numeric TMDB TV series identifier.
  final int tmdbId;

  /// Numeric season index (`0` denotes `Specials`).
  final int seasonNumber;

  /// Active BCP-47 / ISO 639-1 locale code forwarded to Seerr (`en`, `fr`).
  final String languageCode;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GetSeerrTvSeasonEpisodesRequest &&
        other.serverUrl == serverUrl &&
        other.sessionCredential == sessionCredential &&
        other.tmdbId == tmdbId &&
        other.seasonNumber == seasonNumber &&
        other.languageCode == languageCode &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    serverUrl,
    sessionCredential,
    tmdbId,
    seasonNumber,
    languageCode,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'GetSeerrTvSeasonEpisodesRequest('
        'serverUrl: $serverUrl, '
        'sessionCredential: ${SeerrSessionCredentials.redactedSecretPlaceholder}, '
        'tmdbId: $tmdbId, '
        'seasonNumber: $seasonNumber, '
        'languageCode: $languageCode, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

import 'package:meta/meta.dart';

import '../../models/credentials/seerr_session_credentials.dart';
import '../../models/seerr/seerr_media_type.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract for fetching localized TMDB movie or TV series genres from
/// Seerr (`GET /api/v1/genres/movie` or `GET /api/v1/genres/tv`).
///
/// ### Security Invariant
/// [toString] always replaces [sessionCredential] with
/// [SeerrSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class GetSeerrGenresRequest extends BaseRequest {
  /// Creates a [GetSeerrGenresRequest].
  const GetSeerrGenresRequest({
    required this.serverUrl,
    required this.sessionCredential,
    required this.mediaType,
    required this.languageCode,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.fetch);

  /// Canonical HTTPS Seerr server base URL.
  final String serverUrl;

  /// Persisted Seerr `connect.sid=<value>` cookie header value.
  final String sessionCredential;

  /// Target media category (`movie` or `tv`) whose genre list is requested.
  final SeerrMediaType mediaType;

  /// Active BCP-47 / ISO 639-1 app locale code forwarded to Seerr (`en`, `fr`).
  final String languageCode;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GetSeerrGenresRequest &&
        other.serverUrl == serverUrl &&
        other.sessionCredential == sessionCredential &&
        other.mediaType == mediaType &&
        other.languageCode == languageCode &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    serverUrl,
    sessionCredential,
    mediaType,
    languageCode,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'GetSeerrGenresRequest('
        'serverUrl: $serverUrl, '
        'sessionCredential: ${SeerrSessionCredentials.redactedSecretPlaceholder}, '
        'mediaType: $mediaType, '
        'languageCode: $languageCode, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

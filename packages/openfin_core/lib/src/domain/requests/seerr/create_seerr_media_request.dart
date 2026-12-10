import 'package:meta/meta.dart';

import '../../models/credentials/seerr_session_credentials.dart';
import '../../models/seerr/seerr_media_type.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to submit a new movie or TV series media request in
/// Seerr via `POST /api/v1/request`.
///
/// Optional advanced fields ([arrServerId], [profileId], [rootFolder]) may be
/// omitted when the authenticated user lacks `REQUEST_ADVANCED` permission or
/// prefers Seerr's configured defaults.
///
/// ### Security Invariant
/// [toString] always replaces [sessionCredential] with
/// [SeerrSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class CreateSeerrMediaRequest extends BaseRequest {
  /// Creates a [CreateSeerrMediaRequest].
  CreateSeerrMediaRequest({
    required this.serverUrl,
    required this.sessionCredential,
    required this.mediaType,
    required this.tmdbId,
    this.is4k = false,
    this.arrServerId,
    this.profileId,
    this.rootFolder,
    Iterable<int>? seasons,
    super.correlationId,
    super.serverId,
  }) : seasons = seasons != null ? List<int>.unmodifiable(seasons) : null,
       super(actionType: ResultActionType.create);

  /// Canonical HTTPS Seerr server base URL.
  final String serverUrl;

  /// Persisted Seerr `connect.sid=<value>` cookie header value.
  final String sessionCredential;

  /// Target media category (`movie` or `tv`).
  final SeerrMediaType mediaType;

  /// Numeric TMDB identifier of the requested title.
  final int tmdbId;

  /// Whether to submit this request as a 4K request.
  final bool is4k;

  /// Optional target Radarr/Sonarr server identifier (`serverId` in Seerr API).
  final int? arrServerId;

  /// Optional target Radarr/Sonarr quality profile identifier.
  final int? profileId;

  /// Optional target Radarr/Sonarr root folder path.
  final String? rootFolder;

  /// Optional unmodifiable list of TV season numbers to request (omitted for
  /// movies).
  final List<int>? seasons;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is CreateSeerrMediaRequest &&
        other.serverUrl == serverUrl &&
        other.sessionCredential == sessionCredential &&
        other.mediaType == mediaType &&
        other.tmdbId == tmdbId &&
        other.is4k == is4k &&
        other.arrServerId == arrServerId &&
        other.profileId == profileId &&
        other.rootFolder == rootFolder &&
        _areOptionalIntListsEqual(other.seasons, seasons) &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    serverUrl,
    sessionCredential,
    mediaType,
    tmdbId,
    is4k,
    arrServerId,
    profileId,
    rootFolder,
    seasons == null ? null : Object.hashAll(seasons!),
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'CreateSeerrMediaRequest('
        'serverUrl: $serverUrl, '
        'sessionCredential: ${SeerrSessionCredentials.redactedSecretPlaceholder}, '
        'mediaType: $mediaType, '
        'tmdbId: $tmdbId, '
        'is4k: $is4k, '
        'arrServerId: $arrServerId, '
        'profileId: $profileId, '
        'rootFolder: $rootFolder, '
        'seasons: $seasons'
        ')';
  }

  static bool _areOptionalIntListsEqual(List<int>? first, List<int>? second) {
    if (identical(first, second)) {
      return true;
    }
    if (first == null || second == null || first.length != second.length) {
      return false;
    }
    for (int index = 0; index < first.length; index += 1) {
      if (first[index] != second[index]) {
        return false;
      }
    }
    return true;
  }
}

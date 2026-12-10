import 'package:meta/meta.dart';

import '../../models/credentials/jellyfin_session_credentials.dart';
import '../../models/seerr/seerr_media_type.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to locate a Jellyfin movie or TV series matching a
/// Seerr item's TMDB or IMDb external identifier (`AnyProviderIdEquals`).
///
/// ### Security Invariant
/// [toString] always replaces [accessToken] with
/// [JellyfinSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class FindJellyfinItemByExternalIdsRequest extends BaseRequest {
  /// Creates a [FindJellyfinItemByExternalIdsRequest].
  const FindJellyfinItemByExternalIdsRequest({
    required this.serverUrl,
    required this.userId,
    required this.deviceId,
    required this.accessToken,
    required this.mediaType,
    required this.tmdbId,
    this.imdbId,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.fetch);

  /// Canonical HTTPS Jellyfin server base URL (without trailing `/`).
  final String serverUrl;

  /// Authenticated Jellyfin user identifier.
  final String userId;

  /// Stable per-installation Openfin `DeviceId` associated with [accessToken].
  final String deviceId;

  /// Persisted Jellyfin API access token.
  final String accessToken;

  /// Whether to match against Jellyfin `Movie` or `Series` items.
  final SeerrMediaType mediaType;

  /// Numeric TMDB identifier (`tmdb.<tmdbId>`).
  final int tmdbId;

  /// Optional IMDb identifier (`imdb.<imdbId>`, for example `tt1375666`).
  final String? imdbId;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is FindJellyfinItemByExternalIdsRequest &&
        other.serverUrl == serverUrl &&
        other.userId == userId &&
        other.deviceId == deviceId &&
        other.accessToken == accessToken &&
        other.mediaType == mediaType &&
        other.tmdbId == tmdbId &&
        other.imdbId == imdbId &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    serverUrl,
    userId,
    deviceId,
    accessToken,
    mediaType,
    tmdbId,
    imdbId,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'FindJellyfinItemByExternalIdsRequest('
        'serverUrl: $serverUrl, '
        'userId: $userId, '
        'deviceId: $deviceId, '
        'accessToken: ${JellyfinSessionCredentials.redactedSecretPlaceholder}, '
        'mediaType: $mediaType, '
        'tmdbId: $tmdbId, '
        'imdbId: $imdbId, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

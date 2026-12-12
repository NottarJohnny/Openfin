import 'package:meta/meta.dart';

import '../../models/credentials/jellyfin_session_credentials.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to fetch recent watched and favorite titles with valid
/// TMDB identifiers from Jellyfin so Seerr can generate contextualized
/// recommendations.
///
/// ### Security Invariant
/// [toString] always replaces [accessToken] with
/// [JellyfinSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class GetJellyfinRecommendationSeedsRequest extends BaseRequest {
  /// Creates a [GetJellyfinRecommendationSeedsRequest].
  const GetJellyfinRecommendationSeedsRequest({
    required this.serverUrl,
    required this.userId,
    required this.deviceId,
    required this.accessToken,
    this.limit = defaultSeedLimit,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.fetch);

  /// Default maximum number of candidate recommendation seeds to return.
  static const int defaultSeedLimit = 8;

  /// Canonical HTTPS Jellyfin server base URL (without trailing `/`).
  final String serverUrl;

  /// Authenticated Jellyfin user identifier.
  final String userId;

  /// Stable per-installation Openfin `DeviceId` associated with [accessToken].
  final String deviceId;

  /// Persisted Jellyfin API access token.
  final String accessToken;

  /// Maximum number of deduplicated candidate seeds to fetch.
  final int limit;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GetJellyfinRecommendationSeedsRequest &&
        other.serverUrl == serverUrl &&
        other.userId == userId &&
        other.deviceId == deviceId &&
        other.accessToken == accessToken &&
        other.limit == limit &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    serverUrl,
    userId,
    deviceId,
    accessToken,
    limit,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'GetJellyfinRecommendationSeedsRequest('
        'serverUrl: $serverUrl, '
        'userId: $userId, '
        'deviceId: $deviceId, '
        'accessToken: ${JellyfinSessionCredentials.redactedSecretPlaceholder}, '
        'limit: $limit, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

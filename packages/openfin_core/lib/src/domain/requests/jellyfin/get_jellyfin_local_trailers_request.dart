import 'package:meta/meta.dart';

import '../../models/credentials/jellyfin_session_credentials.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to fetch server-hosted local trailers for a Jellyfin
/// movie or series via `GET Users/{userId}/Items/{itemId}/LocalTrailers`.
///
/// ### Security Invariant
/// [toString] always replaces [accessToken] with
/// [JellyfinSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class GetJellyfinLocalTrailersRequest extends BaseRequest {
  /// Creates a [GetJellyfinLocalTrailersRequest].
  const GetJellyfinLocalTrailersRequest({
    required this.serverUrl,
    required this.userId,
    required this.deviceId,
    required this.accessToken,
    required this.itemId,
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

  /// Target Jellyfin movie or series identifier.
  final String itemId;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GetJellyfinLocalTrailersRequest &&
        other.serverUrl == serverUrl &&
        other.userId == userId &&
        other.deviceId == deviceId &&
        other.accessToken == accessToken &&
        other.itemId == itemId &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    serverUrl,
    userId,
    deviceId,
    accessToken,
    itemId,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'GetJellyfinLocalTrailersRequest('
        'serverUrl: $serverUrl, '
        'userId: $userId, '
        'deviceId: $deviceId, '
        'accessToken: ${JellyfinSessionCredentials.redactedSecretPlaceholder}, '
        'itemId: $itemId, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

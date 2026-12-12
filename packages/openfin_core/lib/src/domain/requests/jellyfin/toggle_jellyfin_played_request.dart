import 'package:meta/meta.dart';

import '../../models/credentials/jellyfin_session_credentials.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to mark or unmark a Jellyfin movie, series, season, or
/// episode as played via `POST` or `DELETE Users/{userId}/PlayedItems/{itemId}`.
///
/// ### Security Invariant
/// [toString] always replaces [accessToken] with
/// [JellyfinSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class ToggleJellyfinPlayedRequest extends BaseRequest {
  /// Creates a [ToggleJellyfinPlayedRequest].
  const ToggleJellyfinPlayedRequest({
    required this.serverUrl,
    required this.userId,
    required this.deviceId,
    required this.accessToken,
    required this.itemId,
    required this.isPlayed,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.update);

  /// Canonical HTTPS Jellyfin server base URL (without trailing `/`).
  final String serverUrl;

  /// Authenticated Jellyfin user identifier.
  final String userId;

  /// Stable per-installation Openfin `DeviceId` associated with [accessToken].
  final String deviceId;

  /// Persisted Jellyfin API access token.
  final String accessToken;

  /// Target Jellyfin movie, series, season, or episode identifier.
  ///
  /// Passing a Jellyfin season ID marks or unmarks all released episodes within
  /// that season server-side.
  final String itemId;

  /// Target played state (`true` to mark watched, `false` to mark unwatched).
  final bool isPlayed;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ToggleJellyfinPlayedRequest &&
        other.serverUrl == serverUrl &&
        other.userId == userId &&
        other.deviceId == deviceId &&
        other.accessToken == accessToken &&
        other.itemId == itemId &&
        other.isPlayed == isPlayed &&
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
    isPlayed,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'ToggleJellyfinPlayedRequest('
        'serverUrl: $serverUrl, '
        'userId: $userId, '
        'deviceId: $deviceId, '
        'accessToken: ${JellyfinSessionCredentials.redactedSecretPlaceholder}, '
        'itemId: $itemId, '
        'isPlayed: $isPlayed, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

import 'package:meta/meta.dart';

import '../../models/credentials/jellyfin_session_credentials.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to mark or unmark a Jellyfin item as favorite via
/// `POST` or `DELETE Users/{userId}/FavoriteItems/{itemId}`.
///
/// ### Security Invariant
/// [toString] always replaces [accessToken] with
/// [JellyfinSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class ToggleJellyfinFavoriteRequest extends BaseRequest {
  /// Creates a [ToggleJellyfinFavoriteRequest].
  const ToggleJellyfinFavoriteRequest({
    required this.serverUrl,
    required this.userId,
    required this.deviceId,
    required this.accessToken,
    required this.itemId,
    required this.isFavorite,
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

  /// Target Jellyfin item identifier.
  final String itemId;

  /// Target favorite state (`true` to add favorite, `false` to remove).
  final bool isFavorite;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ToggleJellyfinFavoriteRequest &&
        other.serverUrl == serverUrl &&
        other.userId == userId &&
        other.deviceId == deviceId &&
        other.accessToken == accessToken &&
        other.itemId == itemId &&
        other.isFavorite == isFavorite &&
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
    isFavorite,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'ToggleJellyfinFavoriteRequest('
        'serverUrl: $serverUrl, '
        'userId: $userId, '
        'deviceId: $deviceId, '
        'accessToken: ${JellyfinSessionCredentials.redactedSecretPlaceholder}, '
        'itemId: $itemId, '
        'isFavorite: $isFavorite, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

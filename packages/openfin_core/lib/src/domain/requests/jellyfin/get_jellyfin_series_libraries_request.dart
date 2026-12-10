import 'package:meta/meta.dart';

import '../../models/credentials/jellyfin_session_credentials.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to fetch the authenticated user's Jellyfin TV series
/// libraries via `GET Users/{userId}/Views`.
///
/// ### Security Invariant
/// [toString] always replaces [accessToken] with
/// [JellyfinSessionCredentials.redactedSecretPlaceholder] (`<redacted>`) so
/// live bearer tokens are never emitted into logs or diagnostics.
@immutable
final class GetJellyfinSeriesLibrariesRequest extends BaseRequest {
  /// Creates a [GetJellyfinSeriesLibrariesRequest].
  const GetJellyfinSeriesLibrariesRequest({
    required this.serverUrl,
    required this.userId,
    required this.deviceId,
    required this.accessToken,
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

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GetJellyfinSeriesLibrariesRequest &&
        other.serverUrl == serverUrl &&
        other.userId == userId &&
        other.deviceId == deviceId &&
        other.accessToken == accessToken &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    serverUrl,
    userId,
    deviceId,
    accessToken,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'GetJellyfinSeriesLibrariesRequest('
        'serverUrl: $serverUrl, '
        'userId: $userId, '
        'deviceId: $deviceId, '
        'accessToken: ${JellyfinSessionCredentials.redactedSecretPlaceholder}, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

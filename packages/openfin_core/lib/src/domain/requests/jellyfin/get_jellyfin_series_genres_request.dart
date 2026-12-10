import 'package:meta/meta.dart';

import '../../models/credentials/jellyfin_session_credentials.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to fetch available Jellyfin TV series genres via
/// `GET Genres` (`IncludeItemTypes=Series`), optionally scoped to a single
/// TV library [libraryId].
///
/// ### Security Invariant
/// [toString] always replaces [accessToken] with
/// [JellyfinSessionCredentials.redactedSecretPlaceholder] (`<redacted>`) so
/// live bearer tokens are never emitted into logs or diagnostics.
@immutable
final class GetJellyfinSeriesGenresRequest extends BaseRequest {
  /// Creates a [GetJellyfinSeriesGenresRequest].
  const GetJellyfinSeriesGenresRequest({
    required this.serverUrl,
    required this.userId,
    required this.deviceId,
    required this.accessToken,
    this.libraryId,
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

  /// Optional Jellyfin TV series library identifier (`ParentId`). When `null`,
  /// genres are resolved across all TV series libraries accessible to [userId].
  final String? libraryId;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GetJellyfinSeriesGenresRequest &&
        other.serverUrl == serverUrl &&
        other.userId == userId &&
        other.deviceId == deviceId &&
        other.accessToken == accessToken &&
        other.libraryId == libraryId &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    serverUrl,
    userId,
    deviceId,
    accessToken,
    libraryId,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'GetJellyfinSeriesGenresRequest('
        'serverUrl: $serverUrl, '
        'userId: $userId, '
        'deviceId: $deviceId, '
        'accessToken: ${JellyfinSessionCredentials.redactedSecretPlaceholder}, '
        'libraryId: $libraryId, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

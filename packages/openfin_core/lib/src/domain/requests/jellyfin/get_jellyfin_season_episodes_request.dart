import 'package:meta/meta.dart';

import '../../models/credentials/jellyfin_session_credentials.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to fetch episodes for a specific Jellyfin season via
/// `GET Shows/{seriesId}/Episodes`.
///
/// ### Security Invariant
/// [toString] always replaces [accessToken] with
/// [JellyfinSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class GetJellyfinSeasonEpisodesRequest extends BaseRequest {
  /// Creates a [GetJellyfinSeasonEpisodesRequest].
  const GetJellyfinSeasonEpisodesRequest({
    required this.serverUrl,
    required this.userId,
    required this.deviceId,
    required this.accessToken,
    required this.seriesId,
    required this.seasonId,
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

  /// Parent Jellyfin TV series identifier.
  final String seriesId;

  /// Target Jellyfin season identifier (`SeasonId` query parameter).
  final String seasonId;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GetJellyfinSeasonEpisodesRequest &&
        other.serverUrl == serverUrl &&
        other.userId == userId &&
        other.deviceId == deviceId &&
        other.accessToken == accessToken &&
        other.seriesId == seriesId &&
        other.seasonId == seasonId &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    serverUrl,
    userId,
    deviceId,
    accessToken,
    seriesId,
    seasonId,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'GetJellyfinSeasonEpisodesRequest('
        'serverUrl: $serverUrl, '
        'userId: $userId, '
        'deviceId: $deviceId, '
        'accessToken: ${JellyfinSessionCredentials.redactedSecretPlaceholder}, '
        'seriesId: $seriesId, '
        'seasonId: $seasonId, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

import 'package:meta/meta.dart';

import '../../models/credentials/jellyfin_session_credentials.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to resolve the next eligible TV episode for Up Next
/// and Auto-Play continuity, including cross-season `S(N+1)E01` transitions
/// while skipping Specials (`S00`) and unreleased/virtual items.
///
/// ### Security Invariant
/// [toString] always replaces [accessToken] with
/// [JellyfinSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class GetJellyfinNextEpisodeRequest extends BaseRequest {
  /// Creates a [GetJellyfinNextEpisodeRequest].
  const GetJellyfinNextEpisodeRequest({
    required this.serverUrl,
    required this.userId,
    required this.deviceId,
    required this.accessToken,
    required this.seriesId,
    required this.currentEpisodeId,
    this.currentSeasonNumber,
    this.currentEpisodeNumber,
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

  /// Currently playing Jellyfin episode identifier.
  final String currentEpisodeId;

  /// Optional season number of the currently playing episode.
  final int? currentSeasonNumber;

  /// Optional episode number of the currently playing episode.
  final int? currentEpisodeNumber;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GetJellyfinNextEpisodeRequest &&
        other.serverUrl == serverUrl &&
        other.userId == userId &&
        other.deviceId == deviceId &&
        other.accessToken == accessToken &&
        other.seriesId == seriesId &&
        other.currentEpisodeId == currentEpisodeId &&
        other.currentSeasonNumber == currentSeasonNumber &&
        other.currentEpisodeNumber == currentEpisodeNumber &&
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
    currentEpisodeId,
    currentSeasonNumber,
    currentEpisodeNumber,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'GetJellyfinNextEpisodeRequest('
        'serverUrl: $serverUrl, '
        'userId: $userId, '
        'deviceId: $deviceId, '
        'accessToken: ${JellyfinSessionCredentials.redactedSecretPlaceholder}, '
        'seriesId: $seriesId, '
        'currentEpisodeId: $currentEpisodeId, '
        'currentSeasonNumber: $currentSeasonNumber, '
        'currentEpisodeNumber: $currentEpisodeNumber'
        ')';
  }
}

import 'package:meta/meta.dart';

import '../../models/credentials/jellyfin_session_credentials.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to report playback termination to Jellyfin via
/// `POST Sessions/Playing/Stopped`.
///
/// ### Security Invariant
/// [toString] always replaces [accessToken] with
/// [JellyfinSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class ReportJellyfinPlaybackStoppedRequest extends BaseRequest {
  /// Creates a [ReportJellyfinPlaybackStoppedRequest].
  const ReportJellyfinPlaybackStoppedRequest({
    required this.serverUrl,
    required this.userId,
    required this.deviceId,
    required this.accessToken,
    required this.itemId,
    required this.mediaSourceId,
    required this.playSessionId,
    required this.positionTicks,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.command);

  /// Canonical HTTPS Jellyfin server base URL (without trailing `/`).
  final String serverUrl;

  /// Authenticated Jellyfin user identifier.
  final String userId;

  /// Stable per-installation Openfin `DeviceId` associated with [accessToken].
  final String deviceId;

  /// Persisted Jellyfin API access token.
  final String accessToken;

  /// Active Jellyfin movie or episode identifier.
  final String itemId;

  /// Active media source identifier from `PlaybackInfo`.
  final String mediaSourceId;

  /// Play session identifier returned by `PlaybackInfo`.
  final String playSessionId;

  /// Final playback timestamp in Jellyfin ticks at exit or completion.
  final int positionTicks;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ReportJellyfinPlaybackStoppedRequest &&
        other.serverUrl == serverUrl &&
        other.userId == userId &&
        other.deviceId == deviceId &&
        other.accessToken == accessToken &&
        other.itemId == itemId &&
        other.mediaSourceId == mediaSourceId &&
        other.playSessionId == playSessionId &&
        other.positionTicks == positionTicks &&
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
    mediaSourceId,
    playSessionId,
    positionTicks,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'ReportJellyfinPlaybackStoppedRequest('
        'serverUrl: $serverUrl, '
        'userId: $userId, '
        'deviceId: $deviceId, '
        'accessToken: ${JellyfinSessionCredentials.redactedSecretPlaceholder}, '
        'itemId: $itemId, '
        'playSessionId: $playSessionId, '
        'positionTicks: $positionTicks'
        ')';
  }
}

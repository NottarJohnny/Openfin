import 'package:meta/meta.dart';

import '../../models/credentials/jellyfin_session_credentials.dart';
import '../../models/jellyfin/jellyfin_playback_method.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to report playback start to Jellyfin via
/// `POST Sessions/Playing`.
///
/// ### Security Invariant
/// [toString] always replaces [accessToken] with
/// [JellyfinSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class ReportJellyfinPlaybackStartRequest extends BaseRequest {
  /// Creates a [ReportJellyfinPlaybackStartRequest].
  const ReportJellyfinPlaybackStartRequest({
    required this.serverUrl,
    required this.userId,
    required this.deviceId,
    required this.accessToken,
    required this.itemId,
    required this.mediaSourceId,
    required this.playSessionId,
    required this.positionTicks,
    required this.playMethod,
    this.audioStreamIndex,
    this.subtitleStreamIndex,
    this.isPaused = false,
    this.canSeek = true,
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

  /// Starting playback timestamp in Jellyfin ticks.
  final int positionTicks;

  /// Active stream delivery method (`DirectPlay`, `DirectStream`, `Transcode`).
  final JellyfinPlaybackMethod playMethod;

  /// Optional active audio stream index reported for per-user session memory.
  final int? audioStreamIndex;

  /// Optional active subtitle stream index (`-1` when subtitles are Off).
  final int? subtitleStreamIndex;

  /// Whether playback starts in a paused state.
  final bool isPaused;

  /// Whether the active stream supports seeking.
  final bool canSeek;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ReportJellyfinPlaybackStartRequest &&
        other.serverUrl == serverUrl &&
        other.userId == userId &&
        other.deviceId == deviceId &&
        other.accessToken == accessToken &&
        other.itemId == itemId &&
        other.mediaSourceId == mediaSourceId &&
        other.playSessionId == playSessionId &&
        other.positionTicks == positionTicks &&
        other.playMethod == playMethod &&
        other.audioStreamIndex == audioStreamIndex &&
        other.subtitleStreamIndex == subtitleStreamIndex &&
        other.isPaused == isPaused &&
        other.canSeek == canSeek &&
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
    playMethod,
    audioStreamIndex,
    subtitleStreamIndex,
    isPaused,
    canSeek,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'ReportJellyfinPlaybackStartRequest('
        'serverUrl: $serverUrl, '
        'userId: $userId, '
        'deviceId: $deviceId, '
        'accessToken: ${JellyfinSessionCredentials.redactedSecretPlaceholder}, '
        'itemId: $itemId, '
        'mediaSourceId: $mediaSourceId, '
        'playSessionId: $playSessionId, '
        'positionTicks: $positionTicks, '
        'playMethod: $playMethod'
        ')';
  }
}

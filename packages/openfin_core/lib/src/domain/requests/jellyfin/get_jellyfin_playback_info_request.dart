import 'package:meta/meta.dart';

import '../../models/credentials/jellyfin_session_credentials.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to negotiate Direct Play, Direct Stream, or HLS
/// transcoding stream parameters via `POST Items/{itemId}/PlaybackInfo`.
///
/// Includes optional [mediaSourceId] and [maxStreamingBitrate] fields prepared
/// for dynamic quality & multi-version selection (`#35`).
///
/// ### Security Invariant
/// [toString] always replaces [accessToken] with
/// [JellyfinSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class GetJellyfinPlaybackInfoRequest extends BaseRequest {
  /// Creates a [GetJellyfinPlaybackInfoRequest].
  const GetJellyfinPlaybackInfoRequest({
    required this.serverUrl,
    required this.userId,
    required this.deviceId,
    required this.accessToken,
    required this.itemId,
    this.startTimeTicks = 0,
    this.audioStreamIndex,
    this.subtitleStreamIndex,
    this.mediaSourceId,
    this.maxStreamingBitrate,
    this.maxVideoHeight,
    this.forceTranscoding = false,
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

  /// Target Jellyfin movie or episode identifier.
  final String itemId;

  /// Requested start playback position in Jellyfin ticks (`0` for start).
  final int startTimeTicks;

  /// Optional preferred audio stream index for server-side selection or HLS
  /// renegotiation.
  final int? audioStreamIndex;

  /// Optional preferred subtitle stream index (`-1` explicitly disables
  /// subtitles during HLS renegotiation).
  final int? subtitleStreamIndex;

  /// Optional explicit Jellyfin media source identifier (prepared for `#35`).
  final String? mediaSourceId;

  /// Optional maximum streaming bitrate in bits per second (`#35`).
  final int? maxStreamingBitrate;

  /// Optional maximum target video height in pixels (for example `1080`, `720`)
  /// used to constrain server-side HLS transcoding resolution alongside
  /// [maxStreamingBitrate].
  final int? maxVideoHeight;

  /// When `true`, instructs Jellyfin to disable Direct Play / Direct Stream
  /// and return an HLS transcoding URL (automatic fallback when Direct Play
  /// fails to initialize).
  final bool forceTranscoding;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GetJellyfinPlaybackInfoRequest &&
        other.serverUrl == serverUrl &&
        other.userId == userId &&
        other.deviceId == deviceId &&
        other.accessToken == accessToken &&
        other.itemId == itemId &&
        other.startTimeTicks == startTimeTicks &&
        other.audioStreamIndex == audioStreamIndex &&
        other.subtitleStreamIndex == subtitleStreamIndex &&
        other.mediaSourceId == mediaSourceId &&
        other.maxStreamingBitrate == maxStreamingBitrate &&
        other.maxVideoHeight == maxVideoHeight &&
        other.forceTranscoding == forceTranscoding &&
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
    startTimeTicks,
    audioStreamIndex,
    subtitleStreamIndex,
    mediaSourceId,
    maxStreamingBitrate,
    maxVideoHeight,
    forceTranscoding,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'GetJellyfinPlaybackInfoRequest('
        'serverUrl: $serverUrl, '
        'userId: $userId, '
        'deviceId: $deviceId, '
        'accessToken: ${JellyfinSessionCredentials.redactedSecretPlaceholder}, '
        'itemId: $itemId, '
        'startTimeTicks: $startTimeTicks, '
        'audioStreamIndex: $audioStreamIndex, '
        'subtitleStreamIndex: $subtitleStreamIndex, '
        'mediaSourceId: $mediaSourceId, '
        'maxStreamingBitrate: $maxStreamingBitrate, '
        'maxVideoHeight: $maxVideoHeight, '
        'forceTranscoding: $forceTranscoding'
        ')';
  }
}

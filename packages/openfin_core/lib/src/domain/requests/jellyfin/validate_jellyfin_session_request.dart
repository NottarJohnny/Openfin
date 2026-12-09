import 'package:meta/meta.dart';

import '../../models/credentials/jellyfin_session_credentials.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to validate a persisted Jellyfin session via
/// `GET /Users/Me` and `GET /System/Info/Public`.
///
/// ### Security Invariant
/// [toString] always replaces [accessToken] with
/// [JellyfinSessionCredentials.redactedSecretPlaceholder] (`<redacted>`) so
/// live bearer tokens are never emitted into logs or diagnostics.
@immutable
final class ValidateJellyfinSessionRequest extends BaseRequest {
  /// Creates a [ValidateJellyfinSessionRequest].
  const ValidateJellyfinSessionRequest({
    required this.serverUrl,
    required this.accessToken,
    required this.deviceId,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.fetch);

  /// Canonical HTTPS Jellyfin server base URL (without trailing `/`).
  final String serverUrl;

  /// Persisted Jellyfin API access token.
  final String accessToken;

  /// Stable per-installation Openfin `DeviceId` associated with [accessToken].
  final String deviceId;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ValidateJellyfinSessionRequest &&
        other.serverUrl == serverUrl &&
        other.accessToken == accessToken &&
        other.deviceId == deviceId &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode =>
      Object.hash(serverUrl, accessToken, deviceId, correlationId, serverId);

  @override
  String toString() {
    return 'ValidateJellyfinSessionRequest('
        'serverUrl: $serverUrl, '
        'accessToken: ${JellyfinSessionCredentials.redactedSecretPlaceholder}, '
        'deviceId: $deviceId, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

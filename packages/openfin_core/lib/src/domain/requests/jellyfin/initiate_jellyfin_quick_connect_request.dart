import 'package:meta/meta.dart';

import '../../models/credentials/openfin_server_url_validator.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to initiate a passwordless Jellyfin Quick Connect
/// session (`GET System/Info/Public` → `GET QuickConnect/Enabled` →
/// `POST QuickConnect/Initiate`).
@immutable
final class InitiateJellyfinQuickConnectRequest extends BaseRequest {
  /// Creates an [InitiateJellyfinQuickConnectRequest].
  const InitiateJellyfinQuickConnectRequest({
    required this.rawServerUrl,
    required this.deviceId,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.authenticate);

  /// User-entered HTTPS server base URL or verified WireGuard loopback bridge
  /// wire URL.
  final String rawServerUrl;

  /// Stable per-installation Openfin `DeviceId` sent in the Jellyfin
  /// `MediaBrowser` authorization header.
  final String deviceId;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is InitiateJellyfinQuickConnectRequest &&
        other.rawServerUrl == rawServerUrl &&
        other.deviceId == deviceId &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode =>
      Object.hash(rawServerUrl, deviceId, correlationId, serverId);

  @override
  String toString() {
    return 'InitiateJellyfinQuickConnectRequest('
        'rawServerUrl: '
        '${OpenfinServerUrlValidator.redactCapabilityTokens(rawServerUrl)}, '
        'deviceId: $deviceId, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

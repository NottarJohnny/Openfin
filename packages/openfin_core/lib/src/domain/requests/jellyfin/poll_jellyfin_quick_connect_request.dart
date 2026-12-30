import 'package:meta/meta.dart';

import '../../models/credentials/jellyfin_session_credentials.dart';
import '../../models/credentials/openfin_server_url_validator.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to poll approval status of an active Jellyfin Quick
/// Connect session via `GET QuickConnect/Connect?secret=<secret>`.
///
/// ### Security Invariant
/// [toString] always masks [secret] as `<redacted>` and redacts capability
/// tokens from [rawServerUrl].
@immutable
final class PollJellyfinQuickConnectRequest extends BaseRequest {
  /// Creates a [PollJellyfinQuickConnectRequest].
  const PollJellyfinQuickConnectRequest({
    required this.rawServerUrl,
    required this.secret,
    required this.deviceId,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.fetch);

  /// Canonical HTTPS server base URL or verified WireGuard loopback bridge
  /// wire URL.
  final String rawServerUrl;

  /// Ephemeral Quick Connect secret returned by `initiateQuickConnect`.
  final String secret;

  /// Stable per-installation Openfin `DeviceId` sent in the Jellyfin
  /// `MediaBrowser` authorization header.
  final String deviceId;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is PollJellyfinQuickConnectRequest &&
        other.rawServerUrl == rawServerUrl &&
        other.secret == secret &&
        other.deviceId == deviceId &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode =>
      Object.hash(rawServerUrl, secret, deviceId, correlationId, serverId);

  @override
  String toString() {
    return 'PollJellyfinQuickConnectRequest('
        'rawServerUrl: '
        '${OpenfinServerUrlValidator.redactCapabilityTokens(rawServerUrl)}, '
        'secret: ${JellyfinSessionCredentials.redactedSecretPlaceholder}, '
        'deviceId: $deviceId, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

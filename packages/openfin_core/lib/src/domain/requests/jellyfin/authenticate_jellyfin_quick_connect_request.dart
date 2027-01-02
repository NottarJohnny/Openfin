import 'package:meta/meta.dart';

import '../../models/credentials/jellyfin_session_credentials.dart';
import '../../models/credentials/openfin_server_url_validator.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to exchange an approved Jellyfin Quick Connect
/// [secret] for passwordless [JellyfinSessionCredentials] via
/// `POST Users/AuthenticateWithQuickConnect`.
///
/// ### Security Invariant
/// [toString] always masks [secret] as `<redacted>` and redacts capability
/// tokens from [rawServerUrl].
@immutable
final class AuthenticateJellyfinQuickConnectRequest extends BaseRequest {
  /// Creates an [AuthenticateJellyfinQuickConnectRequest].
  const AuthenticateJellyfinQuickConnectRequest({
    required this.rawServerUrl,
    required this.secret,
    required this.deviceId,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.authenticate);

  /// Canonical HTTPS server base URL or verified WireGuard loopback bridge
  /// wire URL.
  final String rawServerUrl;

  /// Approved ephemeral Quick Connect secret ready for one-time token exchange.
  final String secret;

  /// Stable per-installation Openfin `DeviceId` bound to the issued Jellyfin
  /// access token.
  final String deviceId;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is AuthenticateJellyfinQuickConnectRequest &&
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
    return 'AuthenticateJellyfinQuickConnectRequest('
        'rawServerUrl: '
        '${OpenfinServerUrlValidator.redactCapabilityTokens(rawServerUrl)}, '
        'secret: ${JellyfinSessionCredentials.redactedSecretPlaceholder}, '
        'deviceId: $deviceId, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

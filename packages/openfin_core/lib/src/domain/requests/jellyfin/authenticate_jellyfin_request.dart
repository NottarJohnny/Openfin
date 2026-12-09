import 'package:meta/meta.dart';

import '../../models/credentials/jellyfin_session_credentials.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to authenticate a user against a Jellyfin server via
/// `POST /Users/AuthenticateByName`.
///
/// ### Security Invariant
/// [toString] always replaces [password] with
/// [JellyfinSessionCredentials.redactedSecretPlaceholder] (`<redacted>`) so raw
/// passwords are never emitted into logs or crash diagnostics.
@immutable
final class AuthenticateJellyfinRequest extends BaseRequest {
  /// Creates an [AuthenticateJellyfinRequest].
  const AuthenticateJellyfinRequest({
    required this.rawServerUrl,
    required this.username,
    required this.password,
    required this.deviceId,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.authenticate);

  /// User-entered or canonical Jellyfin server base URL.
  final String rawServerUrl;

  /// Jellyfin account username.
  final String username;

  /// Transient plaintext password submitted only for the sign-in request and
  /// never persisted to disk.
  final String password;

  /// Stable per-installation Openfin `DeviceId` sent in the Jellyfin
  /// `MediaBrowser` authorization header.
  final String deviceId;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is AuthenticateJellyfinRequest &&
        other.rawServerUrl == rawServerUrl &&
        other.username == username &&
        other.password == password &&
        other.deviceId == deviceId &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    rawServerUrl,
    username,
    password,
    deviceId,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'AuthenticateJellyfinRequest('
        'rawServerUrl: $rawServerUrl, '
        'username: $username, '
        'password: ${JellyfinSessionCredentials.redactedSecretPlaceholder}, '
        'deviceId: $deviceId, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}

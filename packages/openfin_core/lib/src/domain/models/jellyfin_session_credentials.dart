import 'package:meta/meta.dart';

/// Passwordless immutable session credentials persisted for an authenticated
/// Jellyfin media server connection.
///
/// ### Security Invariants
/// - **Passwordless**: Raw user passwords are never accepted or stored; only
///   the server-issued [accessToken] and account/device identifiers are kept.
/// - **Redacted Diagnostics**: [toString] replaces [accessToken] with
///   [redactedSecretPlaceholder] (`<redacted>`) so logs and test failure
///   diffs never leak live bearer tokens.
@immutable
final class JellyfinSessionCredentials {
  /// Creates an immutable [JellyfinSessionCredentials] record.
  const JellyfinSessionCredentials({
    required this.serverUrl,
    required this.serverId,
    required this.userId,
    required this.deviceId,
    required this.username,
    required this.accessToken,
  });

  /// Placeholder emitted in [toString] instead of [accessToken].
  static const String redactedSecretPlaceholder = '<redacted>';

  /// Canonical HTTP or HTTPS Jellyfin server base URL (without trailing `/`).
  final String serverUrl;

  /// Unique Jellyfin server identifier returned during authentication.
  final String serverId;

  /// Authenticated Jellyfin user identifier.
  final String userId;

  /// Stable client device identifier bound to [accessToken].
  final String deviceId;

  /// Display username of the authenticated Jellyfin account.
  final String username;

  /// Opaque Jellyfin API access token used for authenticated requests.
  final String accessToken;

  /// Returns a copy of these credentials with any supplied fields replaced.
  JellyfinSessionCredentials copyWith({
    String? serverUrl,
    String? serverId,
    String? userId,
    String? deviceId,
    String? username,
    String? accessToken,
  }) {
    return JellyfinSessionCredentials(
      serverUrl: serverUrl ?? this.serverUrl,
      serverId: serverId ?? this.serverId,
      userId: userId ?? this.userId,
      deviceId: deviceId ?? this.deviceId,
      username: username ?? this.username,
      accessToken: accessToken ?? this.accessToken,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinSessionCredentials &&
        other.serverUrl == serverUrl &&
        other.serverId == serverId &&
        other.userId == userId &&
        other.deviceId == deviceId &&
        other.username == username &&
        other.accessToken == accessToken;
  }

  @override
  int get hashCode =>
      Object.hash(serverUrl, serverId, userId, deviceId, username, accessToken);

  @override
  String toString() {
    return 'JellyfinSessionCredentials('
        'serverUrl: $serverUrl, '
        'serverId: $serverId, '
        'userId: $userId, '
        'deviceId: $deviceId, '
        'username: $username, '
        'accessToken: $redactedSecretPlaceholder'
        ')';
  }
}

import 'package:meta/meta.dart';

import '../seerr/seerr_auth_mode.dart';

/// Passwordless immutable session credentials persisted for an authenticated
/// Seerr catalog and request server connection.
///
/// ### Security Invariants
/// - **Passwordless**: Raw user passwords are never accepted or stored; only
///   the server-issued [sessionCredential] (session cookie or API token) and
///   identity metadata are persisted.
/// - **Redacted Diagnostics**: [toString] replaces [sessionCredential] with
///   [redactedSecretPlaceholder] (`<redacted>`) so logs never expose secrets.
@immutable
final class SeerrSessionCredentials {
  /// Creates an immutable [SeerrSessionCredentials] record.
  const SeerrSessionCredentials({
    required this.serverUrl,
    required this.authMode,
    required this.userId,
    required this.username,
    required this.sessionCredential,
  });

  /// Placeholder emitted in [toString] instead of [sessionCredential].
  static const String redactedSecretPlaceholder = '<redacted>';

  /// Canonical HTTPS Seerr server base URL (without trailing `/`).
  final String serverUrl;

  /// Authentication mode (`jellyfin` or `local`) used to establish the session.
  final SeerrAuthMode authMode;

  /// Authenticated Seerr user identifier.
  final String userId;

  /// Display username or account label of the authenticated Seerr user.
  final String username;

  /// Opaque Seerr session cookie or bearer token authenticating API calls.
  final String sessionCredential;

  /// Returns a copy of these credentials with any supplied fields replaced.
  SeerrSessionCredentials copyWith({
    String? serverUrl,
    SeerrAuthMode? authMode,
    String? userId,
    String? username,
    String? sessionCredential,
  }) {
    return SeerrSessionCredentials(
      serverUrl: serverUrl ?? this.serverUrl,
      authMode: authMode ?? this.authMode,
      userId: userId ?? this.userId,
      username: username ?? this.username,
      sessionCredential: sessionCredential ?? this.sessionCredential,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SeerrSessionCredentials &&
        other.serverUrl == serverUrl &&
        other.authMode == authMode &&
        other.userId == userId &&
        other.username == username &&
        other.sessionCredential == sessionCredential;
  }

  @override
  int get hashCode =>
      Object.hash(serverUrl, authMode, userId, username, sessionCredential);

  @override
  String toString() {
    return 'SeerrSessionCredentials('
        'serverUrl: $serverUrl, '
        'authMode: $authMode, '
        'userId: $userId, '
        'username: $username, '
        'sessionCredential: $redactedSecretPlaceholder'
        ')';
  }
}

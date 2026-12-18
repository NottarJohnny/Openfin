import 'package:meta/meta.dart';

import '../network/network_transport_mode.dart';
import '../seerr/seerr_auth_mode.dart';

/// Passwordless immutable session credentials persisted for an authenticated
/// Seerr catalog and request server connection across `Web` and `VPN` modes.
///
/// ### Security Invariants
/// - **Passwordless**: Raw user passwords are never accepted or stored; only
///   the server-issued [sessionCredential] (session cookie or API token) and
///   identity metadata are persisted.
/// - **Dual-Mode Non-Destructive Endpoints**: Stores the Web Mode HTTPS
///   [serverUrl] alongside an optional [vpnServerUrl] governed by
///   [useSameUrlForVpn] (default `true` for 100% v1 backward compatibility).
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
    this.vpnServerUrl,
    this.useSameUrlForVpn = true,
  });

  /// Placeholder emitted in [toString] instead of [sessionCredential].
  static const String redactedSecretPlaceholder = '<redacted>';

  /// Canonical HTTPS Seerr Web Mode server base URL (without trailing `/`), or
  /// `''` for pure VPN-only configurations where [useSameUrlForVpn] is `false`.
  final String serverUrl;

  /// Optional canonical VPN Mode Seerr server base URL (`https://...` or
  /// validated private-subnet/tunnel-DNS `http://...`), used when
  /// [useSameUrlForVpn] is `false`.
  final String? vpnServerUrl;

  /// When `true` (default), Openfin connects to [serverUrl] in both `Web` and
  /// `VPN` modes.
  final bool useSameUrlForVpn;

  /// Authentication mode (`jellyfin` or `local`) used to establish the session.
  final SeerrAuthMode authMode;

  /// Authenticated Seerr user identifier.
  final String userId;

  /// Display username or account label of the authenticated Seerr user.
  final String username;

  /// Opaque Seerr session cookie or bearer token authenticating API calls.
  final String sessionCredential;

  /// Resolves the logical server base URL configured for [mode], returning
  /// `null` when that transport mode has no configured endpoint.
  String? resolveLogicalServerUrl(NetworkTransportMode mode) {
    if (mode == NetworkTransportMode.web || useSameUrlForVpn) {
      final String trimmedWebUrl = serverUrl.trim();
      return trimmedWebUrl.isEmpty ? null : trimmedWebUrl;
    }
    final String trimmedVpnUrl = (vpnServerUrl ?? '').trim();
    return trimmedVpnUrl.isEmpty ? null : trimmedVpnUrl;
  }

  /// Returns `true` when no server URL is configured for [mode].
  bool isMissingUrlForMode(NetworkTransportMode mode) =>
      resolveLogicalServerUrl(mode) == null;

  /// Returns a copy of these credentials with any supplied fields replaced.
  SeerrSessionCredentials copyWith({
    String? serverUrl,
    String? vpnServerUrl,
    bool clearVpnServerUrl = false,
    bool? useSameUrlForVpn,
    SeerrAuthMode? authMode,
    String? userId,
    String? username,
    String? sessionCredential,
  }) {
    return SeerrSessionCredentials(
      serverUrl: serverUrl ?? this.serverUrl,
      vpnServerUrl: clearVpnServerUrl
          ? null
          : (vpnServerUrl ?? this.vpnServerUrl),
      useSameUrlForVpn: useSameUrlForVpn ?? this.useSameUrlForVpn,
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
        other.vpnServerUrl == vpnServerUrl &&
        other.useSameUrlForVpn == useSameUrlForVpn &&
        other.authMode == authMode &&
        other.userId == userId &&
        other.username == username &&
        other.sessionCredential == sessionCredential;
  }

  @override
  int get hashCode => Object.hash(
    serverUrl,
    vpnServerUrl,
    useSameUrlForVpn,
    authMode,
    userId,
    username,
    sessionCredential,
  );

  @override
  String toString() {
    return 'SeerrSessionCredentials('
        'serverUrl: $serverUrl, '
        'vpnServerUrl: $vpnServerUrl, '
        'useSameUrlForVpn: $useSameUrlForVpn, '
        'authMode: $authMode, '
        'userId: $userId, '
        'username: $username, '
        'sessionCredential: $redactedSecretPlaceholder'
        ')';
  }
}

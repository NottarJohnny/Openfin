import 'package:meta/meta.dart';

import '../network/network_transport_mode.dart';

/// Passwordless immutable session credentials persisted for an authenticated
/// Jellyfin media server connection across `Web` and `VPN` transport modes.
///
/// ### Security Invariants
/// - **Passwordless**: Raw user passwords are never accepted or stored; only
///   the server-issued [accessToken] and account/device identifiers are kept.
/// - **Dual-Mode Non-Destructive Endpoints**: Stores the Web Mode HTTPS
///   [serverUrl] alongside an optional [vpnServerUrl] governed by
///   [useSameUrlForVpn] (default `true` for 100% v1 backward compatibility).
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
    this.vpnServerUrl,
    this.useSameUrlForVpn = true,
  });

  /// Placeholder emitted in [toString] instead of [accessToken].
  static const String redactedSecretPlaceholder = '<redacted>';

  /// Canonical HTTPS Jellyfin Web Mode server base URL (without trailing `/`),
  /// or `''` for pure VPN-only configurations where [useSameUrlForVpn] is
  /// `false`.
  final String serverUrl;

  /// Optional canonical VPN Mode Jellyfin server base URL (`https://...` or
  /// validated private-subnet/tunnel-DNS `http://...`), used when
  /// [useSameUrlForVpn] is `false`.
  final String? vpnServerUrl;

  /// When `true` (default), Openfin connects to [serverUrl] in both `Web` and
  /// `VPN` modes (split-DNS / shared private HTTPS domain).
  final bool useSameUrlForVpn;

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

  /// Resolves the logical server base URL configured for [mode], returning
  /// `null` when that transport mode has no configured endpoint (for example,
  /// switching a pure VPN-only server to `Web` mode).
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
  JellyfinSessionCredentials copyWith({
    String? serverUrl,
    String? vpnServerUrl,
    bool clearVpnServerUrl = false,
    bool? useSameUrlForVpn,
    String? serverId,
    String? userId,
    String? deviceId,
    String? username,
    String? accessToken,
  }) {
    return JellyfinSessionCredentials(
      serverUrl: serverUrl ?? this.serverUrl,
      vpnServerUrl: clearVpnServerUrl
          ? null
          : (vpnServerUrl ?? this.vpnServerUrl),
      useSameUrlForVpn: useSameUrlForVpn ?? this.useSameUrlForVpn,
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
        other.vpnServerUrl == vpnServerUrl &&
        other.useSameUrlForVpn == useSameUrlForVpn &&
        other.serverId == serverId &&
        other.userId == userId &&
        other.deviceId == deviceId &&
        other.username == username &&
        other.accessToken == accessToken;
  }

  @override
  int get hashCode => Object.hash(
    serverUrl,
    vpnServerUrl,
    useSameUrlForVpn,
    serverId,
    userId,
    deviceId,
    username,
    accessToken,
  );

  @override
  String toString() {
    return 'JellyfinSessionCredentials('
        'serverUrl: $serverUrl, '
        'vpnServerUrl: $vpnServerUrl, '
        'useSameUrlForVpn: $useSameUrlForVpn, '
        'serverId: $serverId, '
        'userId: $userId, '
        'deviceId: $deviceId, '
        'username: $username, '
        'accessToken: $redactedSecretPlaceholder'
        ')';
  }
}

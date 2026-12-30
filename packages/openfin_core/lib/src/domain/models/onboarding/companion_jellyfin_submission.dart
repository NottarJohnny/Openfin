import 'package:meta/meta.dart';

import '../credentials/jellyfin_session_credentials.dart';

/// Immutable Jellyfin configuration section submitted through the Phone
/// Companion LAN onboarding portal.
///
/// ### Security Invariant
/// [toString] always masks [password] with
/// [JellyfinSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class CompanionJellyfinSubmission {
  /// Creates a [CompanionJellyfinSubmission].
  const CompanionJellyfinSubmission({
    this.webServerUrl,
    this.vpnServerUrl,
    this.useSameUrlForVpn = false,
    this.username,
    this.password,
  });

  /// Normalized canonical HTTPS Jellyfin Web Mode base URL, or `null` for
  /// VPN-only onboarding.
  final String? webServerUrl;

  /// Normalized canonical Jellyfin VPN Mode base URL when
  /// [useSameUrlForVpn] is `false`.
  final String? vpnServerUrl;

  /// Whether Openfin should reuse [webServerUrl] inside `VPN` mode.
  final bool useSameUrlForVpn;

  /// Optional Jellyfin username submitted for automated sign-in.
  final String? username;

  /// Optional transient Jellyfin password submitted for automated sign-in
  /// (never persisted to disk).
  final String? password;

  /// Returns `true` when both [username] and [password] are present.
  bool get hasCredentials =>
      (username?.trim().isNotEmpty ?? false) && (password?.isNotEmpty ?? false);

  /// Returns `true` when this submission defines only a VPN endpoint without a
  /// Web HTTPS URL.
  bool get isVpnOnly =>
      (webServerUrl?.trim().isEmpty ?? true) &&
      (vpnServerUrl?.trim().isNotEmpty ?? false);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is CompanionJellyfinSubmission &&
        other.webServerUrl == webServerUrl &&
        other.vpnServerUrl == vpnServerUrl &&
        other.useSameUrlForVpn == useSameUrlForVpn &&
        other.username == username &&
        other.password == password;
  }

  @override
  int get hashCode => Object.hash(
    webServerUrl,
    vpnServerUrl,
    useSameUrlForVpn,
    username,
    password,
  );

  @override
  String toString() {
    return 'CompanionJellyfinSubmission('
        'webServerUrl: $webServerUrl, '
        'vpnServerUrl: $vpnServerUrl, '
        'useSameUrlForVpn: $useSameUrlForVpn, '
        'username: $username, '
        'password: ${password != null ? JellyfinSessionCredentials.redactedSecretPlaceholder : null}'
        ')';
  }
}

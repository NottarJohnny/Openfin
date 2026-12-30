import 'package:meta/meta.dart';

import '../credentials/seerr_session_credentials.dart';
import '../seerr/seerr_auth_mode.dart';

/// Immutable Seerr configuration section submitted through the Phone Companion
/// LAN onboarding portal.
///
/// ### Security Invariant
/// [toString] always masks [password] with
/// [SeerrSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class CompanionSeerrSubmission {
  /// Creates a [CompanionSeerrSubmission].
  const CompanionSeerrSubmission({
    this.webServerUrl,
    this.vpnServerUrl,
    this.useSameUrlForVpn = false,
    this.authMode,
    this.identifier,
    this.password,
  });

  /// Normalized canonical HTTPS Seerr Web Mode base URL, or `null` for
  /// VPN-only onboarding.
  final String? webServerUrl;

  /// Normalized canonical Seerr VPN Mode base URL when [useSameUrlForVpn] is
  /// `false`.
  final String? vpnServerUrl;

  /// Whether Openfin should reuse [webServerUrl] inside `VPN` mode.
  final bool useSameUrlForVpn;

  /// Selected Seerr authentication mode (`jellyfin` or `local`) when
  /// credentials are provided.
  final SeerrAuthMode? authMode;

  /// Optional Seerr account username (Jellyfin mode) or email (Local mode).
  final String? identifier;

  /// Optional transient Seerr account password submitted for automated sign-in
  /// (never persisted to disk).
  final String? password;

  /// Returns `true` when [authMode], [identifier], and [password] are all
  /// provided for automated sign-in.
  bool get hasCredentials =>
      authMode != null &&
      (identifier?.trim().isNotEmpty ?? false) &&
      (password?.isNotEmpty ?? false);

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
    return other is CompanionSeerrSubmission &&
        other.webServerUrl == webServerUrl &&
        other.vpnServerUrl == vpnServerUrl &&
        other.useSameUrlForVpn == useSameUrlForVpn &&
        other.authMode == authMode &&
        other.identifier == identifier &&
        other.password == password;
  }

  @override
  int get hashCode => Object.hash(
    webServerUrl,
    vpnServerUrl,
    useSameUrlForVpn,
    authMode,
    identifier,
    password,
  );

  @override
  String toString() {
    return 'CompanionSeerrSubmission('
        'webServerUrl: $webServerUrl, '
        'vpnServerUrl: $vpnServerUrl, '
        'useSameUrlForVpn: $useSameUrlForVpn, '
        'authMode: $authMode, '
        'identifier: $identifier, '
        'password: ${password != null ? SeerrSessionCredentials.redactedSecretPlaceholder : null}'
        ')';
  }
}

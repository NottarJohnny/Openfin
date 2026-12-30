import 'package:flutter/foundation.dart';
import 'package:openfin_core/openfin_core.dart';

/// In-memory validated server endpoint pair staged during Phone Companion
/// onboarding when a user sends Jellyfin or Seerr URL(s) without sign-in
/// credentials.
///
/// ### Security & Vault Invariant
/// Staged endpoints live strictly in volatile Riverpod state and are NEVER
/// written to `ServerCredentialsVaultService` with fake or blank access tokens.
/// They pre-fill the Jellyfin/Seerr sign-in forms and feed directly into
/// Jellyfin Quick Connect until the user authenticates or clears them.
@immutable
final class StagedServerEndpoints {
  /// Creates a [StagedServerEndpoints] snapshot.
  const StagedServerEndpoints({
    this.webServerUrl = '',
    this.vpnServerUrl,
    this.useSameUrlForVpn = true,
    this.revision = 1,
  });

  /// Canonical normalized HTTPS Web Mode server URL, or `''` for VPN-only
  /// endpoints.
  final String webServerUrl;

  /// Canonical normalized VPN Mode server URL when [useSameUrlForVpn] is
  /// `false`.
  final String? vpnServerUrl;

  /// Whether [webServerUrl] should also be used inside `VPN` mode.
  final bool useSameUrlForVpn;

  /// Monotonically increasing revision tag ensuring form widgets refresh when
  /// new companion submissions overwrite staged URLs.
  final int revision;

  /// Returns `true` when at least one Web or VPN URL is populated.
  bool get hasAnyUrl =>
      webServerUrl.trim().isNotEmpty ||
      (vpnServerUrl?.trim().isNotEmpty ?? false);

  /// Resolves the logical server URL applicable to [mode], or `null` if absent.
  String? resolveLogicalServerUrl(NetworkTransportMode mode) {
    if (mode == NetworkTransportMode.web || useSameUrlForVpn) {
      final String trimmedWebUrl = webServerUrl.trim();
      return trimmedWebUrl.isEmpty ? null : trimmedWebUrl;
    }
    final String trimmedVpnUrl = (vpnServerUrl ?? '').trim();
    return trimmedVpnUrl.isEmpty ? null : trimmedVpnUrl;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is StagedServerEndpoints &&
        other.webServerUrl == webServerUrl &&
        other.vpnServerUrl == vpnServerUrl &&
        other.useSameUrlForVpn == useSameUrlForVpn &&
        other.revision == revision;
  }

  @override
  int get hashCode =>
      Object.hash(webServerUrl, vpnServerUrl, useSameUrlForVpn, revision);

  @override
  String toString() {
    return 'StagedServerEndpoints('
        'webServerUrl: $webServerUrl, '
        'vpnServerUrl: $vpnServerUrl, '
        'useSameUrlForVpn: $useSameUrlForVpn, '
        'revision: $revision'
        ')';
  }
}

import 'package:meta/meta.dart';

import '../../requests/network/parse_wireguard_config_request.dart';
import '../network/wireguard_tunnel_profile.dart';

/// Immutable WireGuard profile section submitted through the Phone Companion
/// LAN onboarding portal.
///
/// ### Security Invariant
/// - [rawConfigText] is held solely in volatile memory until encrypted into
///   `WireguardProfileVaultService` and never staged to disk.
/// - [toString] always replaces [rawConfigText] with `<redacted>`.
@immutable
final class CompanionWireguardSubmission {
  /// Creates a [CompanionWireguardSubmission].
  const CompanionWireguardSubmission({
    required this.rawConfigText,
    this.profileName,
    this.validatedProfile,
  });

  /// Trimmed `wg-quick` `.conf` payload submitted by the companion browser.
  final String rawConfigText;

  /// Optional display label chosen on the companion page.
  final String? profileName;

  /// Optional parsed [WireguardTunnelProfile] produced during inline
  /// validation when a `WireguardConfigValidatorCallback` was supplied.
  final WireguardTunnelProfile? validatedProfile;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is CompanionWireguardSubmission &&
        other.rawConfigText == rawConfigText &&
        other.profileName == profileName &&
        other.validatedProfile == validatedProfile;
  }

  @override
  int get hashCode => Object.hash(rawConfigText, profileName, validatedProfile);

  @override
  String toString() {
    return 'CompanionWireguardSubmission('
        'rawConfigText: ${ParseWireguardConfigRequest.redactedConfigPlaceholder}, '
        'profileName: $profileName, '
        'hasValidatedProfile: ${validatedProfile != null}'
        ')';
  }
}

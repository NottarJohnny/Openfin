import 'package:meta/meta.dart';

import 'companion_jellyfin_submission.dart';
import 'companion_seerr_submission.dart';
import 'companion_wireguard_submission.dart';

/// Immutable validated payload submitted by a companion smartphone browser
/// containing any non-empty combination of WireGuard, Jellyfin, and Seerr
/// onboarding sections.
@immutable
final class CompanionSubmittedPayload {
  /// Creates a [CompanionSubmittedPayload].
  const CompanionSubmittedPayload({this.wireguard, this.jellyfin, this.seerr});

  /// Optional validated WireGuard `.conf` profile section.
  final CompanionWireguardSubmission? wireguard;

  /// Optional validated Jellyfin server URLs and credentials section.
  final CompanionJellyfinSubmission? jellyfin;

  /// Optional validated Seerr server URLs and credentials section.
  final CompanionSeerrSubmission? seerr;

  /// Returns `true` when at least one section is populated.
  bool get hasAnySection =>
      wireguard != null || jellyfin != null || seerr != null;

  /// Returns `true` when at least one submitted media server specifies a
  /// VPN-only endpoint without a Web HTTPS URL.
  bool get hasAnyVpnOnlyEndpoint =>
      (jellyfin?.isVpnOnly ?? false) || (seerr?.isVpnOnly ?? false);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is CompanionSubmittedPayload &&
        other.wireguard == wireguard &&
        other.jellyfin == jellyfin &&
        other.seerr == seerr;
  }

  @override
  int get hashCode => Object.hash(wireguard, jellyfin, seerr);

  @override
  String toString() {
    return 'CompanionSubmittedPayload('
        'wireguard: $wireguard, '
        'jellyfin: $jellyfin, '
        'seerr: $seerr'
        ')';
  }
}

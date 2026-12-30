import 'package:meta/meta.dart';

import '../credentials/openfin_server_url_validator.dart';

/// Metadata describing an active ephemeral Phone Companion LAN onboarding HTTP
/// session bound strictly to a private RFC 1918 IPv4 interface.
///
/// ### Security Invariant
/// [toString] redacts the 256-bit single-use `/pair/<64-hex>` capability token
/// inside [pairingUrl] via
/// [OpenfinServerUrlValidator.redactCompanionPairingToken] so logs and crash
/// diagnostics never leak active pairing URLs.
@immutable
final class CompanionOnboardingSession {
  /// Creates a [CompanionOnboardingSession].
  const CompanionOnboardingSession({
    required this.sessionId,
    required this.lanIpv4Address,
    required this.port,
    required this.pairingUrl,
    required this.expiresAtUtc,
  });

  /// Opaque internal identifier correlating events and progress updates for
  /// this listener instance.
  final String sessionId;

  /// Bound private RFC 1918 IPv4 address (e.g., `192.168.1.42`).
  final String lanIpv4Address;

  /// OS-assigned ephemeral TCP port listening on [lanIpv4Address].
  final int port;

  /// Full LAN pairing URL (`http://<lanIpv4Address>:<port>/pair/<64-hex>`)
  /// encoded into the QR code and displayed as a fallback on TV.
  final String pairingUrl;

  /// Hard UTC expiration timestamp after which the listener stops and revokes
  /// the token automatically (default 5 minutes from session start).
  final DateTime expiresAtUtc;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is CompanionOnboardingSession &&
        other.sessionId == sessionId &&
        other.lanIpv4Address == lanIpv4Address &&
        other.port == port &&
        other.pairingUrl == pairingUrl &&
        other.expiresAtUtc == expiresAtUtc;
  }

  @override
  int get hashCode =>
      Object.hash(sessionId, lanIpv4Address, port, pairingUrl, expiresAtUtc);

  @override
  String toString() {
    return 'CompanionOnboardingSession('
        'sessionId: $sessionId, '
        'lanIpv4Address: $lanIpv4Address, '
        'port: $port, '
        'pairingUrl: '
        '${OpenfinServerUrlValidator.redactCompanionPairingToken(pairingUrl)}, '
        'expiresAtUtc: $expiresAtUtc'
        ')';
  }
}

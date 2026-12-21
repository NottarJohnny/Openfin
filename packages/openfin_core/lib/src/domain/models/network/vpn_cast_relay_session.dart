import 'package:meta/meta.dart';

import '../credentials/openfin_server_url_validator.dart';
import 'vpn_cast_relay_allowlist.dart';

/// Immutable snapshot of an active, session-scoped LAN Cast relay listener
/// hosted inside `openfin_wg_netstack` (`ADR-0015`).
///
/// ### Security Invariant
/// - [toString] always redacts the 256-bit `/c/<64-hex-token>` segment inside
///   [relayBaseUrl] using [OpenfinServerUrlValidator.redactCastRelayToken] so
///   logs and diagnostics never leak live capability tokens.
@immutable
final class VpnCastRelaySession {
  /// Creates an immutable [VpnCastRelaySession].
  const VpnCastRelaySession({
    required this.relayBaseUrl,
    required this.bindIpv4,
    required this.port,
    required this.upstreamOrigin,
    required this.allowlist,
    this.pinnedReceiverIpv4,
  });

  /// Session-scoped LAN relay root URL in the canonical form
  /// `http://<bindIpv4>:<port>/c/<64-hex-token>` (without a trailing slash).
  final String relayBaseUrl;

  /// Private RFC 1918 IPv4 address on the host's active Wi-Fi/LAN interface
  /// that the relay TCP listener is bound to.
  final String bindIpv4;

  /// OS-assigned ephemeral TCP port listening on [bindIpv4].
  final int port;

  /// Canonical Jellyfin upstream origin (`scheme://host[:port]`) dialed inside
  /// `gVisor netstack` through the encrypted WireGuard tunnel.
  final String upstreamOrigin;

  /// Optional exact Chromecast LAN IPv4 address pinned for source-IP
  /// enforcement; `null` when unavailable (e.g., Apple AirPlay fallback to
  /// strict RFC 1918 + 256-bit token + allowlist).
  final String? pinnedReceiverIpv4;

  /// Active-media-only path allowlist currently enforced by the relay.
  final VpnCastRelayAllowlist allowlist;

  /// Returns a copy of this session with the specified fields updated.
  VpnCastRelaySession copyWith({
    String? relayBaseUrl,
    String? bindIpv4,
    int? port,
    String? upstreamOrigin,
    String? pinnedReceiverIpv4,
    bool clearPinnedReceiverIpv4 = false,
    VpnCastRelayAllowlist? allowlist,
  }) {
    return VpnCastRelaySession(
      relayBaseUrl: relayBaseUrl ?? this.relayBaseUrl,
      bindIpv4: bindIpv4 ?? this.bindIpv4,
      port: port ?? this.port,
      upstreamOrigin: upstreamOrigin ?? this.upstreamOrigin,
      pinnedReceiverIpv4: clearPinnedReceiverIpv4
          ? null
          : (pinnedReceiverIpv4 ?? this.pinnedReceiverIpv4),
      allowlist: allowlist ?? this.allowlist,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is VpnCastRelaySession &&
        other.relayBaseUrl == relayBaseUrl &&
        other.bindIpv4 == bindIpv4 &&
        other.port == port &&
        other.upstreamOrigin == upstreamOrigin &&
        other.pinnedReceiverIpv4 == pinnedReceiverIpv4 &&
        other.allowlist == allowlist;
  }

  @override
  int get hashCode => Object.hash(
    relayBaseUrl,
    bindIpv4,
    port,
    upstreamOrigin,
    pinnedReceiverIpv4,
    allowlist,
  );

  @override
  String toString() {
    final String redactedRelayBaseUrl =
        OpenfinServerUrlValidator.redactCastRelayToken(relayBaseUrl);
    return 'VpnCastRelaySession('
        'relayBaseUrl: $redactedRelayBaseUrl, '
        'bindIpv4: $bindIpv4, '
        'port: $port, '
        'upstreamOrigin: $upstreamOrigin, '
        'pinnedReceiverIpv4: $pinnedReceiverIpv4, '
        'allowlist: $allowlist'
        ')';
  }
}

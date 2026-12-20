import 'package:meta/meta.dart';
import 'package:openfin_core/openfin_core.dart';

/// Immutable startup payload returned by `openfin_wg_start_cast_relay` over
/// `dart:ffi`.
///
/// ### Security Invariant
/// - [toString] redacts the 256-bit `/c/<64-hex-token>` segment inside
///   [relayBaseUrl] so diagnostic logs never expose live Cast relay tokens.
@immutable
final class WireguardCastRelayStartSnapshot {
  /// Creates a [WireguardCastRelayStartSnapshot].
  const WireguardCastRelayStartSnapshot({
    required this.relayBaseUrl,
    required this.bindIpv4,
    required this.port,
  });

  /// Canonical LAN Cast relay root URL
  /// (`http://<bindIpv4>:<port>/c/<64-hex-token>`).
  final String relayBaseUrl;

  /// Strict RFC 1918 IPv4 address bound by the native Go TCP listener.
  final String bindIpv4;

  /// OS-assigned ephemeral TCP port bound on [bindIpv4].
  final int port;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is WireguardCastRelayStartSnapshot &&
        other.relayBaseUrl == relayBaseUrl &&
        other.bindIpv4 == bindIpv4 &&
        other.port == port;
  }

  @override
  int get hashCode => Object.hash(relayBaseUrl, bindIpv4, port);

  @override
  String toString() {
    final String redactedRelayBaseUrl =
        OpenfinServerUrlValidator.redactCastRelayToken(relayBaseUrl);
    return 'WireguardCastRelayStartSnapshot('
        'relayBaseUrl: $redactedRelayBaseUrl, '
        'bindIpv4: $bindIpv4, '
        'port: $port'
        ')';
  }
}

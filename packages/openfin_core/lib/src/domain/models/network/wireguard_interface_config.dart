import 'package:meta/meta.dart';

/// Immutable `[Interface]` block of a standard `wg-quick` compatible WireGuard
/// tunnel profile.
///
/// ### Security Invariant
/// - [toString] always masks [privateKey] as [redactedSecretPlaceholder]
///   (`<redacted>`) so secret Curve25519 private keys never appear in logs.
@immutable
final class WireguardInterfaceConfig {
  /// Creates an immutable [WireguardInterfaceConfig].
  WireguardInterfaceConfig({
    required this.privateKey,
    required Iterable<String> addresses,
    Iterable<String> dnsServers = const <String>[],
    this.mtu = defaultMtu,
  }) : addresses = List<String>.unmodifiable(addresses),
       dnsServers = List<String>.unmodifiable(dnsServers);

  /// Standard WireGuard tunnel MTU when omitted from `[Interface]` (`1280`
  /// bytes — the RFC 8200 minimum IPv6 MTU that avoids blackholing HTTP/TLS
  /// packets on residential PPPoE, Freebox 4rd, and DS-Lite Wi-Fi links).
  static const int defaultMtu = 1280;

  /// Minimum IPv6-compliant WireGuard tunnel MTU (`1280` bytes).
  static const int minimumMtu = 1280;

  /// Maximum standard Ethernet WireGuard tunnel MTU (`1500` bytes).
  static const int maximumMtu = 1500;

  /// Placeholder emitted in [toString] instead of [privateKey].
  static const String redactedSecretPlaceholder = '<redacted>';

  /// Base64-encoded 32-byte Curve25519 client private key (strictly secret).
  final String privateKey;

  /// One or more client tunnel IPv4/IPv6 CIDR addresses (for example,
  /// `10.8.0.2/32` or `fd42:42:42::2/64`).
  final List<String> addresses;

  /// Optional tunnel-internal DNS server IPv4/IPv6 literals queried inside
  /// `gVisor netstack` to resolve private VPN hostnames without ISP leaks.
  final List<String> dnsServers;

  /// Maximum transmission unit in bytes (`1280..1500`, defaults to `1280`).
  final int mtu;

  /// Returns a copy of this `[Interface]` configuration with any provided
  /// fields replaced.
  WireguardInterfaceConfig copyWith({
    String? privateKey,
    Iterable<String>? addresses,
    Iterable<String>? dnsServers,
    int? mtu,
  }) {
    return WireguardInterfaceConfig(
      privateKey: privateKey ?? this.privateKey,
      addresses: addresses ?? this.addresses,
      dnsServers: dnsServers ?? this.dnsServers,
      mtu: mtu ?? this.mtu,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! WireguardInterfaceConfig ||
        other.privateKey != privateKey ||
        other.mtu != mtu ||
        other.addresses.length != addresses.length ||
        other.dnsServers.length != dnsServers.length) {
      return false;
    }
    for (int index = 0; index < addresses.length; index++) {
      if (other.addresses[index] != addresses[index]) {
        return false;
      }
    }
    for (int index = 0; index < dnsServers.length; index++) {
      if (other.dnsServers[index] != dnsServers[index]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    privateKey,
    Object.hashAll(addresses),
    Object.hashAll(dnsServers),
    mtu,
  );

  @override
  String toString() {
    return 'WireguardInterfaceConfig('
        'privateKey: $redactedSecretPlaceholder, '
        'addresses: $addresses, '
        'dnsServers: $dnsServers, '
        'mtu: $mtu'
        ')';
  }
}

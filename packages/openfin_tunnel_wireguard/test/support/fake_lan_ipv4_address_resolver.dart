import 'package:openfin_tunnel_wireguard/openfin_tunnel_wireguard.dart';

/// Deterministic in-memory [LanIpv4AddressResolver] test double allowing tests
/// to simulate Wi-Fi RFC 1918 IPv4 availability, cellular-only null results,
/// and mid-cast DHCP IPv4 changes.
final class FakeLanIpv4AddressResolver implements LanIpv4AddressResolver {
  /// Creates a [FakeLanIpv4AddressResolver] returning [activeLanIpv4].
  FakeLanIpv4AddressResolver({this.activeLanIpv4 = '192.168.1.42'});

  /// Current IPv4 literal returned by [resolveActiveLanIpv4], or `null` when
  /// simulating cellular-only / offline LAN state.
  String? activeLanIpv4;

  /// Number of times [resolveActiveLanIpv4] has been called.
  int resolveCallCount = 0;

  @override
  Future<String?> resolveActiveLanIpv4() async {
    resolveCallCount++;
    return activeLanIpv4;
  }
}

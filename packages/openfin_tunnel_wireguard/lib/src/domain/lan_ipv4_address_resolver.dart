/// Domain boundary resolving the host device's currently active private
/// RFC 1918 Wi-Fi or LAN IPv4 address for binding the embedded LAN Cast relay
/// (`ADR-0015`).
///
/// Production builds inject `PlatformLanIpv4AddressResolver` (`dart:io`),
/// while unit tests inject deterministic fakes to simulate Wi-Fi, cellular-only,
/// and mid-cast DHCP/SSID IP changes.
abstract interface class LanIpv4AddressResolver {
  /// Returns the host's active RFC 1918 LAN IPv4 address literal (for example
  /// `"192.168.1.42"`), or `null` when no private Wi-Fi/LAN interface is
  /// active (for example on cellular-only networks).
  Future<String?> resolveActiveLanIpv4();
}

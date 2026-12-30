/// Abstract interface resolving the host device's active private RFC 1918 LAN
/// IPv4 address for binding the ephemeral Phone Companion onboarding HTTP
/// listener.
///
/// Extracted as an injectable interface so `IoCompanionOnboardingServerService`
/// can be unit-tested deterministically without relying on physical network
/// adapters.
abstract interface class CompanionLanIpv4Resolver {
  /// Returns the preferred active private RFC 1918 Wi-Fi or Ethernet IPv4
  /// address (for example `192.168.1.42`), or `null` when no eligible private
  /// LAN interface is connected.
  Future<String?> resolvePrivateLanIpv4();
}

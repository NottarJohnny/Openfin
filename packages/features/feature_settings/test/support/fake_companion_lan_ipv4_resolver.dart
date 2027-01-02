import 'package:feature_settings/src/data/companion/companion_lan_ipv4_resolver.dart';

/// Deterministic [CompanionLanIpv4Resolver] test double returning a configured
/// IPv4 address (or `null` when simulating an offline / cellular-only device).
final class FakeCompanionLanIpv4Resolver implements CompanionLanIpv4Resolver {
  /// Creates a [FakeCompanionLanIpv4Resolver].
  FakeCompanionLanIpv4Resolver({this.ipv4Address});

  /// IPv4 address returned by [resolvePrivateLanIpv4].
  String? ipv4Address;

  @override
  Future<String?> resolvePrivateLanIpv4() async => ipv4Address;
}

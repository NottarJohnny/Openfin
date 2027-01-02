import 'dart:io';

import 'package:openfin_core/openfin_core.dart';

import 'companion_lan_ipv4_resolver.dart';

/// `dart:io` implementation of [CompanionLanIpv4Resolver] inspecting active
/// OS network interfaces to select a private RFC 1918 Wi-Fi or Ethernet IPv4
/// address while excluding loopback, cellular, VPN tunnel, and virtual bridge
/// interfaces.
final class IoCompanionLanIpv4Resolver implements CompanionLanIpv4Resolver {
  /// Creates an [IoCompanionLanIpv4Resolver].
  const IoCompanionLanIpv4Resolver();

  static const List<String> _excludedInterfacePrefixes = <String>[
    'lo',
    'tun',
    'tap',
    'utun',
    'wg',
    'ppp',
    'rmnet',
    'ccmni',
    'pdp_ip',
    'docker',
    'br-',
    'veth',
    'virbr',
    'dummy',
    'tailscale',
    'zt',
    'awdl',
    'llw',
  ];

  static const List<String> _preferredLanInterfacePrefixes = <String>[
    'eth',
    'en',
    'wlan',
    'wifi',
    'wi-fi',
    'wl',
  ];

  @override
  Future<String?> resolvePrivateLanIpv4() async {
    final List<NetworkInterface> interfaces;
    try {
      interfaces = await NetworkInterface.list(type: InternetAddressType.IPv4);
    } on SocketException {
      return null;
    }

    String? fallbackRfc1918Address;

    for (final NetworkInterface networkInterface in interfaces) {
      final String lowerName = networkInterface.name.trim().toLowerCase();
      if (_isExcludedInterfaceName(lowerName)) {
        continue;
      }

      for (final InternetAddress address in networkInterface.addresses) {
        final String candidateIp = address.address.trim();
        // WHY: Enforce strict RFC 1918 private LAN ranges (`10/8`, `172.16/12`,
        // `192.168/16`) so the Phone Companion listener never binds to a public
        // WAN, CGNAT cellular, link-local, or wildcard interface.
        if (!IpCidrValidator.isRfc1918Ipv4Address(candidateIp)) {
          continue;
        }
        if (_isPreferredLanInterfaceName(lowerName)) {
          return candidateIp;
        }
        fallbackRfc1918Address ??= candidateIp;
      }
    }

    return fallbackRfc1918Address;
  }

  static bool _isExcludedInterfaceName(String lowerName) {
    for (final String prefix in _excludedInterfacePrefixes) {
      if (lowerName == prefix || lowerName.startsWith(prefix)) {
        return true;
      }
    }
    return false;
  }

  static bool _isPreferredLanInterfaceName(String lowerName) {
    for (final String prefix in _preferredLanInterfacePrefixes) {
      if (lowerName.startsWith(prefix)) {
        return true;
      }
    }
    return false;
  }
}

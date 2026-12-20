import 'dart:io';

import 'package:openfin_core/openfin_core.dart';

import '../../domain/lan_ipv4_address_resolver.dart';

/// Platform `dart:io` implementation of [LanIpv4AddressResolver] selecting the
/// host's active private RFC 1918 Wi-Fi or wired LAN IPv4 address while
/// explicitly excluding loopback, cellular, VPN/tunnel, and virtual bridge
/// interfaces.
final class PlatformLanIpv4AddressResolver implements LanIpv4AddressResolver {
  /// Creates a [PlatformLanIpv4AddressResolver] with an optional custom
  /// [interfaceLister] for deterministic testing.
  PlatformLanIpv4AddressResolver({
    Future<List<NetworkInterface>> Function()? interfaceLister,
  }) : _interfaceLister = interfaceLister;

  /// Interface name prefixes known to represent loopback, cellular modems,
  /// kernel/userspace VPN tunnels, container bridges, or Apple peer-to-peer
  /// links that must never be bound for LAN Cast relaying.
  static const List<String> _excludedInterfacePrefixes = <String>[
    'lo',
    'rmnet',
    'v4-rmnet',
    'ccmni',
    'clat',
    'pdp_ip',
    'utun',
    'tun',
    'tap',
    'wg',
    'ppp',
    'ipsec',
    'docker',
    'br-',
    'veth',
    'virbr',
    'vmnet',
    'vboxnet',
    'awdl',
    'llw',
    'anpi',
    'tailscale',
    'zt',
    'dummy',
  ];

  /// Preferred Wi-Fi and wired LAN interface name prefixes prioritized ahead
  /// of generic non-excluded interfaces (for example `wlan0` on Android,
  /// `en0` on iOS/macOS, `eth0` on Linux, or `Wi-Fi` / `Ethernet` on Windows).
  static const List<String> _preferredLanInterfacePrefixes = <String>[
    'wlan',
    'wi-fi',
    'wifi',
    'en0',
    'en1',
    'eth',
    'ethernet',
    'lan',
  ];

  final Future<List<NetworkInterface>> Function()? _interfaceLister;

  @override
  Future<String?> resolveActiveLanIpv4() async {
    try {
      final List<NetworkInterface> interfaces = _interfaceLister != null
          ? await _interfaceLister()
          : await NetworkInterface.list(type: InternetAddressType.IPv4);

      String? fallbackRfc1918Address;

      for (final NetworkInterface networkInterface in interfaces) {
        final String lowerName = networkInterface.name.trim().toLowerCase();
        if (_isExcludedInterfaceName(lowerName)) {
          continue;
        }

        final String? candidateAddress = _extractFirstRfc1918Ipv4(
          networkInterface.addresses,
        );
        if (candidateAddress == null) {
          continue;
        }

        if (_isPreferredLanInterfaceName(lowerName)) {
          return candidateAddress;
        }
        fallbackRfc1918Address ??= candidateAddress;
      }

      return fallbackRfc1918Address;
    } on Object {
      // Fail closed when the OS cannot enumerate local interfaces (for example
      // restricted sandbox or offline airplane mode).
      return null;
    }
  }

  static bool _isExcludedInterfaceName(String lowerName) {
    for (final String excludedPrefix in _excludedInterfacePrefixes) {
      if (lowerName == excludedPrefix || lowerName.startsWith(excludedPrefix)) {
        return true;
      }
    }
    return false;
  }

  static bool _isPreferredLanInterfaceName(String lowerName) {
    for (final String preferredPrefix in _preferredLanInterfacePrefixes) {
      if (lowerName == preferredPrefix ||
          lowerName.startsWith(preferredPrefix)) {
        return true;
      }
    }
    return false;
  }

  static String? _extractFirstRfc1918Ipv4(List<InternetAddress> addresses) {
    for (final InternetAddress internetAddress in addresses) {
      if (internetAddress.type != InternetAddressType.IPv4 ||
          internetAddress.isLoopback ||
          internetAddress.isLinkLocal) {
        continue;
      }
      final String candidate = internetAddress.address.trim();
      if (IpCidrValidator.isRfc1918Ipv4Address(candidate)) {
        return IpCidrValidator.tryNormalizeIpAddress(candidate);
      }
    }
    return null;
  }
}

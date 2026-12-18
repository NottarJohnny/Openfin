import 'package:meta/meta.dart';

import 'ip_cidr_block.dart';
import 'ip_cidr_validator.dart';
import 'wireguard_interface_config.dart';
import 'wireguard_peer_config.dart';

/// Immutable standard WireGuard tunnel profile combining a user-friendly
/// [profileName], client [interfaceConfig], and server [peerConfig].
///
/// Persisted exclusively inside `SecureKeyValueStore` (`ADR-0013`) and never
/// written to cleartext `LocalKeyValueStore` or disk `.conf` files.
@immutable
final class WireguardTunnelProfile {
  /// Creates an immutable [WireguardTunnelProfile].
  const WireguardTunnelProfile({
    required this.profileName,
    required this.interfaceConfig,
    required this.peerConfig,
  });

  /// Fallback display name used when an imported or manual profile omits a name.
  static const String defaultProfileName = 'WireGuard';

  /// Display label identifying this WireGuard profile in `Settings → Network & VPN`.
  final String profileName;

  /// Client `[Interface]` key, tunnel IP(s), optional tunnel DNS, and MTU.
  final WireguardInterfaceConfig interfaceConfig;

  /// Remote server `[Peer]` public key, optional PSK, UDP endpoint, and `AllowedIPs`.
  final WireguardPeerConfig peerConfig;

  /// Returns `true` when at least one tunnel-internal DNS server IP is
  /// configured under `[Interface] DNS`.
  bool get hasTunnelDns => interfaceConfig.dnsServers.isNotEmpty;

  /// Parses [WireguardPeerConfig.allowedIps] into immutable [IpCidrBlock]
  /// instances for subnet validation.
  List<IpCidrBlock> get parsedAllowedIpBlocks {
    final List<IpCidrBlock> blocks = <IpCidrBlock>[];
    for (final String rawCidr in peerConfig.allowedIps) {
      final IpCidrBlock? parsed = IpCidrValidator.tryParseCidr(rawCidr);
      if (parsed != null) {
        blocks.add(parsed);
      }
    }
    return List<IpCidrBlock>.unmodifiable(blocks);
  }

  /// Returns a copy of this profile with any supplied fields replaced.
  WireguardTunnelProfile copyWith({
    String? profileName,
    WireguardInterfaceConfig? interfaceConfig,
    WireguardPeerConfig? peerConfig,
  }) {
    return WireguardTunnelProfile(
      profileName: profileName ?? this.profileName,
      interfaceConfig: interfaceConfig ?? this.interfaceConfig,
      peerConfig: peerConfig ?? this.peerConfig,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is WireguardTunnelProfile &&
        other.profileName == profileName &&
        other.interfaceConfig == interfaceConfig &&
        other.peerConfig == peerConfig;
  }

  @override
  int get hashCode => Object.hash(profileName, interfaceConfig, peerConfig);

  @override
  String toString() {
    return 'WireguardTunnelProfile('
        'profileName: $profileName, '
        'interfaceConfig: $interfaceConfig, '
        'peerConfig: $peerConfig'
        ')';
  }
}

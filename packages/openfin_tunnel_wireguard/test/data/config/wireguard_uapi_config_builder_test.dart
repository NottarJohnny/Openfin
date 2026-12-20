import 'dart:convert';
import 'dart:typed_data';

import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_tunnel_wireguard/openfin_tunnel_wireguard.dart';
import 'package:test/test.dart';

void main() {
  group('WireguardUapiConfigBuilderTest', () {
    const WireguardUapiConfigBuilder uapiBuilder = WireguardUapiConfigBuilder();

    // Context: A complete WireGuard profile with deterministic 32-byte keys, PSK, keepalive, and two AllowedIPs CIDRs is converted to UAPI text.
    // Expected result: Emits lowercase 64-hex private_key, public_key, preshared_key, replace_peers=true, persistent_keepalive_interval, and allowed_ip lines.
    test('buildUapiConfig_fullProfile_encodesHexKeysAllowedIpsAndKeepalive', () {
      final Uint8List privateKeyBytes = Uint8List.fromList(
        List<int>.generate(32, (int index) => index),
      );
      final Uint8List publicKeyBytes = Uint8List.fromList(
        List<int>.generate(32, (int index) => 255 - index),
      );
      final Uint8List presharedKeyBytes = Uint8List.fromList(
        List<int>.filled(32, 0xAB),
      );

      final WireguardTunnelProfile profile = WireguardTunnelProfile(
        profileName: 'Home',
        interfaceConfig: WireguardInterfaceConfig(
          privateKey: base64Encode(privateKeyBytes),
          addresses: const <String>['10.8.0.2/32'],
          dnsServers: const <String>['10.8.0.1'],
        ),
        peerConfig: WireguardPeerConfig(
          publicKey: base64Encode(publicKeyBytes),
          presharedKey: base64Encode(presharedKeyBytes),
          endpoint: 'vpn.example.com:51820',
          allowedIps: const <String>['10.8.0.0/24', 'fd42:42:42::/64'],
          persistentKeepaliveSeconds: 25,
        ),
      );

      final ObjectResult<String> uapiResult = uapiBuilder.buildUapiConfig(
        profile,
      );

      expect(uapiResult.isSuccess, isTrue);
      final List<String> lines = uapiResult.data!.trim().split('\n');
      expect(
        lines,
        contains(
          'private_key=000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f',
        ),
      );
      expect(lines, contains('replace_peers=true'));
      expect(
        lines,
        contains(
          'public_key=fffefdfcfbfaf9f8f7f6f5f4f3f2f1f0efeeedecebeae9e8e7e6e5e4e3e2e1e0',
        ),
      );
      expect(lines, contains('preshared_key=${'ab' * 32}'));
      expect(lines, contains('endpoint=vpn.example.com:51820'));
      expect(lines, contains('persistent_keepalive_interval=25'));
      expect(lines, contains('replace_allowed_ips=true'));
      expect(lines, contains('allowed_ip=10.8.0.0/24'));
      expect(lines, contains('allowed_ip=fd42:42:42::/64'));
    });

    // Context: WireGuard profiles omit persistentKeepaliveSeconds (null), explicitly disable it (0), or set a custom interval (30).
    // Expected result: null defaults to persistent_keepalive_interval=25, explicit 0 emits 0, and explicit 30 emits 30.
    test(
      'buildUapiConfig_keepaliveVariants_defaultsNullTo25AndPreservesExplicitValues',
      () {
        final String privateKey = base64Encode(
          Uint8List.fromList(List<int>.generate(32, (int index) => index + 1)),
        );
        final String peerPublicKey = base64Encode(
          Uint8List.fromList(
            List<int>.generate(32, (int index) => 250 - index),
          ),
        );

        WireguardTunnelProfile buildProfileWithKeepalive(int? keepalive) {
          return WireguardTunnelProfile(
            profileName: 'Home',
            interfaceConfig: WireguardInterfaceConfig(
              privateKey: privateKey,
              addresses: const <String>['10.8.0.2/32'],
            ),
            peerConfig: WireguardPeerConfig(
              publicKey: peerPublicKey,
              endpoint: '203.0.113.10:51820',
              allowedIps: const <String>['10.8.0.0/24'],
              persistentKeepaliveSeconds: keepalive,
            ),
          );
        }

        final ObjectResult<String> nullKeepaliveResult = uapiBuilder
            .buildUapiConfig(buildProfileWithKeepalive(null));
        final ObjectResult<String> zeroKeepaliveResult = uapiBuilder
            .buildUapiConfig(buildProfileWithKeepalive(0));
        final ObjectResult<String> customKeepaliveResult = uapiBuilder
            .buildUapiConfig(buildProfileWithKeepalive(30));

        expect(nullKeepaliveResult.isSuccess, isTrue);
        expect(
          nullKeepaliveResult.data!.trim().split('\n'),
          contains('persistent_keepalive_interval=25'),
        );

        expect(zeroKeepaliveResult.isSuccess, isTrue);
        expect(
          zeroKeepaliveResult.data!.trim().split('\n'),
          contains('persistent_keepalive_interval=0'),
        );

        expect(customKeepaliveResult.isSuccess, isTrue);
        expect(
          customKeepaliveResult.data!.trim().split('\n'),
          contains('persistent_keepalive_interval=30'),
        );
      },
    );
  });
}

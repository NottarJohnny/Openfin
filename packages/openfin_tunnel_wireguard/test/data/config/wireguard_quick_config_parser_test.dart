import 'dart:convert';
import 'dart:typed_data';

import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_tunnel_wireguard/openfin_tunnel_wireguard.dart';
import 'package:test/test.dart';

void main() {
  group('WireguardQuickConfigParserTest', () {
    const WireguardQuickConfigParser parser = WireguardQuickConfigParser();
    final String validPrivateKey = base64Encode(
      Uint8List.fromList(List<int>.generate(32, (int index) => index + 1)),
    );
    final String validPeerPublicKey = base64Encode(
      Uint8List.fromList(List<int>.generate(32, (int index) => 240 - index)),
    );
    final String validPresharedKey = base64Encode(
      Uint8List.fromList(List<int>.generate(32, (int index) => index + 50)),
    );

    // Context: A standard wg-quick .conf export includes # Name comments, inline comments, DNS, MTU, PSK, Keepalive, and PostUp/PostDown/SaveConfig/Table hooks.
    // Expected result: Parses into a normalized WireguardTunnelProfile while safely ignoring all host-OS shell hooks.
    test(
      'parse_standardWgQuickConfWithCommentsAndPostUp_ignoresHooksAndReturnsProfile',
      () {
        final String wgQuickConfig =
            '''
# Name: Home Media Stack
[Interface]
PrivateKey = $validPrivateKey # client secret
Address = 10.8.0.2/32, fd42:42:42::2/64
DNS = 10.8.0.1, fd42:42:42::1
MTU = 1380
Table = off
SaveConfig = true
PreUp = echo preup
PostUp = iptables -A FORWARD -i %i -j ACCEPT
PreDown = echo predown
PostDown = iptables -D FORWARD -i %i -j ACCEPT

[Peer]
PublicKey = $validPeerPublicKey
PresharedKey = $validPresharedKey
Endpoint = VPN.Home.Example.com:51820 # external UDP port
AllowedIPs = 10.8.0.0/24, 192.168.1.0/24
PersistentKeepalive = 25
''';

        final ObjectResult<WireguardTunnelProfile> result = parser.parse(
          wgQuickConfig,
        );

        expect(result.isSuccess, isTrue);
        final WireguardTunnelProfile profile = result.data!;
        expect(profile.profileName, 'Home Media Stack');
        expect(profile.interfaceConfig.privateKey, validPrivateKey);
        expect(profile.interfaceConfig.addresses, const <String>[
          '10.8.0.2/32',
          'fd42:42:42::2/64',
        ]);
        expect(profile.interfaceConfig.dnsServers, const <String>[
          '10.8.0.1',
          'fd42:42:42::1',
        ]);
        expect(profile.interfaceConfig.mtu, 1380);
        expect(profile.peerConfig.publicKey, validPeerPublicKey);
        expect(profile.peerConfig.presharedKey, validPresharedKey);
        expect(profile.peerConfig.endpoint, 'vpn.home.example.com:51820');
        expect(profile.peerConfig.allowedIps, const <String>[
          '10.8.0.0/24',
          '192.168.1.0/24',
        ]);
        expect(profile.peerConfig.persistentKeepaliveSeconds, 25);

        final ObjectResult<WireguardTunnelProfile> filenameNamedResult = parser
            .parse(wgQuickConfig, suggestedProfileName: 'pi-vpn');
        expect(filenameNamedResult.data?.profileName, 'pi-vpn');
      },
    );

    // Context: Malformed .conf inputs omit [Peer], repeat sections, or supply malformed keys without equals signs.
    // Expected result: Returns ResultStatus.validationError and never echoes raw secret material in technicalMessage.
    test(
      'parse_missingSectionOrInvalidKey_returnsValidationErrorWithRedactedMessage',
      () {
        const String rawSecretFragment = 'SUPER_SECRET_LEAK_CANDIDATE_12345';
        final List<String> malformedConfigs = <String>[
          '',
          '[Interface]\nPrivateKey = $validPrivateKey\nAddress = 10.8.0.2/32',
          '[Interface]\n$rawSecretFragment\n[Peer]\nPublicKey = $validPeerPublicKey',
          '[Interface]\nPrivateKey = $rawSecretFragment\nAddress = 10.8.0.2/32\n[Peer]\nPublicKey = $validPeerPublicKey\nEndpoint = vpn.example.com:51820\nAllowedIPs = 10.8.0.0/24',
          '[Interface]\nPrivateKey = $validPrivateKey\nAddress = 10.8.0.2/32\n[Interface]\nAddress = 10.8.0.3/32\n[Peer]\nPublicKey = $validPeerPublicKey\nEndpoint = vpn.example.com:51820\nAllowedIPs = 10.8.0.0/24',
          '[Interface]\nPrivateKey = $validPrivateKey\nAddress = 10.8.0.2/32\n[Peer]\nPublicKey = $validPeerPublicKey\nEndpoint = vpn.example.com:51820\nAllowedIPs = 10.8.0.0/24\n[Peer]\nPublicKey = $validPeerPublicKey',
        ];

        for (final String malformedConfig in malformedConfigs) {
          final ObjectResult<WireguardTunnelProfile> result = parser.parse(
            malformedConfig,
          );
          expect(result.status, ResultStatus.validationError);
          expect(
            result.error?.technicalMessage,
            isNot(contains(rawSecretFragment)),
          );
        }
      },
    );
  });
}

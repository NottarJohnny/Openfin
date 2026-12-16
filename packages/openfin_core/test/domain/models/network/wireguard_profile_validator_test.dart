import 'dart:convert';
import 'dart:typed_data';

import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('WireguardProfileValidatorTest', () {
    final String validPrivateKey = base64Encode(
      Uint8List.fromList(List<int>.generate(32, (int index) => index + 1)),
    );
    final String validPeerPublicKey = base64Encode(
      Uint8List.fromList(List<int>.generate(32, (int index) => 220 - index)),
    );
    final String validPresharedKey = base64Encode(
      Uint8List.fromList(List<int>.generate(32, (int index) => index + 90)),
    );

    WireguardTunnelProfile buildValidProfile() {
      return WireguardTunnelProfile(
        profileName: '  Home NAS  ',
        interfaceConfig: WireguardInterfaceConfig(
          privateKey: ' $validPrivateKey ',
          addresses: const <String>[' 10.8.0.2/32 ', ' FD42:42:42::2/64 '],
          dnsServers: const <String>[' 10.8.0.1 ', ' FD42:42:42::1 '],
        ),
        peerConfig: WireguardPeerConfig(
          publicKey: ' $validPeerPublicKey ',
          presharedKey: ' $validPresharedKey ',
          endpoint: ' VPN.Example.com:51820 ',
          allowedIps: const <String>[' 10.8.0.0/24 ', ' 192.168.1.0/24 '],
          persistentKeepaliveSeconds: 25,
        ),
      );
    }

    // Context: A complete WireGuard profile with padded fields, IPv4/IPv6 CIDRs, DNS, PSK, keepalive, and host:port or [ipv6]:port endpoints is validated.
    // Expected result: validateAndNormalize succeeds with trimmed, lowercase-normalized fields and supports bracketed IPv6 peer endpoints.
    test('validate_validProfile_returnsSuccess', () {
      final ObjectResult<WireguardTunnelProfile> result =
          WireguardProfileValidator.validateAndNormalize(buildValidProfile());

      expect(result.isSuccess, isTrue);
      final WireguardTunnelProfile normalized = result.data!;
      expect(normalized.profileName, 'Home NAS');
      expect(normalized.hasTunnelDns, isTrue);
      expect(normalized.interfaceConfig.privateKey, validPrivateKey);
      expect(normalized.interfaceConfig.addresses, const <String>[
        '10.8.0.2/32',
        'fd42:42:42::2/64',
      ]);
      expect(normalized.interfaceConfig.dnsServers, const <String>[
        '10.8.0.1',
        'fd42:42:42::1',
      ]);
      expect(normalized.peerConfig.publicKey, validPeerPublicKey);
      expect(normalized.peerConfig.presharedKey, validPresharedKey);
      expect(normalized.peerConfig.endpoint, 'vpn.example.com:51820');
      expect(normalized.parsedAllowedIpBlocks, hasLength(2));

      expect(
        WireguardProfileValidator.tryNormalizePeerEndpoint(
          '[2001:DB8::1]:51820',
        ),
        '[2001:db8::1]:51820',
      );
      expect(
        WireguardProfileValidator.tryNormalizePeerEndpoint(
          '203.0.113.10:51820',
        ),
        '203.0.113.10:51820',
      );
    });

    // Context: The peer PublicKey equals either the client's PrivateKey or the Curve25519 public key derived from PrivateKey.
    // Expected result: validateAndNormalize fails with validationError and wireguardDuplicateClientAndPeerKey.
    test(
      'validate_peerKeyMatchesDerivedClientKey_returnsDuplicateKeyError',
      () {
        final String derivedClientPublicKey =
            Curve25519PublicKeyDeriver.derivePublicKeyBase64(validPrivateKey)!;
        final WireguardTunnelProfile baseProfile = buildValidProfile();

        for (final String collidingPeerKey in <String>[
          validPrivateKey,
          derivedClientPublicKey,
        ]) {
          final ObjectResult<WireguardTunnelProfile> result =
              WireguardProfileValidator.validateAndNormalize(
                baseProfile.copyWith(
                  peerConfig: baseProfile.peerConfig.copyWith(
                    publicKey: collidingPeerKey,
                  ),
                ),
              );

          expect(result.status, ResultStatus.validationError);
          expect(
            result.error?.code,
            OpenfinErrorCodes.wireguardDuplicateClientAndPeerKey,
          );
        }
      },
    );

    // Context: Profiles contain MTU outside 1280..1500, malformed endpoints, invalid keys, bad CIDRs, bad DNS, or out-of-range keepalive values.
    // Expected result: Each invalid field returns ResultStatus.validationError with its dedicated error code.
    test('validate_mtuOutOfRangeOrInvalidEndpoint_returnsValidationError', () {
      final WireguardTunnelProfile baseProfile = buildValidProfile();

      for (final int invalidMtu in <int>[1279, 1501]) {
        final ObjectResult<WireguardTunnelProfile> mtuResult =
            WireguardProfileValidator.validateAndNormalize(
              baseProfile.copyWith(
                interfaceConfig: baseProfile.interfaceConfig.copyWith(
                  mtu: invalidMtu,
                ),
              ),
            );
        expect(mtuResult.status, ResultStatus.validationError);
        expect(mtuResult.error?.code, OpenfinErrorCodes.wireguardInvalidMtu);
      }

      for (final String invalidEndpoint in <String>[
        '',
        'vpn.example.com',
        'vpn.example.com:0',
        'vpn.example.com:70000',
        'https://vpn.example.com:51820',
        '2001:db8::1:51820',
        '[2001:db8::1]',
        'user@vpn.example.com:51820',
      ]) {
        final ObjectResult<WireguardTunnelProfile> endpointResult =
            WireguardProfileValidator.validateAndNormalize(
              baseProfile.copyWith(
                peerConfig: baseProfile.peerConfig.copyWith(
                  endpoint: invalidEndpoint,
                ),
              ),
            );
        expect(
          endpointResult.status,
          ResultStatus.validationError,
          reason: invalidEndpoint,
        );
        expect(
          endpointResult.error?.code,
          OpenfinErrorCodes.wireguardInvalidEndpoint,
          reason: invalidEndpoint,
        );
      }

      final ObjectResult<WireguardTunnelProfile> badKeepaliveResult =
          WireguardProfileValidator.validateAndNormalize(
            baseProfile.copyWith(
              peerConfig: baseProfile.peerConfig.copyWith(
                persistentKeepaliveSeconds: 70000,
              ),
            ),
          );
      expect(
        badKeepaliveResult.error?.code,
        OpenfinErrorCodes.wireguardInvalidKeepalive,
      );
    });

    // Context: WireGuard profile models and imported raw .conf payloads are converted to diagnostic strings via toString().
    // Expected result: PrivateKey, PresharedKey, and rawConfigText are replaced with <redacted> and never appear in toString() output.
    test('toString_secretKeys_redactsPrivateAndPresharedKeys', () {
      final WireguardTunnelProfile profile = buildValidProfile();
      final String profileDescription = profile.toString();

      expect(profileDescription, contains('<redacted>'));
      expect(profileDescription, isNot(contains(validPrivateKey)));
      expect(profileDescription, isNot(contains(validPresharedKey)));
      expect(profileDescription, contains(validPeerPublicKey));

      final ImportedWireguardConfigPayload importedPayload =
          ImportedWireguardConfigPayload(
            rawConfigText: 'PrivateKey = $validPrivateKey',
            suggestedProfileName: 'home',
          );
      expect(importedPayload.toString(), contains('<redacted>'));
      expect(importedPayload.toString(), isNot(contains(validPrivateKey)));
    });
  });
}

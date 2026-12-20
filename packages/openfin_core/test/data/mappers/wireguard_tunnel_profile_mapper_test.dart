import 'dart:convert';
import 'dart:typed_data';

import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_core/src/data/mappers/wireguard_tunnel_profile_mapper.dart';
import 'package:test/test.dart';

void main() {
  group('WireguardTunnelProfileMapperTest', () {
    const WireguardTunnelProfileMapper mapper = WireguardTunnelProfileMapper();

    final String validPrivateKey = base64Encode(
      Uint8List.fromList(List<int>.generate(32, (int index) => index + 3)),
    );
    final String validPeerPublicKey = base64Encode(
      Uint8List.fromList(List<int>.generate(32, (int index) => 240 - index)),
    );

    String buildProfileJson({required int mtu, int? schemaVersion}) {
      return jsonEncode(<String, Object?>{
        'schemaVersion': ?schemaVersion,
        'profileName': 'Home WireGuard',
        'interface': <String, Object?>{
          'privateKey': validPrivateKey,
          'addresses': const <String>['10.8.0.2/32'],
          'dnsServers': const <String>['10.8.0.1'],
          'mtu': mtu,
        },
        'peer': <String, Object?>{
          'publicKey': validPeerPublicKey,
          'endpoint': 'vpn.example.com:51820',
          'allowedIps': const <String>['10.8.0.0/24'],
          'persistentKeepaliveSeconds': 25,
        },
      });
    }

    // Context: A legacy schema v1 JSON record (omitting schemaVersion) carries the old default MTU of 1420.
    // Expected result: Migrates MTU to 1280 and reports didMigrateLegacyMtu == true.
    test(
      'decodeFromJsonWithMigrationStatus_legacyDefaultMtu1420_migratesTo1280',
      () {
        final ObjectResult<
          ({WireguardTunnelProfile profile, bool didMigrateLegacyMtu})
        >
        decoded = mapper.decodeFromJsonWithMigrationStatus(
          buildProfileJson(mtu: 1420),
          ResultActionType.fetch,
        );

        expect(decoded.isSuccess, isTrue);
        expect(decoded.data?.didMigrateLegacyMtu, isTrue);
        expect(decoded.data?.profile.interfaceConfig.mtu, 1280);
      },
    );

    // Context: A legacy schema v1 JSON record carries a custom user-configured MTU of 1360.
    // Expected result: Preserves custom MTU 1360 untouched and reports didMigrateLegacyMtu == false.
    test(
      'decodeFromJsonWithMigrationStatus_legacyCustomMtu1360_preservesMtu',
      () {
        final ObjectResult<
          ({WireguardTunnelProfile profile, bool didMigrateLegacyMtu})
        >
        decoded = mapper.decodeFromJsonWithMigrationStatus(
          buildProfileJson(mtu: 1360),
          ResultActionType.fetch,
        );

        expect(decoded.isSuccess, isTrue);
        expect(decoded.data?.didMigrateLegacyMtu, isFalse);
        expect(decoded.data?.profile.interfaceConfig.mtu, 1360);
      },
    );

    // Context: A schema v2 JSON record explicitly persists MTU 1420 after the RFC 8200 upgrade.
    // Expected result: Preserves explicit v2 MTU 1420 verbatim and reports didMigrateLegacyMtu == false.
    test(
      'decodeFromJsonWithMigrationStatus_schemaV2ExplicitMtu1420_preservesMtu',
      () {
        final ObjectResult<
          ({WireguardTunnelProfile profile, bool didMigrateLegacyMtu})
        >
        decoded = mapper.decodeFromJsonWithMigrationStatus(
          buildProfileJson(schemaVersion: 2, mtu: 1420),
          ResultActionType.fetch,
        );

        expect(decoded.isSuccess, isTrue);
        expect(decoded.data?.didMigrateLegacyMtu, isFalse);
        expect(decoded.data?.profile.interfaceConfig.mtu, 1420);
      },
    );

    // Context: A normalized profile is encoded to JSON by WireguardTunnelProfileMapper.
    // Expected result: Persisted JSON always tags schemaVersion 2.
    test('encodeToJson_validProfile_writesSchemaVersion2', () {
      final WireguardTunnelProfile profile = WireguardTunnelProfile(
        profileName: 'Home WireGuard',
        interfaceConfig: WireguardInterfaceConfig(
          privateKey: validPrivateKey,
          addresses: const <String>['10.8.0.2/32'],
          dnsServers: const <String>['10.8.0.1'],
          mtu: 1420,
        ),
        peerConfig: WireguardPeerConfig(
          publicKey: validPeerPublicKey,
          endpoint: 'vpn.example.com:51820',
          allowedIps: const <String>['10.8.0.0/24'],
        ),
      );

      final Map<String, Object?> encodedJson =
          jsonDecode(mapper.encodeToJson(profile)) as Map<String, Object?>;

      expect(encodedJson['schemaVersion'], 2);
      final Map<String, Object?> interfaceMap =
          encodedJson['interface']! as Map<String, Object?>;
      expect(interfaceMap['mtu'], 1420);
    });
  });
}

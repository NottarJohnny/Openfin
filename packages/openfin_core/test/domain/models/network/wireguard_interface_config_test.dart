import 'dart:convert';
import 'dart:typed_data';

import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('WireguardInterfaceConfigTest', () {
    final String samplePrivateKey = base64Encode(
      Uint8List.fromList(List<int>.generate(32, (int index) => index + 1)),
    );

    // Context: A WireguardInterfaceConfig is constructed without specifying an explicit MTU override.
    // Expected result: Uses the RFC 8200 residential ISP-safe default MTU of 1280 bytes and redacts privateKey in toString.
    test('constructor_defaultMtu_uses1280Bytes', () {
      final WireguardInterfaceConfig interfaceConfig = WireguardInterfaceConfig(
        privateKey: samplePrivateKey,
        addresses: const <String>['10.8.0.2/32'],
        dnsServers: const <String>['10.8.0.1'],
      );

      expect(WireguardInterfaceConfig.defaultMtu, 1280);
      expect(interfaceConfig.mtu, 1280);
      expect(
        interfaceConfig.toString(),
        contains(WireguardInterfaceConfig.redactedSecretPlaceholder),
      );
      expect(interfaceConfig.toString(), isNot(contains(samplePrivateKey)));
    });
  });
}

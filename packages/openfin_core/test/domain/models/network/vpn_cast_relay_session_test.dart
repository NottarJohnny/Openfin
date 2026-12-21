import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('VpnCastRelaySessionTest', () {
    // Context: An active VpnCastRelaySession holds a 256-bit `/c/<64-hex-token>` relayBaseUrl and is serialized via toString().
    // Expected result: toString masks the 64-hex capability token with `<redacted-cast-token>` while keeping non-secret bind metadata visible.
    test('toString_masksCastRelayToken', () {
      const String secretToken =
          '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
      final VpnCastRelaySession session = VpnCastRelaySession(
        relayBaseUrl: 'http://192.168.1.42:54321/c/$secretToken',
        bindIpv4: '192.168.1.42',
        port: 54321,
        upstreamOrigin: 'http://10.8.0.10:8096',
        pinnedReceiverIpv4: '192.168.1.88',
        allowlist: VpnCastRelayAllowlist(
          exactPaths: const <String>['/Videos/item1/stream.mp4'],
          hlsDirectoryPrefixes: const <String>['/Videos/item1/'],
        ),
      );

      final String rendered = session.toString();

      expect(rendered, isNot(contains(secretToken)));
      expect(
        rendered,
        contains(
          'http://192.168.1.42:54321/c/${OpenfinServerUrlValidator.redactedCastRelayTokenPlaceholder}',
        ),
      );
      expect(rendered, contains('bindIpv4: 192.168.1.42'));
      expect(rendered, contains('pinnedReceiverIpv4: 192.168.1.88'));
    });
  });
}

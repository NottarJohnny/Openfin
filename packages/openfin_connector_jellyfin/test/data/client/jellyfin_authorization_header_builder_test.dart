import 'package:openfin_connector_jellyfin/src/data/client/jellyfin_authorization_header_builder.dart';
import 'package:test/test.dart';

void main() {
  group('JellyfinAuthorizationHeaderBuilderTest', () {
    // Context: Building a Jellyfin MediaBrowser authorization header for an unauthenticated endpoint (no accessToken).
    // Expected result: Formats Client, Device, DeviceId, and Version parameters while omitting Token.
    test('buildHeader_withoutToken_formatsMediaBrowserHeader', () {
      final String header = JellyfinAuthorizationHeaderBuilder.buildHeader(
        clientName: 'Openfin',
        deviceName: 'Openfin Mobile',
        deviceId: 'device-uuid-001',
        clientVersion: '1.2.0',
      );

      expect(
        header,
        'MediaBrowser Client="Openfin", Device="Openfin Mobile", '
        'DeviceId="device-uuid-001", Version="1.2.0"',
      );
      expect(header, isNot(contains('Token=')));
    });

    // Context: Building a Jellyfin MediaBrowser authorization header with a non-empty access token.
    // Expected result: Appends the Token="..." parameter after Version.
    test('buildHeader_withToken_appendsTokenParameter', () {
      final String header = JellyfinAuthorizationHeaderBuilder.buildHeader(
        clientName: 'Openfin',
        deviceName: 'Openfin Mobile',
        deviceId: 'device-uuid-001',
        clientVersion: '1.2.0',
        accessToken: 'jf-token-abc',
      );

      expect(
        header,
        'MediaBrowser Client="Openfin", Device="Openfin Mobile", '
        'DeviceId="device-uuid-001", Version="1.2.0", Token="jf-token-abc"',
      );
    });

    // Context: Header parameters contain double quotes, CR/LF line breaks, and ASCII control characters.
    // Expected result: Strips all unsafe quotes and control characters so the MediaBrowser header cannot be injected or malformed.
    test('buildHeader_withQuotesAndControlChars_sanitizesParameters', () {
      final String header = JellyfinAuthorizationHeaderBuilder.buildHeader(
        clientName: 'Open"fin\r\n',
        deviceName: 'My "TV"\x00Device\t',
        deviceId: 'dev"\x1Fid\x7F',
        clientVersion: '1.0"\n',
        accessToken: 'tok"en\r\n123',
      );

      expect(
        header,
        'MediaBrowser Client="Openfin", Device="My TVDevice", '
        'DeviceId="devid", Version="1.0", Token="token123"',
      );
      expect(header.contains('\r'), isFalse);
      expect(header.contains('\n'), isFalse);
    });
  });
}

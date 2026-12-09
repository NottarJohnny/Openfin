import 'package:openfin_connector_seerr/src/data/client/seerr_cookie_extractor.dart';
import 'package:test/test.dart';

void main() {
  group('SeerrCookieExtractorTest', () {
    // Context: Multiple Set-Cookie headers are returned including reverse-proxy affinity cookies and a Connect.Sid header with attributes.
    // Expected result: Extracts and returns only the canonical connect.sid=<value> pair stripped of all attributes.
    test('extractConnectSid_multipleSetCookieHeaders_returnsCanonicalCookie', () {
      const List<String> headers = <String>[
        'affinity=node-01; Path=/; HttpOnly',
        'Connect.Sid=s%3Atoken-abc-123.signature; Path=/; HttpOnly; Secure; SameSite=Lax',
        'theme=dark; Path=/',
      ];

      final String? extractedCookie = SeerrCookieExtractor.extractSessionCookie(
        headers,
      );

      expect(extractedCookie, 'connect.sid=s%3Atoken-abc-123.signature');
    });

    // Context: Set-Cookie headers are null, empty, lack connect.sid, or carry a blank clearing cookie value.
    // Expected result: Returns null for every case so invalid or empty cookies are never persisted.
    test('extractConnectSid_missingOrBlankCookie_returnsNull', () {
      expect(SeerrCookieExtractor.extractSessionCookie(null), isNull);
      expect(
        SeerrCookieExtractor.extractSessionCookie(const <String>[]),
        isNull,
      );
      expect(
        SeerrCookieExtractor.extractSessionCookie(const <String>[
          'other_cookie=value; Path=/',
          'malformed-cookie-without-equals',
        ]),
        isNull,
      );
      expect(
        SeerrCookieExtractor.extractSessionCookie(const <String>[
          'connect.sid=; Path=/; Expires=Thu, 01 Jan 1970 00:00:00 GMT',
        ]),
        isNull,
      );
    });
  });
}

import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('OpenfinServerUrlValidatorTest', () {
    // Context: Plain HTTP and HTTPS server roots, with and without a custom port.
    // Expected result: Every URL is accepted by isValidHttpOrHttpsUrl.
    test('isValidHttpOrHttpsUrl_httpAndHttpsRoots_returnsTrue', () {
      const List<String> validUrls = <String>[
        'http://192.168.1.20',
        'http://jellyfin.local:8096',
        'https://media.example.com',
        'https://media.example.com:8443',
      ];

      for (final String validUrl in validUrls) {
        expect(
          OpenfinServerUrlValidator.isValidHttpOrHttpsUrl(validUrl),
          isTrue,
          reason: validUrl,
        );
      }
    });

    // Context: Blank, whitespace-only, scheme-less, and non-HTTP(S) inputs.
    // Expected result: Every input is rejected.
    test('isValidHttpOrHttpsUrl_blankOrNonHttpScheme_returnsFalse', () {
      const List<String> invalidUrls = <String>[
        '',
        '   ',
        'jellyfin.local:8096',
        'ftp://media.example.com',
        'file:///etc/passwd',
        'javascript:alert(1)',
        'ws://media.example.com',
        'https://',
        'http:///no-host',
      ];

      for (final String invalidUrl in invalidUrls) {
        expect(
          OpenfinServerUrlValidator.isValidHttpOrHttpsUrl(invalidUrl),
          isFalse,
          reason: invalidUrl,
        );
      }
    });

    // Context: URLs embedding userInfo credentials, including an empty `@` prefix.
    // Expected result: Every URL is rejected so passwords never travel inside URLs.
    test('tryNormalizeBaseUrl_embeddedUserInfo_returnsNull', () {
      const List<String> credentialUrls = <String>[
        'https://admin:secret@media.example.com',
        'https://admin@media.example.com',
        'https://@media.example.com',
      ];

      for (final String credentialUrl in credentialUrls) {
        expect(
          OpenfinServerUrlValidator.tryNormalizeBaseUrl(credentialUrl),
          isNull,
          reason: credentialUrl,
        );
      }
    });

    // Context: URLs carrying a query string (including a bare `?`) or a fragment (including a bare `#`).
    // Expected result: Every URL is rejected.
    test('tryNormalizeBaseUrl_queryOrFragment_returnsNull', () {
      const List<String> decoratedUrls = <String>[
        'https://media.example.com?api_key=abc',
        'https://media.example.com/?',
        'https://media.example.com/jellyfin#web',
        'https://media.example.com/#',
      ];

      for (final String decoratedUrl in decoratedUrls) {
        expect(
          OpenfinServerUrlValidator.tryNormalizeBaseUrl(decoratedUrl),
          isNull,
          reason: decoratedUrl,
        );
      }
    });

    // Context: Ports outside the valid TCP range (0 and above 65535).
    // Expected result: Both URLs are rejected without throwing.
    test('tryNormalizeBaseUrl_outOfRangePort_returnsNull', () {
      expect(
        OpenfinServerUrlValidator.tryNormalizeBaseUrl('http://host.local:0'),
        isNull,
      );
      expect(
        OpenfinServerUrlValidator.tryNormalizeBaseUrl(
          'http://host.local:70000',
        ),
        isNull,
      );
    });

    // Context: A valid URL surrounded by whitespace and trailing slashes.
    // Expected result: Whitespace is trimmed and every trailing slash is stripped.
    test(
      'tryNormalizeBaseUrl_whitespaceAndTrailingSlashes_returnsCanonicalUrl',
      () {
        expect(
          OpenfinServerUrlValidator.tryNormalizeBaseUrl(
            '  https://media.example.com///  ',
          ),
          'https://media.example.com',
        );
      },
    );

    // Context: A reverse-proxy subpath combined with a custom port and trailing slashes.
    // Expected result: Port and subpath are preserved while trailing slashes are stripped.
    test('tryNormalizeBaseUrl_portAndSubpath_preservesSubpath', () {
      expect(
        OpenfinServerUrlValidator.tryNormalizeBaseUrl(
          'https://media.example.com:8443/jellyfin///',
        ),
        'https://media.example.com:8443/jellyfin',
      );
      expect(
        OpenfinServerUrlValidator.tryNormalizeBaseUrl(
          'http://nas.local:8096/apps/seerr/',
        ),
        'http://nas.local:8096/apps/seerr',
      );
    });

    // Context: A normalized URL is normalized a second time.
    // Expected result: Normalization is idempotent.
    test('tryNormalizeBaseUrl_alreadyNormalized_isIdempotent', () {
      final String? firstPass = OpenfinServerUrlValidator.tryNormalizeBaseUrl(
        ' https://media.example.com:8443/jellyfin/ ',
      );
      expect(firstPass, isNotNull);
      expect(
        OpenfinServerUrlValidator.tryNormalizeBaseUrl(firstPass!),
        firstPass,
      );
    });
  });
}

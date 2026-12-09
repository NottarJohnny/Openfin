import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('OpenfinServerUrlValidatorTest', () {
    // Context: HTTPS server URLs across domain hosts, LAN IPs, IPv6 literals, custom ports, and reverse-proxy subpaths.
    // Expected result: Every HTTPS URL is accepted by isValidHttpsUrl.
    test('isValidHttpsUrl_httpsHostsPortsIpsAndSubpaths_returnsTrue', () {
      const List<String> validUrls = <String>[
        'https://192.168.1.20',
        'https://192.168.1.10:8443/jellyfin',
        'https://jellyfin.local:8920',
        'https://media.example.com',
        'https://media.example.com:8443',
        'https://[2001:db8::1]:8443/seerr',
      ];

      for (final String validUrl in validUrls) {
        expect(
          OpenfinServerUrlValidator.isValidHttpsUrl(validUrl),
          isTrue,
          reason: validUrl,
        );
      }
    });

    // Context: Cleartext HTTP URLs on LAN IP addresses, localhost, mDNS hosts, and public domains.
    // Expected result: Every cleartext HTTP URL is strictly rejected by both isValidHttpsUrl and tryNormalizeBaseUrl.
    test('isValidHttpsUrl_cleartextHttpUrls_returnsFalseAndNull', () {
      const List<String> cleartextHttpUrls = <String>[
        'http://192.168.1.10:8096',
        'http://localhost:5055',
        'http://jellyfin.local:8096/jellyfin',
        'http://media.example.com',
        'HTTP://media.example.com',
      ];

      for (final String cleartextUrl in cleartextHttpUrls) {
        expect(
          OpenfinServerUrlValidator.isValidHttpsUrl(cleartextUrl),
          isFalse,
          reason: cleartextUrl,
        );
        expect(
          OpenfinServerUrlValidator.tryNormalizeBaseUrl(cleartextUrl),
          isNull,
          reason: cleartextUrl,
        );
      }
    });

    // Context: Blank, whitespace-only, scheme-less, hostless, and non-HTTPS scheme inputs.
    // Expected result: Every input is rejected by isValidHttpsUrl.
    test('isValidHttpsUrl_blankOrNonHttpsScheme_returnsFalse', () {
      const List<String> invalidUrls = <String>[
        '',
        '   ',
        'jellyfin.local:8096',
        'ftp://media.example.com',
        'file:///etc/passwd',
        'javascript:alert(1)',
        'ws://media.example.com',
        'wss://media.example.com',
        'https://',
        'https:///no-host',
      ];

      for (final String invalidUrl in invalidUrls) {
        expect(
          OpenfinServerUrlValidator.isValidHttpsUrl(invalidUrl),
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

    // Context: HTTPS URLs carrying ports outside the valid TCP range (0 and above 65535).
    // Expected result: Both URLs are rejected without throwing.
    test('tryNormalizeBaseUrl_outOfRangePort_returnsNull', () {
      expect(
        OpenfinServerUrlValidator.tryNormalizeBaseUrl('https://host.local:0'),
        isNull,
      );
      expect(
        OpenfinServerUrlValidator.tryNormalizeBaseUrl(
          'https://host.local:70000',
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

    // Context: Reverse-proxy subpaths on HTTPS domains and LAN IPs combined with custom ports and trailing slashes.
    // Expected result: Host/IP, port, and subpath are preserved while trailing slashes are stripped.
    test('tryNormalizeBaseUrl_portAndSubpath_preservesSubpath', () {
      expect(
        OpenfinServerUrlValidator.tryNormalizeBaseUrl(
          'https://media.example.com:8443/jellyfin///',
        ),
        'https://media.example.com:8443/jellyfin',
      );
      expect(
        OpenfinServerUrlValidator.tryNormalizeBaseUrl(
          'https://192.168.1.10:8443/apps/seerr/',
        ),
        'https://192.168.1.10:8443/apps/seerr',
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

    // Context: User enters schemeless hostnames with optional custom ports, reverse-proxy subpaths, and trailing slashes.
    // Expected result: Prepends https://, preserves ports and subpaths, and strips trailing slashes and surrounding whitespace.
    test(
      'tryNormalizeUserInputUrl_schemelessHostWithPortAndSubpath_prependsHttpsAndTrimsSlash',
      () {
        expect(
          OpenfinServerUrlValidator.tryNormalizeUserInputUrl(
            'seerr.example.com',
          ),
          'https://seerr.example.com',
        );
        expect(
          OpenfinServerUrlValidator.tryNormalizeUserInputUrl(
            '  seerr.example.com:5055/seerr/  ',
          ),
          'https://seerr.example.com:5055/seerr',
        );
        expect(
          OpenfinServerUrlValidator.tryNormalizeUserInputUrl(
            '192.168.1.25:8443/apps/seerr///',
          ),
          'https://192.168.1.25:8443/apps/seerr',
        );
      },
    );

    // Context: User explicitly enters a cleartext http:// or http: server URL.
    // Expected result: Returns null without silently upgrading to https://.
    test('tryNormalizeUserInputUrl_explicitHttpScheme_returnsNull', () {
      const List<String> cleartextInputs = <String>[
        'http://seerr.example.com',
        'HTTP://seerr.example.com:5055/seerr',
        '  http://192.168.1.10:5055  ',
        'http:seerr.example.com',
      ];

      for (final String cleartextInput in cleartextInputs) {
        expect(
          OpenfinServerUrlValidator.tryNormalizeUserInputUrl(cleartextInput),
          isNull,
          reason: cleartextInput,
        );
      }
    });

    // Context: Distinguishing explicit cleartext HTTP schemes from HTTPS and schemeless inputs.
    // Expected result: Returns true for http:// and http: (case-insensitive) and false for https:// and schemeless hosts.
    test('isExplicitCleartextHttpUrl_httpScheme_returnsTrue', () {
      expect(
        OpenfinServerUrlValidator.isExplicitCleartextHttpUrl(
          'http://seerr.example.com',
        ),
        isTrue,
      );
      expect(
        OpenfinServerUrlValidator.isExplicitCleartextHttpUrl(
          '  HTTP://192.168.1.10:5055 ',
        ),
        isTrue,
      );
      expect(
        OpenfinServerUrlValidator.isExplicitCleartextHttpUrl(
          'http:seerr.example.com',
        ),
        isTrue,
      );
      expect(
        OpenfinServerUrlValidator.isExplicitCleartextHttpUrl(
          'https://seerr.example.com',
        ),
        isFalse,
      );
      expect(
        OpenfinServerUrlValidator.isExplicitCleartextHttpUrl(
          'seerr.example.com:5055',
        ),
        isFalse,
      );
    });

    // Context: User enters non-HTTPS schemes, embedded credentials, query strings, fragments, leading slashes, or whitespace.
    // Expected result: Rejects every invalid input and returns null.
    test(
      'tryNormalizeUserInputUrl_ftpOrEmbeddedCredentialsOrQueryOrFragment_returnsNull',
      () {
        const List<String> invalidUserInputs = <String>[
          '',
          '   ',
          'ftp://seerr.example.com',
          'ws://seerr.example.com',
          'user:pass@seerr.example.com',
          'https://user:pass@seerr.example.com',
          'seerr.example.com?token=secret',
          'seerr.example.com/seerr#section',
          '//seerr.example.com',
          '/seerr',
          'seerr example.com',
        ];

        for (final String invalidInput in invalidUserInputs) {
          expect(
            OpenfinServerUrlValidator.tryNormalizeUserInputUrl(invalidInput),
            isNull,
            reason: invalidInput,
          );
        }
      },
    );
  });
}

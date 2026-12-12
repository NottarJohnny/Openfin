import 'package:openfin_connector_seerr/src/data/client/seerr_search_query_builder.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('SeerrSearchQueryBuilderTest', () {
    const String serverUrl = 'https://seerr.example.com';
    const String sessionCookie = 'connect.sid=s%3Avalid-session';
    final RegExp rfc3986ReservedPattern = RegExp(r"[:/?#\[\]@!$&'()*+,;=]");

    // Context: Raw search query has leading, trailing, and mixed internal whitespace characters.
    // Expected result: Trims outer whitespace and collapses internal whitespace runs into a single ASCII space.
    test(
      'normalizeQuery_leadingTrailingAndMixedWhitespace_trimsAndCollapsesSpaces',
      () {
        final String normalizedQuery = SeerrSearchQueryBuilder.normalizeQuery(
          '  star   wars\t\nepisode  ',
        );

        expect(normalizedQuery, 'star wars episode');
      },
    );

    // Context: Raw search query contains only spaces, tabs, and newlines.
    // Expected result: Returns an empty string so callers can short-circuit without making a network request.
    test('normalizeQuery_whitespaceOnly_returnsEmptyString', () {
      final String normalizedQuery = SeerrSearchQueryBuilder.normalizeQuery(
        '  \t\n ',
      );

      expect(normalizedQuery, isEmpty);
    });

    // Context: Component mixes RFC 3986 unreserved characters (-, _, ., ~) with spaces.
    // Expected result: Preserves unreserved characters, encodes spaces as %20, and emits zero + or reserved characters.
    test(
      'encodeRfc3986Component_spacesAndUnreservedChars_encodesSpacesAsPercent20',
      () {
        final String encodedValue =
            SeerrSearchQueryBuilder.encodeRfc3986Component(
              'Wall-E_2.0~test star wars',
            );

        expect(encodedValue, 'Wall-E_2.0~test%20star%20wars');
        expect(encodedValue, isNot(contains('+')));
        expect(rfc3986ReservedPattern.hasMatch(encodedValue), isFalse);
      },
    );

    // Context: Input contains all 18 RFC 3986 reserved characters and real media titles with apostrophes, exclamations, parentheses, and asterisks.
    // Expected result: Encodes every reserved character as uppercase %XX and leaves zero RFC 3986 reserved characters unencoded.
    test(
      'encodeRfc3986Component_allEighteenReservedChars_encodesAsUppercaseHex',
      () {
        final String encodedReservedCharacters =
            SeerrSearchQueryBuilder.encodeRfc3986Component(
              ":/?#[]@!\$&'()*+,;=",
            );

        expect(
          encodedReservedCharacters,
          '%3A%2F%3F%23%5B%5D%40%21%24%26%27%28%29%2A%2B%2C%3B%3D',
        );
        expect(
          rfc3986ReservedPattern.hasMatch(encodedReservedCharacters),
          isFalse,
        );

        final Map<String, String> expectedTitleEncodings = <String, String>{
          "ocean's eleven": 'ocean%27s%20eleven',
          'shazam!': 'shazam%21',
          'spider-man (2002)': 'spider-man%20%282002%29',
          'm*a*s*h': 'm%2Aa%2As%2Ah',
        };

        for (final MapEntry<String, String> titleEntry
            in expectedTitleEncodings.entries) {
          final String encodedTitle =
              SeerrSearchQueryBuilder.encodeRfc3986Component(titleEntry.key);
          expect(encodedTitle, titleEntry.value);
          expect(rfc3986ReservedPattern.hasMatch(encodedTitle), isFalse);
        }
      },
    );

    // Context: Input contains a literal percent sign and UTF-8 accented characters alongside an apostrophe.
    // Expected result: Percent-encodes once using uppercase UTF-8 hex bytes without double-encoding.
    test(
      'encodeRfc3986Component_literalPercentAndUtf8Accents_encodesOnceUppercase',
      () {
        final String encodedPercentTitle =
            SeerrSearchQueryBuilder.encodeRfc3986Component('100% wolf');
        final String encodedFrenchTitle =
            SeerrSearchQueryBuilder.encodeRfc3986Component(
              "le fabuleux destin d'amélie",
            );

        expect(encodedPercentTitle, '100%25%20wolf');
        expect(encodedPercentTitle, isNot(contains('%2525')));
        expect(encodedPercentTitle, isNot(contains('%2520')));
        expect(rfc3986ReservedPattern.hasMatch(encodedPercentTitle), isFalse);

        expect(encodedFrenchTitle, 'le%20fabuleux%20destin%20d%27am%C3%A9lie');
        expect(encodedFrenchTitle, isNot(contains('%2520')));
        expect(rfc3986ReservedPattern.hasMatch(encodedFrenchTitle), isFalse);
      },
    );

    // Context: Building a search request path for a multi-word query with extra spaces, page 2, and padded French locale.
    // Expected result: Returns a strictly relative api/v1/search path with normalized RFC 3986 encoded query, page, and trimmed language.
    test(
      'buildSearchRequestPath_multiWordWithPageAndLanguage_buildsRelativeEncodedPath',
      () {
        const SearchSeerrCatalogueRequest searchRequest =
            SearchSeerrCatalogueRequest(
              serverUrl: serverUrl,
              sessionCredential: sessionCookie,
              query: '  star   wars  ',
              page: 2,
              languageCode: ' fr ',
            );

        final String requestPath =
            SeerrSearchQueryBuilder.buildSearchRequestPath(searchRequest);

        expect(
          requestPath,
          'api/v1/search?query=star%20wars&page=2&language=fr',
        );
      },
    );

    // Context: Building a search request path when languageCode contains only whitespace.
    // Expected result: Omits the language query parameter while preserving the encoded query and page number.
    test('buildSearchRequestPath_blankLanguage_omitsLanguageParameter', () {
      const SearchSeerrCatalogueRequest searchRequest =
          SearchSeerrCatalogueRequest(
            serverUrl: serverUrl,
            sessionCredential: sessionCookie,
            query: 'star wars',
            languageCode: '   ',
          );

      final String requestPath = SeerrSearchQueryBuilder.buildSearchRequestPath(
        searchRequest,
      );

      expect(requestPath, 'api/v1/search?query=star%20wars&page=1');
    });

    // Context: Building a search request path for a whitespace-only query.
    // Expected result: Throws an ArgumentError to prevent issuing an empty search query to Seerr.
    test('buildSearchRequestPath_emptyNormalizedQuery_throwsArgumentError', () {
      const SearchSeerrCatalogueRequest searchRequest =
          SearchSeerrCatalogueRequest(
            serverUrl: serverUrl,
            sessionCredential: sessionCookie,
            query: '   ',
            languageCode: 'en',
          );

      expect(
        () => SeerrSearchQueryBuilder.buildSearchRequestPath(searchRequest),
        throwsArgumentError,
      );
    });
  });
}

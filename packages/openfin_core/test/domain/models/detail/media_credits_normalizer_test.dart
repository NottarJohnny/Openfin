import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('MediaCreditsNormalizerTest', () {
    // Context: Raw credit names include case-insensitive duplicates with varied casing and surrounding spaces.
    // Expected result: deduplicateNames collapses duplicates case-insensitively while preserving first-seen capitalization and order.
    test(
      'deduplicateNames_caseInsensitiveDuplicates_preservesFirstCapitalizationAndOrder',
      () {
        final List<String> result =
            MediaCreditsNormalizer.deduplicateNames(const <String?>[
              'Denis Villeneuve',
              'A24',
              'denis villeneuve',
              'a24',
              'Warner Bros. Pictures',
              '  DENIS VILLENEUVE  ',
            ]);

        expect(result, <String>[
          'Denis Villeneuve',
          'A24',
          'Warner Bros. Pictures',
        ]);
      },
    );

    // Context: Raw credit names contain null, empty, and whitespace-only entries alongside valid names.
    // Expected result: deduplicateNames trims leading/trailing whitespace and omits all empty or null entries.
    test('deduplicateNames_blankAndWhitespaceEntries_trimsAndOmitsEmpty', () {
      final List<String> result = MediaCreditsNormalizer.deduplicateNames(
        const <String?>[
          null,
          '',
          '   ',
          '  Jon Spaihts  ',
          '\t\n',
          'Eric Roth',
        ],
      );

      expect(result, <String>['Jon Spaihts', 'Eric Roth']);
    });

    // Context: Raw cast list contains repeated person IDs (including varied case) and two distinct IDs sharing a display name.
    // Expected result: deduplicateAndCapCast keeps the first occurrence for duplicate person IDs while retaining distinct actors that have different IDs.
    test('deduplicateAndCapCast_duplicatePersonIds_keepsFirstOccurrence', () {
      const List<MediaCastMember> rawCast = <MediaCastMember>[
        MediaCastMember(
          id: 'p-10',
          name: 'Timothée Chalamet',
          role: 'Paul Atreides',
        ),
        MediaCastMember(
          id: 'P-10',
          name: 'Timothée Chalamet',
          role: 'Duplicate Entry',
        ),
        MediaCastMember(id: 'p-20', name: 'Chris Evans', role: 'Actor A'),
        MediaCastMember(id: 'p-21', name: 'Chris Evans', role: 'Actor B'),
      ];

      final List<MediaCastMember> result =
          MediaCreditsNormalizer.deduplicateAndCapCast(rawCast);

      expect(result, hasLength(3));
      expect(result[0].id, 'p-10');
      expect(result[0].role, 'Paul Atreides');
      expect(result[1].id, 'p-20');
      expect(result[2].id, 'p-21');
    });

    // Context: Raw cast entries lack person IDs and contain case-insensitive duplicate names and blank names.
    // Expected result: deduplicateAndCapCast omits blank names and deduplicates ID-less entries case-insensitively by normalized name.
    test(
      'deduplicateAndCapCast_missingIdDuplicateNames_deduplicatesCaseInsensitively',
      () {
        const List<MediaCastMember> rawCast = <MediaCastMember>[
          MediaCastMember(name: '  Zendaya  ', role: 'Chani'),
          MediaCastMember(name: 'zendaya', role: 'Duplicate Chani'),
          MediaCastMember(name: '   ', role: 'Blank Actor'),
          MediaCastMember(
            id: 'p-30',
            name: 'Rebecca Ferguson',
            role: 'Lady Jessica',
          ),
          MediaCastMember(
            name: 'REBECCA FERGUSON',
            role: 'Duplicate Without ID',
          ),
        ];

        final List<MediaCastMember> result =
            MediaCreditsNormalizer.deduplicateAndCapCast(rawCast);

        expect(result, hasLength(2));
        expect(result[0].name, 'Zendaya');
        expect(result[0].role, 'Chani');
        expect(result[1].id, 'p-30');
        expect(result[1].name, 'Rebecca Ferguson');
      },
    );

    // Context: Raw cast list contains 25 distinct cast members.
    // Expected result: deduplicateAndCapCast caps the returned immutable list at exactly 20 members in billing order.
    test('deduplicateAndCapCast_moreThanTwentyMembers_capsAtTwenty', () {
      final List<MediaCastMember> rawCast = List<MediaCastMember>.generate(
        25,
        (int index) => MediaCastMember(
          id: 'actor-$index',
          name: 'Actor $index',
          role: 'Role $index',
        ),
      );

      final List<MediaCastMember> result =
          MediaCreditsNormalizer.deduplicateAndCapCast(rawCast);

      expect(result, hasLength(MediaCreditsNormalizer.maxCastCount));
      expect(result.first.name, 'Actor 0');
      expect(result.last.name, 'Actor 19');
    });
  });
}

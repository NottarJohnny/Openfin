import 'package:feature_catalogue/feature_catalogue.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

void main() {
  group('CatalogueDefaultSeasonResolverTest', () {
    // Context: A Seerr TV series lists Specials (seasonNumber 0) before Season 2 and Season 1.
    // Expected result: sortSeasons places Specials last and resolveDefaultSeasonNumber selects Season 1.
    test('resolveDefaultSeason_withSpecialsAndSeasonOne_selectsSeasonOne', () {
      final List<SeerrSeasonSummary> sorted =
          CatalogueDefaultSeasonResolver.sortSeasons(const <SeerrSeasonSummary>[
            SeerrSeasonSummary(
              seasonNumber: 0,
              name: 'Specials',
              episodeCount: 3,
            ),
            SeerrSeasonSummary(
              seasonNumber: 2,
              name: 'Season 2',
              episodeCount: 10,
            ),
            SeerrSeasonSummary(
              seasonNumber: 1,
              name: 'Season 1',
              episodeCount: 12,
            ),
          ]);

      expect(sorted.map((SeerrSeasonSummary s) => s.seasonNumber), <int>[
        1,
        2,
        0,
      ]);
      expect(sorted.last.isSpecials, isTrue);

      final int? defaultSeason =
          CatalogueDefaultSeasonResolver.resolveDefaultSeasonNumber(sorted);
      expect(defaultSeason, 1);
    });
  });
}

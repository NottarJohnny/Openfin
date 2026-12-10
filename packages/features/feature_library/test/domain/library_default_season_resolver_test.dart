import 'package:feature_library/feature_library.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

void main() {
  group('LibraryDefaultSeasonResolverTest', () {
    const List<JellyfinSeasonItem> sampleSeasons = <JellyfinSeasonItem>[
      JellyfinSeasonItem(
        id: 's1',
        seasonNumber: 1,
        name: 'Season 1',
        isPlayed: true,
        episodeCount: 8,
      ),
      JellyfinSeasonItem(
        id: 's2',
        seasonNumber: 2,
        name: 'Season 2',
        unplayedEpisodeCount: 5,
        episodeCount: 8,
      ),
      JellyfinSeasonItem(
        id: 's3',
        seasonNumber: 3,
        name: 'Season 3',
        unplayedEpisodeCount: 8,
        episodeCount: 8,
      ),
      JellyfinSeasonItem(
        id: 's0',
        seasonNumber: 0,
        name: 'Specials',
        unplayedEpisodeCount: 2,
        episodeCount: 2,
      ),
    ];

    // Context: Jellyfin reports a NextUp episode in Season 3 while Season 2 also has unwatched episodes.
    // Expected result: resolveDefaultSeasonNumber prioritizes Season 3 (NextUp season).
    test('resolveDefaultSeason_withNextUp_selectsNextUpSeason', () {
      const JellyfinEpisodeItem nextUp = JellyfinEpisodeItem(
        id: 'ep-s3e1',
        seriesId: 'series-1',
        seasonId: 's3',
        seasonNumber: 3,
        episodeNumber: 1,
        title: 'Premiere',
      );

      final int? selectedSeason =
          LibraryDefaultSeasonResolver.resolveDefaultSeasonNumber(
            seasons: sampleSeasons,
            nextUpEpisode: nextUp,
          );

      expect(selectedSeason, 3);
    });

    // Context: No NextUp episode is available; Season 1 is watched and Season 2 is the first unwatched non-special season.
    // Expected result: resolveDefaultSeasonNumber skips Specials and watched Season 1, selecting Season 2.
    test(
      'resolveDefaultSeason_noNextUp_selectsFirstUnwatchedNonSpecialSeason',
      () {
        final int? selectedSeason =
            LibraryDefaultSeasonResolver.resolveDefaultSeasonNumber(
              seasons: sampleSeasons,
            );

        expect(selectedSeason, 2);
      },
    );

    // Context: Seasons arrive unsorted with Specials (seasonNumber 0) before Season 2 and Season 1.
    // Expected result: sortSeasons orders numbered seasons ascending (1, 2) and places Specials (0) last.
    test('sortSeasons_placesSpecialsLast', () {
      final List<JellyfinSeasonItem> sorted =
          LibraryDefaultSeasonResolver.sortSeasons(const <JellyfinSeasonItem>[
            JellyfinSeasonItem(id: 's0', seasonNumber: 0, name: 'Specials'),
            JellyfinSeasonItem(id: 's2', seasonNumber: 2, name: 'Season 2'),
            JellyfinSeasonItem(id: 's1', seasonNumber: 1, name: 'Season 1'),
          ]);

      expect(sorted.map((JellyfinSeasonItem s) => s.seasonNumber), <int>[
        1,
        2,
        0,
      ]);
      expect(sorted.last.isSpecials, isTrue);
    });
  });
}

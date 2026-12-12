import 'package:feature_library/src/domain/library_season_watched_policy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

void main() {
  group('LibrarySeasonWatchedPolicyTest', () {
    final DateTime referenceNow = DateTime.utc(2026, 6);

    JellyfinEpisodeItem buildEpisode({
      required String id,
      required int episodeNumber,
      bool isPlayed = false,
      DateTime? premiereDate,
    }) {
      return JellyfinEpisodeItem(
        id: id,
        seriesId: 'series-1',
        seasonId: 'season-1',
        seasonNumber: 1,
        episodeNumber: episodeNumber,
        title: 'Episode $episodeNumber',
        isPlayed: isPlayed,
        premiereDate: premiereDate ?? DateTime.utc(2025, 1, episodeNumber),
      );
    }

    // Context: Season episodes are null (loading), empty, or contain exclusively unreleased future episodes.
    // Expected result: resolveTargetPlayedState returns null so the season watched quick action stays hidden.
    test('resolveTargetPlayedState_nullEmptyOrOnlyUnreleased_returnsNull', () {
      expect(
        LibrarySeasonWatchedPolicy.resolveTargetPlayedState(
          cachedEpisodes: null,
          referenceUtcNow: referenceNow,
        ),
        isNull,
      );
      expect(
        LibrarySeasonWatchedPolicy.resolveTargetPlayedState(
          cachedEpisodes: const <JellyfinEpisodeItem>[],
          referenceUtcNow: referenceNow,
        ),
        isNull,
      );

      final List<JellyfinEpisodeItem> onlyUpcoming = <JellyfinEpisodeItem>[
        buildEpisode(
          id: 'ep-future-1',
          episodeNumber: 1,
          premiereDate: DateTime.utc(2026, 12, 20),
        ),
      ];
      expect(
        LibrarySeasonWatchedPolicy.resolveTargetPlayedState(
          cachedEpisodes: onlyUpcoming,
          referenceUtcNow: referenceNow,
        ),
        isNull,
      );
      expect(
        LibrarySeasonWatchedPolicy.hasReleasedEpisodes(
          onlyUpcoming,
          referenceUtcNow: referenceNow,
        ),
        isFalse,
      );
    });

    // Context: A season has unwatched or partially watched released episodes alongside an unreleased episode.
    // Expected result: resolveTargetPlayedState returns true (Mark season as watched) and countUnplayedReleasedEpisodes ignores unreleased episodes.
    test(
      'resolveTargetPlayedState_partiallyWatchedReleased_returnsTrueAndCountsOnlyReleased',
      () {
        final List<JellyfinEpisodeItem> mixedSeason = <JellyfinEpisodeItem>[
          buildEpisode(id: 'ep-1', episodeNumber: 1, isPlayed: true),
          buildEpisode(id: 'ep-2', episodeNumber: 2),
          buildEpisode(
            id: 'ep-3-upcoming',
            episodeNumber: 3,
            premiereDate: DateTime.utc(2026, 12, 25),
          ),
        ];

        expect(
          LibrarySeasonWatchedPolicy.resolveTargetPlayedState(
            cachedEpisodes: mixedSeason,
            referenceUtcNow: referenceNow,
          ),
          isTrue,
        );
        expect(
          LibrarySeasonWatchedPolicy.countUnplayedReleasedEpisodes(
            mixedSeason,
            referenceUtcNow: referenceNow,
          ),
          1,
        );
      },
    );

    // Context: Every released episode in a season is watched while an unreleased upcoming episode remains unwatched.
    // Expected result: areAllReleasedEpisodesWatched returns true and resolveTargetPlayedState returns false (Mark season as unwatched).
    test(
      'resolveTargetPlayedState_allReleasedWatchedWithUpcoming_returnsFalse',
      () {
        final List<JellyfinEpisodeItem> completedReleased =
            <JellyfinEpisodeItem>[
              buildEpisode(id: 'ep-1', episodeNumber: 1, isPlayed: true),
              buildEpisode(id: 'ep-2', episodeNumber: 2, isPlayed: true),
              buildEpisode(
                id: 'ep-3-upcoming',
                episodeNumber: 3,
                premiereDate: DateTime.utc(2026, 12, 25),
              ),
            ];

        expect(
          LibrarySeasonWatchedPolicy.areAllReleasedEpisodesWatched(
            completedReleased,
            referenceUtcNow: referenceNow,
          ),
          isTrue,
        );
        expect(
          LibrarySeasonWatchedPolicy.resolveTargetPlayedState(
            cachedEpisodes: completedReleased,
            referenceUtcNow: referenceNow,
          ),
          isFalse,
        );
        expect(
          LibrarySeasonWatchedPolicy.countUnplayedReleasedEpisodes(
            completedReleased,
            referenceUtcNow: referenceNow,
          ),
          0,
        );
      },
    );
  });
}

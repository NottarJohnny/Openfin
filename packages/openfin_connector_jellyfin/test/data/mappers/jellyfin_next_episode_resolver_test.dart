import 'package:openfin_connector_jellyfin/src/data/mappers/jellyfin_next_episode_resolver.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('JellyfinNextEpisodeResolverTest', () {
    const String serverUrl = 'https://media.example.com/jellyfin';
    const String seriesId = 'series-1';
    final DateTime referenceNow = DateTime.utc(2026, 6);

    Map<String, Object?> episodeJson({
      required String id,
      required String name,
      required int season,
      required int episode,
      String locationType = 'FileSystem',
      bool isUnaired = false,
      String premiereDate = '2024-01-15T00:00:00Z',
      String? primaryImageTag,
    }) {
      return <String, Object?>{
        'Id': id,
        'Name': name,
        'SeriesName': 'Andor',
        'ParentIndexNumber': season,
        'IndexNumber': episode,
        'LocationType': locationType,
        'IsUnaired': isUnaired,
        'PremiereDate': premiereDate,
        'RunTimeTicks': 27000000000,
        if (primaryImageTag != null)
          'ImageTags': <String, Object?>{'Primary': primaryImageTag},
      };
    }

    // Context: A series has multiple episodes in Season 1 passed in unsorted order.
    // Expected result: Resolves the immediately following episode in the same season with thumbnail URL.
    test('resolveNextEpisode_sameSeason_returnsFollowingEpisode', () {
      final JellyfinNextEpisodeTarget? target =
          JellyfinNextEpisodeResolver.resolveNextEpisode(
            rawEpisodeItems: <Object?>[
              episodeJson(
                id: 'ep-102',
                name: 'That Would Be Me',
                season: 1,
                episode: 2,
                primaryImageTag: 'tag-102',
              ),
              episodeJson(id: 'ep-101', name: 'Kassa', season: 1, episode: 1),
            ],
            canonicalServerUrl: serverUrl,
            seriesId: seriesId,
            currentEpisodeId: 'ep-101',
            referenceUtcNow: referenceNow,
          );

      expect(target, isNotNull);
      expect(target!.episodeId, 'ep-102');
      expect(target.seasonNumber, 1);
      expect(target.episodeNumber, 2);
      expect(target.title, 'That Would Be Me');
      expect(target.seriesTitle, 'Andor');
      expect(target.thumbnailUrl, contains('/Items/ep-102/Images/Primary'));
    });

    // Context: The user finishes the Season 1 finale (S01E10) and Season 2 premiere (S02E01) exists.
    // Expected result: Crosses the season boundary cleanly to return S02E01.
    test('resolveNextEpisode_seasonFinale_crossesToNextSeasonPremiere', () {
      final JellyfinNextEpisodeTarget? target =
          JellyfinNextEpisodeResolver.resolveNextEpisode(
            rawEpisodeItems: <Object?>[
              episodeJson(
                id: 'ep-110',
                name: 'Season 1 Finale',
                season: 1,
                episode: 10,
              ),
              episodeJson(
                id: 'ep-201',
                name: 'Season 2 Premiere',
                season: 2,
                episode: 1,
              ),
            ],
            canonicalServerUrl: serverUrl,
            seriesId: seriesId,
            currentEpisodeId: 'ep-110',
            referenceUtcNow: referenceNow,
          );

      expect(target, isNotNull);
      expect(target!.episodeId, 'ep-201');
      expect(target.seasonNumber, 2);
      expect(target.episodeNumber, 1);
    });

    // Context: The episode list includes Season 0 Specials, a Virtual episode, an IsUnaired episode, and a future PremiereDate episode.
    // Expected result: All ineligible episodes are skipped and the next aired filesystem episode is returned.
    test(
      'resolveNextEpisode_specialsAndUnreleasedPresent_skipsIneligibleEpisodes',
      () {
        final JellyfinNextEpisodeTarget? target =
            JellyfinNextEpisodeResolver.resolveNextEpisode(
              rawEpisodeItems: <Object?>[
                episodeJson(
                  id: 'ep-special',
                  name: 'Behind the Scenes',
                  season: 0,
                  episode: 1,
                ),
                episodeJson(id: 'ep-101', name: 'Ep 1', season: 1, episode: 1),
                episodeJson(
                  id: 'ep-102-virtual',
                  name: 'Missing Ep 2',
                  season: 1,
                  episode: 2,
                  locationType: 'Virtual',
                ),
                episodeJson(
                  id: 'ep-103-unaired',
                  name: 'Unaired Ep 3',
                  season: 1,
                  episode: 3,
                  isUnaired: true,
                ),
                episodeJson(
                  id: 'ep-104-future',
                  name: 'Future Ep 4',
                  season: 1,
                  episode: 4,
                  premiereDate: '2026-12-25T00:00:00Z',
                ),
                episodeJson(
                  id: 'ep-105-ready',
                  name: 'Available Ep 5',
                  season: 1,
                  episode: 5,
                ),
              ],
              canonicalServerUrl: serverUrl,
              seriesId: seriesId,
              currentEpisodeId: 'ep-101',
              referenceUtcNow: referenceNow,
            );

        expect(target, isNotNull);
        expect(target!.episodeId, 'ep-105-ready');
        expect(target.episodeNumber, 5);
      },
    );

    // Context: The user is watching the last available episode of the series.
    // Expected result: Returns null instead of looping or returning a Special.
    test('resolveNextEpisode_seriesFinale_returnsNull', () {
      final JellyfinNextEpisodeTarget? target =
          JellyfinNextEpisodeResolver.resolveNextEpisode(
            rawEpisodeItems: <Object?>[
              episodeJson(
                id: 'ep-special',
                name: 'Special',
                season: 0,
                episode: 1,
              ),
              episodeJson(id: 'ep-212', name: 'Finale', season: 2, episode: 12),
            ],
            canonicalServerUrl: serverUrl,
            seriesId: seriesId,
            currentEpisodeId: 'ep-212',
            referenceUtcNow: referenceNow,
          );

      expect(target, isNull);
    });

    // Context: A series has Season 0 Specials, Season 1 episodes, and Season 2 premiere. The active episode is S01E02 (middle episode).
    // Expected result: resolveAdjacentEpisodes returns S01E01 as previousEpisode and S02E01 as nextEpisode across the season boundary.
    test(
      'resolveAdjacentEpisodes_middleAndCrossSeason_returnsPreviousAndNext',
      () {
        final List<Object?> items = <Object?>[
          episodeJson(id: 'ep-s00', name: 'Special', season: 0, episode: 1),
          episodeJson(id: 'ep-101', name: 'S1E1', season: 1, episode: 1),
          episodeJson(id: 'ep-102', name: 'S1E2', season: 1, episode: 2),
          episodeJson(id: 'ep-201', name: 'S2E1', season: 2, episode: 1),
        ];

        final JellyfinAdjacentEpisodes fromMiddle =
            JellyfinNextEpisodeResolver.resolveAdjacentEpisodes(
              rawEpisodeItems: items,
              canonicalServerUrl: serverUrl,
              seriesId: seriesId,
              currentEpisodeId: 'ep-102',
              currentSeasonNumber: 1,
              currentEpisodeNumber: 2,
              referenceUtcNow: referenceNow,
            );
        expect(fromMiddle.previousEpisode?.episodeId, 'ep-101');
        expect(fromMiddle.nextEpisode?.episodeId, 'ep-201');

        final JellyfinAdjacentEpisodes fromSeason2Premiere =
            JellyfinNextEpisodeResolver.resolveAdjacentEpisodes(
              rawEpisodeItems: items,
              canonicalServerUrl: serverUrl,
              seriesId: seriesId,
              currentEpisodeId: 'ep-201',
              currentSeasonNumber: 2,
              currentEpisodeNumber: 1,
              referenceUtcNow: referenceNow,
            );
        expect(fromSeason2Premiere.previousEpisode?.episodeId, 'ep-102');
        expect(fromSeason2Premiere.nextEpisode, isNull);
      },
    );

    // Context: The active episode is S01E01 (first playable regular episode) while Season 0 Specials exist in the payload.
    // Expected result: previousEpisode is null (never jumps into Season 0) while nextEpisode points to S01E02.
    test(
      'resolveAdjacentEpisodes_firstRegularEpisode_omitsPreviousAndNeverJumpsToSpecials',
      () {
        final JellyfinAdjacentEpisodes adjacent =
            JellyfinNextEpisodeResolver.resolveAdjacentEpisodes(
              rawEpisodeItems: <Object?>[
                episodeJson(
                  id: 'ep-s00',
                  name: 'Special',
                  season: 0,
                  episode: 1,
                ),
                episodeJson(id: 'ep-101', name: 'S1E1', season: 1, episode: 1),
                episodeJson(id: 'ep-102', name: 'S1E2', season: 1, episode: 2),
              ],
              canonicalServerUrl: serverUrl,
              seriesId: seriesId,
              currentEpisodeId: 'ep-101',
              currentSeasonNumber: 1,
              currentEpisodeNumber: 1,
              referenceUtcNow: referenceNow,
            );

        expect(adjacent.previousEpisode, isNull);
        expect(adjacent.nextEpisode?.episodeId, 'ep-102');
      },
    );

    // Context: The user is playing a Season 0 Special directly (detected either by currentSeasonNumber == 0 or ParentIndexNumber == 0 in raw items).
    // Expected result: Returns JellyfinAdjacentEpisodes.empty so Specials stay isolated from regular season navigation.
    test('resolveAdjacentEpisodes_playingSpecialDirectly_returnsEmpty', () {
      final List<Object?> items = <Object?>[
        episodeJson(id: 'ep-s00', name: 'Special', season: 0, episode: 1),
        episodeJson(id: 'ep-101', name: 'S1E1', season: 1, episode: 1),
      ];

      final JellyfinAdjacentEpisodes bySeasonParam =
          JellyfinNextEpisodeResolver.resolveAdjacentEpisodes(
            rawEpisodeItems: items,
            canonicalServerUrl: serverUrl,
            seriesId: seriesId,
            currentEpisodeId: 'ep-s00',
            currentSeasonNumber: 0,
            currentEpisodeNumber: 1,
            referenceUtcNow: referenceNow,
          );
      expect(bySeasonParam, JellyfinAdjacentEpisodes.empty);

      final JellyfinAdjacentEpisodes byRawItem =
          JellyfinNextEpisodeResolver.resolveAdjacentEpisodes(
            rawEpisodeItems: items,
            canonicalServerUrl: serverUrl,
            seriesId: seriesId,
            currentEpisodeId: 'ep-s00',
            referenceUtcNow: referenceNow,
          );
      expect(byRawItem, JellyfinAdjacentEpisodes.empty);
    });

    // Context: Unreleased, virtual, and future episodes sit immediately before and after the active episode.
    // Expected result: Skips all ineligible entries in both directions and resolves nearest eligible previous and next episodes.
    test(
      'resolveAdjacentEpisodes_ineligibleNeighbors_skipsVirtualAndUnreleasedInBothDirections',
      () {
        final JellyfinAdjacentEpisodes adjacent =
            JellyfinNextEpisodeResolver.resolveAdjacentEpisodes(
              rawEpisodeItems: <Object?>[
                episodeJson(id: 'ep-101', name: 'S1E1', season: 1, episode: 1),
                episodeJson(
                  id: 'ep-102-virtual',
                  name: 'Virtual',
                  season: 1,
                  episode: 2,
                  locationType: 'Virtual',
                ),
                episodeJson(id: 'ep-103', name: 'S1E3', season: 1, episode: 3),
                episodeJson(
                  id: 'ep-104-unaired',
                  name: 'Unaired',
                  season: 1,
                  episode: 4,
                  isUnaired: true,
                ),
                episodeJson(
                  id: 'ep-105-future',
                  name: 'Future',
                  season: 1,
                  episode: 5,
                  premiereDate: '2026-12-25T00:00:00Z',
                ),
                episodeJson(id: 'ep-106', name: 'S1E6', season: 1, episode: 6),
              ],
              canonicalServerUrl: serverUrl,
              seriesId: seriesId,
              currentEpisodeId: 'ep-103',
              currentSeasonNumber: 1,
              currentEpisodeNumber: 3,
              referenceUtcNow: referenceNow,
            );

        expect(adjacent.previousEpisode?.episodeId, 'ep-101');
        expect(adjacent.nextEpisode?.episodeId, 'ep-106');
      },
    );
  });
}

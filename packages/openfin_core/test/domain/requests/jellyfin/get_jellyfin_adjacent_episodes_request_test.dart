import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('GetJellyfinAdjacentEpisodesRequestTest', () {
    // Context: A GetJellyfinAdjacentEpisodesRequest is constructed with required session and episode parameters.
    // Expected result: Defaults actionType to ResultActionType.fetch and preserves all supplied fields.
    test('constructor_validInputs_setsFetchActionTypeAndFields', () {
      const GetJellyfinAdjacentEpisodesRequest request =
          GetJellyfinAdjacentEpisodesRequest(
            serverUrl: 'https://media.example.com/jellyfin',
            userId: 'user-1',
            deviceId: 'device-1',
            accessToken: 'secret-token-xyz',
            seriesId: 'series-42',
            currentEpisodeId: 'ep-105',
            currentSeasonNumber: 1,
            currentEpisodeNumber: 5,
            correlationId: 'corr-1',
            serverId: 'srv-1',
          );

      expect(request.actionType, ResultActionType.fetch);
      expect(request.serverUrl, 'https://media.example.com/jellyfin');
      expect(request.userId, 'user-1');
      expect(request.deviceId, 'device-1');
      expect(request.accessToken, 'secret-token-xyz');
      expect(request.seriesId, 'series-42');
      expect(request.currentEpisodeId, 'ep-105');
      expect(request.currentSeasonNumber, 1);
      expect(request.currentEpisodeNumber, 5);
      expect(request.correlationId, 'corr-1');
      expect(request.serverId, 'srv-1');
    });

    // Context: toString() is invoked on a request containing a live Jellyfin accessToken.
    // Expected result: Redacts accessToken with JellyfinSessionCredentials.redactedSecretPlaceholder and never leaks the raw secret.
    test('toString_withAccessToken_redactsSecretToken', () {
      const GetJellyfinAdjacentEpisodesRequest request =
          GetJellyfinAdjacentEpisodesRequest(
            serverUrl: 'https://media.example.com/jellyfin',
            userId: 'user-1',
            deviceId: 'device-1',
            accessToken: 'super-secret-token-999',
            seriesId: 'series-42',
            currentEpisodeId: 'ep-105',
            currentSeasonNumber: 2,
            currentEpisodeNumber: 1,
          );

      final String rendered = request.toString();

      expect(rendered, isNot(contains('super-secret-token-999')));
      expect(
        rendered,
        contains(
          'accessToken: ${JellyfinSessionCredentials.redactedSecretPlaceholder}',
        ),
      );
      expect(rendered, contains('seriesId: series-42'));
      expect(rendered, contains('currentEpisodeId: ep-105'));
    });

    // Context: Two requests with identical values are compared alongside a request with a different currentEpisodeId.
    // Expected result: Value equality and hashCode match for identical instances and differ when any field changes.
    test('equality_identicalAndDistinctRequests_matchesValueEquality', () {
      const GetJellyfinAdjacentEpisodesRequest first =
          GetJellyfinAdjacentEpisodesRequest(
            serverUrl: 'https://media.example.com/jellyfin',
            userId: 'user-1',
            deviceId: 'device-1',
            accessToken: 'token-1',
            seriesId: 'series-42',
            currentEpisodeId: 'ep-101',
            currentSeasonNumber: 1,
            currentEpisodeNumber: 1,
          );
      const GetJellyfinAdjacentEpisodesRequest identicalCopy =
          GetJellyfinAdjacentEpisodesRequest(
            serverUrl: 'https://media.example.com/jellyfin',
            userId: 'user-1',
            deviceId: 'device-1',
            accessToken: 'token-1',
            seriesId: 'series-42',
            currentEpisodeId: 'ep-101',
            currentSeasonNumber: 1,
            currentEpisodeNumber: 1,
          );
      const GetJellyfinAdjacentEpisodesRequest differentEpisode =
          GetJellyfinAdjacentEpisodesRequest(
            serverUrl: 'https://media.example.com/jellyfin',
            userId: 'user-1',
            deviceId: 'device-1',
            accessToken: 'token-1',
            seriesId: 'series-42',
            currentEpisodeId: 'ep-102',
            currentSeasonNumber: 1,
            currentEpisodeNumber: 2,
          );

      expect(first, equals(identicalCopy));
      expect(first.hashCode, equals(identicalCopy.hashCode));
      expect(first, isNot(equals(differentEpisode)));
    });

    // Context: JellyfinAdjacentEpisodes is inspected in empty and populated states, and UnconfiguredJellyfinPlaybackService.getAdjacentEpisodes is invoked.
    // Expected result: Empty sentinel reports false for hasPrevious/hasNext, populated instance reports true, and unconfigured service returns structured failure.
    test(
      'adjacentEpisodesModelAndUnconfiguredService_behaveDeterministically',
      () async {
        expect(JellyfinAdjacentEpisodes.empty.hasPrevious, isFalse);
        expect(JellyfinAdjacentEpisodes.empty.hasNext, isFalse);

        const JellyfinNextEpisodeTarget previous = JellyfinNextEpisodeTarget(
          episodeId: 'ep-101',
          seriesId: 'series-1',
          title: 'Episode 1',
          seasonNumber: 1,
          episodeNumber: 1,
        );
        const JellyfinNextEpisodeTarget next = JellyfinNextEpisodeTarget(
          episodeId: 'ep-103',
          seriesId: 'series-1',
          title: 'Episode 3',
          seasonNumber: 1,
          episodeNumber: 3,
        );
        const JellyfinAdjacentEpisodes pair = JellyfinAdjacentEpisodes(
          previousEpisode: previous,
          nextEpisode: next,
        );

        expect(pair.hasPrevious, isTrue);
        expect(pair.hasNext, isTrue);
        expect(
          pair,
          equals(
            const JellyfinAdjacentEpisodes(
              previousEpisode: previous,
              nextEpisode: next,
            ),
          ),
        );

        const UnconfiguredJellyfinPlaybackService unconfigured =
            UnconfiguredJellyfinPlaybackService();
        final ObjectResult<JellyfinAdjacentEpisodes> result = await unconfigured
            .getAdjacentEpisodes(
              const GetJellyfinAdjacentEpisodesRequest(
                serverUrl: 'https://media.example.com/jellyfin',
                userId: 'user-1',
                deviceId: 'device-1',
                accessToken: 'token-1',
                seriesId: 'series-1',
                currentEpisodeId: 'ep-102',
              ),
            );

        expect(result.isFailure, isTrue);
        expect(
          result.error?.code,
          OpenfinErrorCodes.jellyfinConnectorNotConfigured,
        );
      },
    );
  });
}

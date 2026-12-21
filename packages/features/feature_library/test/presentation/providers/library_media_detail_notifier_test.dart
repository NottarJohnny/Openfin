import 'package:feature_library/feature_library.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../support/stub_jellyfin_media_detail_service.dart';

void main() {
  group('LibraryMediaDetailNotifierTest', () {
    const LibraryJellyfinSessionState configuredSession =
        LibraryJellyfinSessionState(
          isConfigured: true,
          serverUrl: 'https://jellyfin.example.com',
          userId: 'user-1',
          deviceId: 'device-1',
          accessToken: 'token-abc',
        );

    const LibraryDetailTarget seriesTarget = LibraryDetailTarget(
      itemId: 'series-1',
      isSeries: true,
    );

    const JellyfinSeasonItem seasonOne = JellyfinSeasonItem(
      id: 'season-1',
      seasonNumber: 1,
      name: 'Season 1',
      episodeCount: 3,
      unplayedEpisodeCount: 2,
    );

    final List<JellyfinEpisodeItem> mixedSeasonEpisodes = <JellyfinEpisodeItem>[
      JellyfinEpisodeItem(
        id: 'ep-101',
        seriesId: 'series-1',
        seasonId: 'season-1',
        seasonNumber: 1,
        episodeNumber: 1,
        title: 'Episode 1',
        premiereDate: DateTime.utc(2024, 1, 10),
        playbackPositionTicks: 600000000,
        playbackProgressFraction: 0.4,
      ),
      JellyfinEpisodeItem(
        id: 'ep-102',
        seriesId: 'series-1',
        seasonId: 'season-1',
        seasonNumber: 1,
        episodeNumber: 2,
        title: 'Episode 2',
        isPlayed: true,
        premiereDate: DateTime.utc(2024, 1, 17),
      ),
      JellyfinEpisodeItem(
        id: 'ep-103-upcoming',
        seriesId: 'series-1',
        seasonId: 'season-1',
        seasonNumber: 1,
        episodeNumber: 3,
        title: 'Upcoming Finale',
        premiereDate: DateTime.utc(2099, 12, 31),
      ),
    ];

    ProviderContainer createContainer(
      StubJellyfinMediaDetailService detailService,
    ) {
      return ProviderContainer(
        overrides: [
          jellyfinMediaDetailServiceProvider.overrideWithValue(detailService),
          libraryJellyfinSessionProvider.overrideWithValue(configuredSession),
        ],
      );
    }

    Future<void> flushMicrotasks() async {
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
    }

    // Context: User triggers toggleSeasonPlayed on a partially watched season containing both released and unreleased episodes.
    // Expected result: Marks only released episodes as watched (clearing resume progress), updates season pill isPlayed=true, calls togglePlayed with season.id, and refreshes series detail + NextUp.
    test(
      'toggleSeasonPlayed_partiallyWatchedSeason_marksOnlyReleasedAndRefreshesSummary',
      () async {
        int nextUpCalls = 0;
        late final StubJellyfinMediaDetailService service;
        service = StubJellyfinMediaDetailService(
          onGetMediaDetail: (GetJellyfinMediaDetailRequest request) async {
            final bool afterMutation = service.playedRequests.isNotEmpty;
            return ObjectResult<JellyfinMediaDetail>.success(
              actionType: request.actionType,
              data: StubJellyfinMediaDetailService.defaultSeriesDetail.copyWith(
                isPlayed: afterMutation,
                unplayedEpisodeCount: afterMutation ? 0 : 1,
              ),
            );
          },
          onGetSeriesSeasons: (GetJellyfinSeriesSeasonsRequest request) async =>
              CollectionResult<JellyfinSeasonItem>.success(
                actionType: request.actionType,
                items: const <JellyfinSeasonItem>[seasonOne],
                totalCount: 1,
              ),
          onGetSeasonEpisodes:
              (GetJellyfinSeasonEpisodesRequest request) async =>
                  CollectionResult<JellyfinEpisodeItem>.success(
                    actionType: request.actionType,
                    items: mixedSeasonEpisodes,
                    totalCount: mixedSeasonEpisodes.length,
                  ),
          onGetNextUpEpisode: (GetJellyfinNextUpRequest request) async {
            nextUpCalls += 1;
            return ObjectResult<JellyfinEpisodeItem?>.success(
              actionType: request.actionType,
              data: nextUpCalls == 1 ? mixedSeasonEpisodes.first : null,
            );
          },
        );

        final ProviderContainer container = createContainer(service);
        addTearDown(container.dispose);

        final ProviderSubscription<LibraryMediaDetailViewState> sub = container
            .listen(libraryMediaDetailProvider(seriesTarget), (_, _) {});
        addTearDown(sub.close);

        await flushMicrotasks();

        final LibraryMediaDetailNotifier notifier = container.read(
          libraryMediaDetailProvider(seriesTarget).notifier,
        );
        await notifier.toggleSeasonPlayed(seasonOne);

        final LibraryMediaDetailViewState state = container.read(
          libraryMediaDetailProvider(seriesTarget),
        );

        expect(service.playedRequests, hasLength(1));
        expect(service.playedRequests.first.itemId, 'season-1');
        expect(service.playedRequests.first.isPlayed, isTrue);

        final List<JellyfinEpisodeItem> updatedEpisodes =
            state.episodesBySeasonNumber[1]!;
        expect(updatedEpisodes[0].isPlayed, isTrue);
        expect(updatedEpisodes[0].playbackProgressFraction, isNull);
        expect(updatedEpisodes[1].isPlayed, isTrue);
        // Unreleased episode must remain untouched.
        expect(updatedEpisodes[2].isPlayed, isFalse);

        expect(state.seasons.first.isPlayed, isTrue);
        expect(state.seasons.first.unplayedEpisodeCount, 0);
        expect(state.detail?.isPlayed, isTrue);
        expect(state.nextUpEpisode, isNull);
        expect(state.togglingSeasonIds, isEmpty);
        expect(nextUpCalls, 2);
      },
    );

    // Context: Season watched mutation fails with offline error and then with 401 Unauthorized.
    // Expected result: Rolls back episodes and season state to exact pre-mutation snapshot, sets mutationError, and flags isAuthExpired on 401.
    test(
      'toggleSeasonPlayed_offlineAnd401Failures_rollsBackSnapshotAndFlagsAuthExpired',
      () async {
        ResultStatus failureStatus = ResultStatus.offline;
        final StubJellyfinMediaDetailService
        service = StubJellyfinMediaDetailService(
          onGetSeriesSeasons: (GetJellyfinSeriesSeasonsRequest request) async =>
              CollectionResult<JellyfinSeasonItem>.success(
                actionType: request.actionType,
                items: const <JellyfinSeasonItem>[seasonOne],
                totalCount: 1,
              ),
          onGetSeasonEpisodes:
              (GetJellyfinSeasonEpisodesRequest request) async =>
                  CollectionResult<JellyfinEpisodeItem>.success(
                    actionType: request.actionType,
                    items: mixedSeasonEpisodes,
                    totalCount: mixedSeasonEpisodes.length,
                  ),
          onTogglePlayed: (ToggleJellyfinPlayedRequest request) async =>
              ActionResult.failure(
                actionType: request.actionType,
                status: failureStatus,
                error: const OpenfinError(
                  code: OpenfinErrorCodes.jellyfinServerUnreachable,
                  localizationKey:
                      OpenfinErrorLocalizationKeys.jellyfinServerUnreachable,
                  technicalMessage: 'Mutation failed',
                ),
              ),
        );

        final ProviderContainer container = createContainer(service);
        addTearDown(container.dispose);

        final ProviderSubscription<LibraryMediaDetailViewState> sub = container
            .listen(libraryMediaDetailProvider(seriesTarget), (_, _) {});
        addTearDown(sub.close);

        await flushMicrotasks();

        final LibraryMediaDetailNotifier notifier = container.read(
          libraryMediaDetailProvider(seriesTarget).notifier,
        );

        // Offline failure rollback.
        await notifier.toggleSeasonPlayed(seasonOne);
        LibraryMediaDetailViewState state = container.read(
          libraryMediaDetailProvider(seriesTarget),
        );
        expect(state.episodesBySeasonNumber[1]![0].isPlayed, isFalse);
        expect(state.seasons.first.isPlayed, isFalse);
        expect(state.mutationError, isNotNull);
        expect(state.isAuthExpired, isFalse);
        expect(state.togglingSeasonIds, isEmpty);

        // 401 Unauthorized failure rollback + auth expired flag.
        failureStatus = ResultStatus.unauthorized;
        await notifier.toggleSeasonPlayed(seasonOne);
        state = container.read(libraryMediaDetailProvider(seriesTarget));
        expect(state.episodesBySeasonNumber[1]![0].isPlayed, isFalse);
        expect(state.isAuthExpired, isTrue);
      },
    );

    // Context: User toggles a single episode's watched state to complete the last unwatched released episode in Season 1.
    // Expected result: Updates episode played state, marks season pill isPlayed=true, and refreshes series detail summary.
    test(
      'toggleEpisodePlayed_completingSeason_updatesSeasonIndicatorAndRefreshesSummary',
      () async {
        final StubJellyfinMediaDetailService service =
            StubJellyfinMediaDetailService(
              onGetSeriesSeasons:
                  (GetJellyfinSeriesSeasonsRequest request) async =>
                      CollectionResult<JellyfinSeasonItem>.success(
                        actionType: request.actionType,
                        items: const <JellyfinSeasonItem>[seasonOne],
                        totalCount: 1,
                      ),
              onGetSeasonEpisodes:
                  (GetJellyfinSeasonEpisodesRequest request) async =>
                      CollectionResult<JellyfinEpisodeItem>.success(
                        actionType: request.actionType,
                        items: mixedSeasonEpisodes,
                        totalCount: mixedSeasonEpisodes.length,
                      ),
            );

        final ProviderContainer container = createContainer(service);
        addTearDown(container.dispose);

        final ProviderSubscription<LibraryMediaDetailViewState> sub = container
            .listen(libraryMediaDetailProvider(seriesTarget), (_, _) {});
        addTearDown(sub.close);

        await flushMicrotasks();

        final LibraryMediaDetailNotifier notifier = container.read(
          libraryMediaDetailProvider(seriesTarget).notifier,
        );
        await notifier.toggleEpisodePlayed(mixedSeasonEpisodes.first);

        final LibraryMediaDetailViewState state = container.read(
          libraryMediaDetailProvider(seriesTarget),
        );

        expect(service.playedRequests, hasLength(1));
        expect(service.playedRequests.first.itemId, 'ep-101');
        expect(service.playedRequests.first.isPlayed, isTrue);
        expect(state.episodesBySeasonNumber[1]![0].isPlayed, isTrue);
        expect(state.seasons.first.isPlayed, isTrue);
        expect(state.seasons.first.unplayedEpisodeCount, 0);
        // Initial fetch + post-mutation refresh.
        expect(service.detailRequests.length, 2);
      },
    );

    // Context: Movie detail has both localTrailerCount > 0 and a remote YouTube trailer while capability.detail.trailers is enabled.
    // Expected result: Prioritizes the server-hosted Jellyfin Local Trailer over the remote YouTube trailer.
    test(
      'loadDetail_localAndRemoteTrailersAvailable_prioritizesLocalTrailer',
      () async {
        const LibraryDetailTarget movieTarget = LibraryDetailTarget(
          itemId: 'movie-trailer-1',
          isSeries: false,
        );
        final MediaTrailerSource localTrailer = MediaTrailerSource(
          id: 'local-trailer-1',
          origin: MediaTrailerOrigin.jellyfinLocal,
          kind: MediaTrailerKind.trailer,
          name: 'Local HD Trailer',
          directStreamUrl:
              'https://jellyfin.example.com/Videos/local-trailer-1/stream?Static=true',
        );
        final MediaTrailerSource remoteTrailer = MediaTrailerSource(
          id: 'yt-remote-1',
          origin: MediaTrailerOrigin.youtube,
          kind: MediaTrailerKind.trailer,
          name: 'Remote YouTube Trailer',
          youtubeVideoKey: 'yt-remote-1',
          externalLaunchUrl: 'https://www.youtube.com/watch?v=yt-remote-1',
        );

        final StubJellyfinMediaDetailService service =
            StubJellyfinMediaDetailService(
              onGetMediaDetail: (GetJellyfinMediaDetailRequest request) async =>
                  ObjectResult<JellyfinMediaDetail>.success(
                    actionType: request.actionType,
                    data: JellyfinMediaDetail(
                      id: 'movie-trailer-1',
                      title: 'Dune: Part Two',
                      isSeries: false,
                      localTrailerCount: 1,
                      remoteTrailers: <MediaTrailerSource>[remoteTrailer],
                    ),
                  ),
              onGetLocalTrailers:
                  (GetJellyfinLocalTrailersRequest request) async =>
                      CollectionResult<MediaTrailerSource>.success(
                        actionType: request.actionType,
                        items: <MediaTrailerSource>[localTrailer],
                        totalCount: 1,
                      ),
            );

        final ProviderContainer container = createContainer(service);
        addTearDown(container.dispose);

        final ProviderSubscription<LibraryMediaDetailViewState> sub = container
            .listen(libraryMediaDetailProvider(movieTarget), (_, _) {});
        addTearDown(sub.close);

        await flushMicrotasks();

        final LibraryMediaDetailViewState state = container.read(
          libraryMediaDetailProvider(movieTarget),
        );

        expect(service.localTrailerRequests, hasLength(1));
        expect(state.resolvedTrailer, equals(localTrailer));
      },
    );

    // Context: Movie detail has localTrailerCount > 0 and a remote trailer, but getLocalTrailers fails.
    // Expected result: Silently falls back to the first remote YouTube trailer without surfacing a detail error.
    test(
      'loadDetail_localTrailersFetchFails_fallsBackSilentlyToRemoteTrailer',
      () async {
        const LibraryDetailTarget movieTarget = LibraryDetailTarget(
          itemId: 'movie-trailer-fallback',
          isSeries: false,
        );
        final MediaTrailerSource remoteTrailer = MediaTrailerSource(
          id: 'yt-fallback-1',
          origin: MediaTrailerOrigin.youtube,
          kind: MediaTrailerKind.trailer,
          name: 'Remote Fallback Trailer',
          youtubeVideoKey: 'yt-fallback-1',
          externalLaunchUrl: 'https://www.youtube.com/watch?v=yt-fallback-1',
        );

        final StubJellyfinMediaDetailService
        service = StubJellyfinMediaDetailService(
          onGetMediaDetail: (GetJellyfinMediaDetailRequest request) async =>
              ObjectResult<JellyfinMediaDetail>.success(
                actionType: request.actionType,
                data: JellyfinMediaDetail(
                  id: 'movie-trailer-fallback',
                  title: 'Interstellar',
                  isSeries: false,
                  localTrailerCount: 1,
                  remoteTrailers: <MediaTrailerSource>[remoteTrailer],
                ),
              ),
          onGetLocalTrailers: (GetJellyfinLocalTrailersRequest request) async =>
              CollectionResult<MediaTrailerSource>.failure(
                actionType: request.actionType,
                status: ResultStatus.offline,
                error: const OpenfinError(
                  code: OpenfinErrorCodes.jellyfinServerUnreachable,
                  localizationKey:
                      OpenfinErrorLocalizationKeys.jellyfinServerUnreachable,
                  technicalMessage: 'LocalTrailers endpoint failed',
                ),
              ),
        );

        final ProviderContainer container = createContainer(service);
        addTearDown(container.dispose);

        final ProviderSubscription<LibraryMediaDetailViewState> sub = container
            .listen(libraryMediaDetailProvider(movieTarget), (_, _) {});
        addTearDown(sub.close);

        await flushMicrotasks();

        final LibraryMediaDetailViewState state = container.read(
          libraryMediaDetailProvider(movieTarget),
        );

        expect(service.localTrailerRequests, hasLength(1));
        expect(state.detailError, isNull);
        expect(state.resolvedTrailer, equals(remoteTrailer));
      },
    );

    // Context: capability.detail.trailers feature flag is disabled.
    // Expected result: Skips getLocalTrailers network call completely and keeps resolvedTrailer null.
    test('loadDetail_trailersFlagDisabled_skipsLocalTrailerFetch', () async {
      const LibraryDetailTarget movieTarget = LibraryDetailTarget(
        itemId: 'movie-trailer-disabled',
        isSeries: false,
      );
      final MediaTrailerSource remoteTrailer = MediaTrailerSource(
        id: 'yt-disabled-1',
        origin: MediaTrailerOrigin.youtube,
        kind: MediaTrailerKind.trailer,
        name: 'Remote Trailer',
        youtubeVideoKey: 'yt-disabled-1',
        externalLaunchUrl: 'https://www.youtube.com/watch?v=yt-disabled-1',
      );

      final StubJellyfinMediaDetailService service =
          StubJellyfinMediaDetailService(
            onGetMediaDetail: (GetJellyfinMediaDetailRequest request) async =>
                ObjectResult<JellyfinMediaDetail>.success(
                  actionType: request.actionType,
                  data: JellyfinMediaDetail(
                    id: 'movie-trailer-disabled',
                    title: 'Tenet',
                    isSeries: false,
                    localTrailerCount: 2,
                    remoteTrailers: <MediaTrailerSource>[remoteTrailer],
                  ),
                ),
          );

      final ProviderContainer container = ProviderContainer(
        overrides: [
          jellyfinMediaDetailServiceProvider.overrideWithValue(service),
          libraryJellyfinSessionProvider.overrideWithValue(configuredSession),
          libraryFeatureFlagsProvider.overrideWithValue((
            isModuleEnabled: true,
            isFiltersEnabled: true,
            isPlayerEnabled: true,
            isDetailTrailersEnabled: false,
            isBackgroundTrailerAutoplayEnabled: false,
            isDetailCreditsEnabled: true,
          )),
        ],
      );
      addTearDown(container.dispose);

      final ProviderSubscription<LibraryMediaDetailViewState> sub = container
          .listen(libraryMediaDetailProvider(movieTarget), (_, _) {});
      addTearDown(sub.close);

      await flushMicrotasks();

      final LibraryMediaDetailViewState state = container.read(
        libraryMediaDetailProvider(movieTarget),
      );

      expect(service.localTrailerRequests, isEmpty);
      expect(state.resolvedTrailer, isNull);
    });
  });
}

import 'dart:async';

import 'package:feature_library/feature_library.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../support/stub_jellyfin_library_movies_service.dart';
import '../../support/stub_jellyfin_library_series_service.dart';
import '../../support/test_library_flags_notifier.dart';

void main() {
  group('LibraryNotifierTest', () {
    const LibraryJellyfinSessionState configuredSession =
        LibraryJellyfinSessionState(
          isConfigured: true,
          serverUrl: 'https://jellyfin.example.com',
          userId: 'user-1',
          deviceId: 'device-1',
          accessToken: 'token-abc',
        );

    final NotifierProvider<
      TestLibraryFlagsNotifier,
      ({bool isModuleEnabled, bool isFiltersEnabled})
    >
    testFlagsProvider =
        NotifierProvider<
          TestLibraryFlagsNotifier,
          ({bool isModuleEnabled, bool isFiltersEnabled})
        >(TestLibraryFlagsNotifier.new);

    ProviderContainer createContainer({
      required StubJellyfinLibraryMoviesService moviesService,
      required StubJellyfinLibrarySeriesService seriesService,
      LibraryJellyfinSessionState session = configuredSession,
    }) {
      final ProviderContainer container = ProviderContainer(
        overrides: [
          jellyfinLibraryMoviesServiceProvider.overrideWithValue(moviesService),
          jellyfinLibrarySeriesServiceProvider.overrideWithValue(seriesService),
          libraryJellyfinSessionProvider.overrideWithValue(session),
          libraryFeatureFlagsProvider.overrideWith((Ref ref) {
            final ({bool isModuleEnabled, bool isFiltersEnabled}) flags = ref
                .watch(testFlagsProvider);
            return (
              isModuleEnabled: flags.isModuleEnabled,
              isFiltersEnabled: flags.isFiltersEnabled,
              isPlayerEnabled: true,
              isDetailTrailersEnabled: true,
              isBackgroundTrailerAutoplayEnabled: true,
              isDetailCreditsEnabled: true,
            );
          }),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    Future<void> flushMicrotasks() async {
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
    }

    // Context: LibraryNotifier initializes with a configured Jellyfin session.
    // Expected result: Movies tab bootstraps libraries and page 1 immediately while Series remains lazy with zero calls until selected.
    test(
      'build_configuredSession_loadsMoviesInitiallyAndKeepsSeriesLazy',
      () async {
        final StubJellyfinLibraryMoviesService moviesService =
            StubJellyfinLibraryMoviesService();
        final StubJellyfinLibrarySeriesService seriesService =
            StubJellyfinLibrarySeriesService();
        final ProviderContainer container = createContainer(
          moviesService: moviesService,
          seriesService: seriesService,
        );

        container.listen(libraryProvider, (_, _) {});
        await flushMicrotasks();

        final LibraryViewState state = container.read(libraryProvider);
        expect(state.activeTab, LibraryTab.movies);
        expect(state.moviesTab.hasLoadedLibraries, isTrue);
        expect(state.moviesTab.feed.items, hasLength(1));
        expect(state.moviesTab.feed.items.single.title, 'Dune: Part Two');
        expect(moviesService.libraryRequests, hasLength(1));
        expect(moviesService.movieRequests, hasLength(1));
        expect(seriesService.libraryRequests, isEmpty);
        expect(seriesService.seriesRequests, isEmpty);
      },
    );

    // Context: User switches to Series (first visit), then switches back to Movies and Series again with no search changes.
    // Expected result: Series loads once on first visit; subsequent tab switches are instantaneous with zero extra network calls.
    test(
      'selectTab_matchingLoadedSearchQuery_switchesInstantlyWithoutRefetch',
      () async {
        final StubJellyfinLibraryMoviesService moviesService =
            StubJellyfinLibraryMoviesService();
        final StubJellyfinLibrarySeriesService seriesService =
            StubJellyfinLibrarySeriesService();
        final ProviderContainer container = createContainer(
          moviesService: moviesService,
          seriesService: seriesService,
        );

        container.listen(libraryProvider, (_, _) {});
        await flushMicrotasks();

        final LibraryNotifier notifier = container.read(
          libraryProvider.notifier,
        );
        notifier.selectTab(LibraryTab.series);
        await flushMicrotasks();

        expect(container.read(libraryProvider).activeTab, LibraryTab.series);
        expect(
          container.read(libraryProvider).seriesTab.feed.items.single.title,
          'Severance',
        );
        expect(seriesService.libraryRequests, hasLength(1));
        expect(seriesService.seriesRequests, hasLength(1));

        // Switch Movies -> Series with unchanged query: zero extra requests.
        notifier.selectTab(LibraryTab.movies);
        await flushMicrotasks();
        notifier.selectTab(LibraryTab.series);
        await flushMicrotasks();

        expect(moviesService.movieRequests, hasLength(1));
        expect(seriesService.seriesRequests, hasLength(1));
      },
    );

    // Context: User searches 'Dune' on Movies, switches to Series, clears search on Series, and switches back to Movies.
    // Expected result: Switching to Series auto-refreshes with 'Dune'; clearing on Series refreshes Series immediately and marks Movies stale so switching back to Movies refreshes with empty query.
    test(
      'updateAndClearSearch_acrossTabs_autoRefreshesStaleInactiveTabOnSwitch',
      () async {
        final StubJellyfinLibraryMoviesService moviesService =
            StubJellyfinLibraryMoviesService();
        final StubJellyfinLibrarySeriesService seriesService =
            StubJellyfinLibrarySeriesService();
        final ProviderContainer container = createContainer(
          moviesService: moviesService,
          seriesService: seriesService,
        );

        container.listen(libraryProvider, (_, _) {});
        await flushMicrotasks();

        final LibraryNotifier notifier = container.read(
          libraryProvider.notifier,
        );
        // Load Series once first so both tabs have loadedSearchQuery == ''.
        notifier.selectTab(LibraryTab.series);
        await flushMicrotasks();
        notifier.selectTab(LibraryTab.movies);
        await flushMicrotasks();

        notifier.updateSearchQuery('Dune');
        await Future<void>.delayed(
          LibraryNotifier.searchDebounceDuration +
              const Duration(milliseconds: 50),
        );

        expect(moviesService.movieRequests.last.searchQuery, 'Dune');
        expect(
          container.read(libraryProvider).moviesTab.feed.loadedSearchQuery,
          'Dune',
        );

        // Switch to Series: loadedSearchQuery ('') != 'Dune' -> auto-refresh.
        notifier.selectTab(LibraryTab.series);
        await flushMicrotasks();
        expect(seriesService.seriesRequests, hasLength(2));
        expect(seriesService.seriesRequests.last.searchQuery, 'Dune');

        // Clear search on Series: refreshes Series immediately, leaves Movies stale ('Dune').
        notifier.clearSearch();
        await flushMicrotasks();
        expect(seriesService.seriesRequests, hasLength(3));
        expect(seriesService.seriesRequests.last.searchQuery, isNull);

        // Switch back to Movies: loadedSearchQuery ('Dune') != '' -> auto-refresh.
        notifier.selectTab(LibraryTab.movies);
        await flushMicrotasks();
        expect(moviesService.movieRequests, hasLength(3));
        expect(moviesService.movieRequests.last.searchQuery, isNull);
      },
    );

    // Context: User has an active search query and applies sub-library scope + filter criteria simultaneously.
    // Expected result: Jellyfin request sends searchQuery, libraryId, and all filter criteria together and updates effectiveActiveFilterCount (+1 for sub-library scope).
    test(
      'applyMovieFilters_withActiveSearchAndMultipleLibraries_combinesSearchScopeAndFilters',
      () async {
        final StubJellyfinLibraryMoviesService moviesService =
            StubJellyfinLibraryMoviesService(
              onGetMovieLibraries: (_) async {
                return CollectionResult<JellyfinMovieLibrary>.success(
                  items: const <JellyfinMovieLibrary>[
                    JellyfinMovieLibrary(id: 'lib-4k', name: '4K Movies'),
                    JellyfinMovieLibrary(id: 'lib-anime', name: 'Anime Movies'),
                  ],
                  actionType: ResultActionType.fetch,
                  page: 1,
                  pageSize: 2,
                  totalCount: 2,
                );
              },
            );
        final StubJellyfinLibrarySeriesService seriesService =
            StubJellyfinLibrarySeriesService();
        final ProviderContainer container = createContainer(
          moviesService: moviesService,
          seriesService: seriesService,
        );

        container.listen(libraryProvider, (_, _) {});
        await flushMicrotasks();

        final LibraryNotifier notifier = container.read(
          libraryProvider.notifier,
        );
        notifier.updateSearchQuery('Blade');
        await Future<void>.delayed(
          LibraryNotifier.searchDebounceDuration +
              const Duration(milliseconds: 50),
        );

        const JellyfinMovieFilterCriteria criteria =
            JellyfinMovieFilterCriteria(
              genreId: 'genre-scifi',
              releaseYearFrom: 2015,
              minCommunityRating: 7.5,
              favoritesOnly: true,
            );
        await notifier.applyMovieFilters(
          selectedLibraryId: 'lib-4k',
          criteria: criteria,
        );

        final GetJellyfinMoviesRequest lastRequest =
            moviesService.movieRequests.last;
        expect(lastRequest.searchQuery, 'Blade');
        expect(lastRequest.libraryId, 'lib-4k');
        expect(lastRequest.filters, criteria);
        expect(
          container.read(libraryProvider).moviesTab.effectiveActiveFilterCount,
          5,
        );
      },
    );

    // Context: First movie query resolves slowly after a second, newer filter query has already completed.
    // Expected result: Generation guard discards the stale first response so fresh results remain intact.
    test('loadMoviesPage_outOfOrderResponses_discardsStaleResponse', () async {
      final Completer<CollectionResult<JellyfinMovieItem>> slowFirst =
          Completer<CollectionResult<JellyfinMovieItem>>();
      int callCount = 0;

      final StubJellyfinLibraryMoviesService moviesService =
          StubJellyfinLibraryMoviesService(
            onGetMovies: (GetJellyfinMoviesRequest request) {
              callCount += 1;
              if (callCount == 1) {
                return slowFirst.future;
              }
              return Future<CollectionResult<JellyfinMovieItem>>.value(
                CollectionResult<JellyfinMovieItem>.success(
                  items: <JellyfinMovieItem>[
                    JellyfinMovieItem(id: 'fresh-1', title: 'Fresh Movie'),
                  ],
                  actionType: ResultActionType.fetch,
                  page: 1,
                  pageSize: request.pageSize,
                  totalCount: 1,
                ),
              );
            },
          );
      final StubJellyfinLibrarySeriesService seriesService =
          StubJellyfinLibrarySeriesService();
      final ProviderContainer container = createContainer(
        moviesService: moviesService,
        seriesService: seriesService,
      );

      container.listen(libraryProvider, (_, _) {});
      await flushMicrotasks();

      // Trigger a newer filter request while initial load is still in flight.
      await container
          .read(libraryProvider.notifier)
          .applyMovieFilters(
            selectedLibraryId: null,
            criteria: const JellyfinMovieFilterCriteria(favoritesOnly: true),
          );

      expect(
        container.read(libraryProvider).moviesTab.feed.items.single.id,
        'fresh-1',
      );

      // Now complete the older slow request: it must be ignored.
      slowFirst.complete(
        CollectionResult<JellyfinMovieItem>.success(
          items: <JellyfinMovieItem>[
            JellyfinMovieItem(id: 'stale-1', title: 'Stale Movie'),
          ],
          actionType: ResultActionType.fetch,
          page: 1,
          pageSize: 40,
          totalCount: 1,
        ),
      );
      await flushMicrotasks();

      expect(
        container.read(libraryProvider).moviesTab.feed.items.single.id,
        'fresh-1',
      );
    });

    // Context: fetchMovieGenresForScope is called for different sub-library scopes.
    // Expected result: Sends ParentId for the selected sub-library and caches genres when scope matches committed tab scope.
    test(
      'fetchMovieGenresForScope_multipleLibraries_passesParentIdAndCachesMatchingScope',
      () async {
        final StubJellyfinLibraryMoviesService moviesService =
            StubJellyfinLibraryMoviesService(
              onGetMovieLibraries: (_) async {
                return CollectionResult<JellyfinMovieLibrary>.success(
                  items: const <JellyfinMovieLibrary>[
                    JellyfinMovieLibrary(id: 'lib-1', name: 'Movies'),
                    JellyfinMovieLibrary(id: 'lib-2', name: 'Anime'),
                  ],
                  actionType: ResultActionType.fetch,
                  page: 1,
                  pageSize: 2,
                  totalCount: 2,
                );
              },
            );
        final StubJellyfinLibrarySeriesService seriesService =
            StubJellyfinLibrarySeriesService();
        final ProviderContainer container = createContainer(
          moviesService: moviesService,
          seriesService: seriesService,
        );

        container.listen(libraryProvider, (_, _) {});
        await flushMicrotasks();

        final LibraryNotifier notifier = container.read(
          libraryProvider.notifier,
        );
        final CollectionResult<JellyfinMovieGenre> allGenres = await notifier
            .fetchMovieGenresForScope(libraryId: null);
        expect(allGenres.isSuccess, isTrue);
        expect(moviesService.genreRequests.last.libraryId, isNull);
        expect(
          container.read(libraryProvider).moviesTab.genresLoadedForLibraryKey,
          '',
        );

        await notifier.fetchMovieGenresForScope(libraryId: 'lib-2');
        expect(moviesService.genreRequests.last.libraryId, 'lib-2');
        // Committed scope is still null, so cached key remains ''.
        expect(
          container.read(libraryProvider).moviesTab.genresLoadedForLibraryKey,
          '',
        );
      },
    );

    // Context: Live feature flags toggle section.library.filters OFF -> ON and module.library OFF.
    // Expected result: Turning filters OFF bypasses active filters while preserving search and marking inactive tab stale; turning module.library OFF resets state and stops network calls.
    test(
      'featureFlags_liveToggles_bypassesFiltersAndHaltsModuleCleanly',
      () async {
        final StubJellyfinLibraryMoviesService moviesService =
            StubJellyfinLibraryMoviesService();
        final StubJellyfinLibrarySeriesService seriesService =
            StubJellyfinLibrarySeriesService();
        final ProviderContainer container = createContainer(
          moviesService: moviesService,
          seriesService: seriesService,
        );

        container.listen(libraryProvider, (_, _) {});
        await flushMicrotasks();

        final LibraryNotifier notifier = container.read(
          libraryProvider.notifier,
        );
        notifier.updateSearchQuery('Dune');
        await Future<void>.delayed(
          LibraryNotifier.searchDebounceDuration +
              const Duration(milliseconds: 50),
        );
        await notifier.applyMovieFilters(
          selectedLibraryId: null,
          criteria: const JellyfinMovieFilterCriteria(favoritesOnly: true),
        );
        expect(moviesService.movieRequests.last.filters.favoritesOnly, isTrue);

        // Toggle section.library.filters OFF live.
        container.read(testFlagsProvider.notifier).setFiltersEnabled(false);
        container.read(libraryProvider);
        await flushMicrotasks();

        expect(moviesService.movieRequests.last.filters.isDefault, isTrue);
        expect(moviesService.movieRequests.last.searchQuery, 'Dune');

        // Toggle module.library OFF live.
        final int requestsBeforeDisable = moviesService.movieRequests.length;
        container.read(testFlagsProvider.notifier).setModuleEnabled(false);
        container.read(libraryProvider);
        await flushMicrotasks();

        expect(container.read(libraryProvider).moviesTab.feed.items, isEmpty);
        expect(moviesService.movieRequests.length, requestsBeforeDisable);
      },
    );

    // Context: Page 2 pagination fails with offline error and then succeeds on retryNextPage with an overlapping item.
    // Expected result: Page 1 items are preserved on error with paginationError populated; retryNextPage clears the error and appends deduplicated page 2 items.
    test(
      'loadNextPage_failureThenRetry_preservesPageOneAndDeduplicatesAppendedItems',
      () async {
        int pageTwoAttempts = 0;
        final StubJellyfinLibraryMoviesService moviesService =
            StubJellyfinLibraryMoviesService(
              onGetMovies: (GetJellyfinMoviesRequest request) async {
                if (request.page == 1) {
                  return CollectionResult<JellyfinMovieItem>.success(
                    items: <JellyfinMovieItem>[
                      JellyfinMovieItem(id: 'm-1', title: 'Movie 1'),
                    ],
                    actionType: ResultActionType.fetch,
                    page: 1,
                    pageSize: request.pageSize,
                    totalCount: 2,
                    hasMore: true,
                  );
                }
                pageTwoAttempts += 1;
                if (pageTwoAttempts == 1) {
                  return CollectionResult<JellyfinMovieItem>.failure(
                    status: ResultStatus.offline,
                    actionType: ResultActionType.fetch,
                    error: const OpenfinError(
                      code: OpenfinErrorCodes.jellyfinServerUnreachable,
                      localizationKey: OpenfinErrorLocalizationKeys
                          .jellyfinServerUnreachable,
                      technicalMessage: 'Offline on page 2',
                    ),
                  );
                }
                return CollectionResult<JellyfinMovieItem>.success(
                  items: <JellyfinMovieItem>[
                    JellyfinMovieItem(id: 'm-1', title: 'Movie 1'),
                    JellyfinMovieItem(id: 'm-2', title: 'Movie 2'),
                  ],
                  actionType: ResultActionType.fetch,
                  page: 2,
                  pageSize: request.pageSize,
                  totalCount: 2,
                );
              },
            );
        final StubJellyfinLibrarySeriesService seriesService =
            StubJellyfinLibrarySeriesService();
        final ProviderContainer container = createContainer(
          moviesService: moviesService,
          seriesService: seriesService,
        );

        container.listen(libraryProvider, (_, _) {});
        await flushMicrotasks();

        final LibraryNotifier notifier = container.read(
          libraryProvider.notifier,
        );
        notifier.loadNextPage();
        await flushMicrotasks();

        final LibraryFeedViewState<JellyfinMovieItem> failedFeed = container
            .read(libraryProvider)
            .moviesTab
            .feed;
        expect(failedFeed.items, hasLength(1));
        expect(failedFeed.paginationError, isNotNull);

        notifier.retryNextPage();
        await flushMicrotasks();

        final LibraryFeedViewState<JellyfinMovieItem> recoveredFeed = container
            .read(libraryProvider)
            .moviesTab
            .feed;
        expect(recoveredFeed.paginationError, isNull);
        expect(
          recoveredFeed.items.map((JellyfinMovieItem item) => item.id).toList(),
          <String>['m-1', 'm-2'],
        );
        expect(recoveredFeed.hasMore, isFalse);
      },
    );

    // Context: Jellyfin responds with HTTP 401 unauthorized on initial load.
    // Expected result: Sets isAuthExpiredError to true and prevents subsequent auto-pagination calls.
    test(
      'loadMoviesPage_unauthorized401_setsAuthExpiredFlagAndBlocksPagination',
      () async {
        final StubJellyfinLibraryMoviesService moviesService =
            StubJellyfinLibraryMoviesService(
              onGetMovies: (_) async {
                return CollectionResult<JellyfinMovieItem>.failure(
                  status: ResultStatus.unauthorized,
                  actionType: ResultActionType.fetch,
                  error: const OpenfinError(
                    code: OpenfinErrorCodes.jellyfinSessionExpired,
                    localizationKey:
                        OpenfinErrorLocalizationKeys.jellyfinSessionExpired,
                    technicalMessage: '401 Unauthorized',
                  ),
                );
              },
            );
        final StubJellyfinLibrarySeriesService seriesService =
            StubJellyfinLibrarySeriesService();
        final ProviderContainer container = createContainer(
          moviesService: moviesService,
          seriesService: seriesService,
        );

        container.listen(libraryProvider, (_, _) {});
        await flushMicrotasks();

        final LibraryFeedViewState<JellyfinMovieItem> feed = container
            .read(libraryProvider)
            .moviesTab
            .feed;
        expect(feed.isAuthExpiredError, isTrue);
        expect(
          feed.initialError?.code,
          OpenfinErrorCodes.jellyfinSessionExpired,
        );

        final int callsBeforePagination = moviesService.movieRequests.length;
        container.read(libraryProvider.notifier).loadNextPage();
        await flushMicrotasks();
        expect(moviesService.movieRequests.length, callsBeforePagination);
      },
    );

    // Context: LibraryNotifier has an in-flight movie fetch when unrelated player and trailer flags toggle live.
    // Expected result: Scoped .select(...) ignores unrelated flags, triggers 0 redundant fetches, and completes the in-flight movie fetch without cancellation.
    test(
      'featureFlags_unrelatedPlayerOrTrailerToggles_preservesInFlightOpAndZeroRefetches',
      () async {
        final Completer<CollectionResult<JellyfinMovieItem>> inFlightMovies =
            Completer<CollectionResult<JellyfinMovieItem>>();
        final StubJellyfinLibraryMoviesService moviesService =
            StubJellyfinLibraryMoviesService(
              onGetMovies: (GetJellyfinMoviesRequest request) =>
                  inFlightMovies.future,
            );
        final StubJellyfinLibrarySeriesService seriesService =
            StubJellyfinLibrarySeriesService();

        final NotifierProvider<_MutableLibraryFlagsNotifier, _LibraryFlagsTuple>
        fullFlagsProvider =
            NotifierProvider<_MutableLibraryFlagsNotifier, _LibraryFlagsTuple>(
              _MutableLibraryFlagsNotifier.new,
            );

        final ProviderContainer container = ProviderContainer(
          overrides: [
            jellyfinLibraryMoviesServiceProvider.overrideWithValue(
              moviesService,
            ),
            jellyfinLibrarySeriesServiceProvider.overrideWithValue(
              seriesService,
            ),
            libraryJellyfinSessionProvider.overrideWithValue(configuredSession),
            libraryFeatureFlagsProvider.overrideWith(
              (Ref ref) => ref.watch(fullFlagsProvider),
            ),
          ],
        );
        addTearDown(container.dispose);

        container.listen(libraryProvider, (_, _) {});
        await flushMicrotasks();

        expect(moviesService.movieRequests, hasLength(1));

        // Toggle unrelated player/trailer flags while initial fetch is in flight.
        container
            .read(fullFlagsProvider.notifier)
            .setUnrelatedFlags(
              isPlayerEnabled: false,
              isDetailTrailersEnabled: false,
              isBackgroundTrailerAutoplayEnabled: false,
            );
        await flushMicrotasks();

        // Still exactly 1 fetch and the in-flight request was never canceled.
        expect(moviesService.movieRequests, hasLength(1));

        inFlightMovies.complete(
          CollectionResult<JellyfinMovieItem>.success(
            items: <JellyfinMovieItem>[
              JellyfinMovieItem(id: 'in-flight-1', title: 'In-Flight Movie'),
            ],
            actionType: ResultActionType.fetch,
            page: 1,
            pageSize: 40,
            totalCount: 1,
          ),
        );
        await flushMicrotasks();

        expect(
          container.read(libraryProvider).moviesTab.feed.items.single.id,
          'in-flight-1',
        );
        expect(moviesService.movieRequests, hasLength(1));
      },
    );
  });
}

typedef _LibraryFlagsTuple = ({
  bool isModuleEnabled,
  bool isFiltersEnabled,
  bool isPlayerEnabled,
  bool isDetailTrailersEnabled,
  bool isBackgroundTrailerAutoplayEnabled,
  bool isDetailCreditsEnabled,
});

final class _MutableLibraryFlagsNotifier extends Notifier<_LibraryFlagsTuple> {
  @override
  _LibraryFlagsTuple build() => (
    isModuleEnabled: true,
    isFiltersEnabled: true,
    isPlayerEnabled: true,
    isDetailTrailersEnabled: true,
    isBackgroundTrailerAutoplayEnabled: true,
    isDetailCreditsEnabled: true,
  );

  void setUnrelatedFlags({
    required bool isPlayerEnabled,
    required bool isDetailTrailersEnabled,
    required bool isBackgroundTrailerAutoplayEnabled,
  }) {
    state = (
      isModuleEnabled: state.isModuleEnabled,
      isFiltersEnabled: state.isFiltersEnabled,
      isPlayerEnabled: isPlayerEnabled,
      isDetailTrailersEnabled: isDetailTrailersEnabled,
      isBackgroundTrailerAutoplayEnabled: isBackgroundTrailerAutoplayEnabled,
      isDetailCreditsEnabled: state.isDetailCreditsEnabled,
    );
  }
}

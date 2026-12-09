import 'dart:async';

import 'package:feature_movies/feature_movies.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../support/stub_jellyfin_movies_service.dart';

void main() {
  group('MoviesNotifierTest', () {
    const MoviesJellyfinSessionState configuredSession =
        MoviesJellyfinSessionState(
          isConfigured: true,
          serverUrl: 'https://jellyfin.example.com',
          userId: 'user-42',
          deviceId: 'device-001',
          accessToken: 'jf-token-active',
        );

    JellyfinMovieItem buildMovie({
      required String id,
      required String title,
      int releaseYear = 2024,
    }) {
      return JellyfinMovieItem(
        id: id,
        title: title,
        releaseYear: releaseYear,
        communityRating: 8.1,
      );
    }

    Future<void> flushMicrotasks() async {
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
    }

    // Context: module.movies feature flag is disabled while a valid Jellyfin session exists.
    // Expected result: MoviesNotifier stays at initial state and triggers strictly zero Jellyfin network calls.
    test('build_moduleDisabled_triggersZeroNetworkCalls', () async {
      final StubJellyfinMoviesService stubService = StubJellyfinMoviesService();

      final ProviderContainer container = ProviderContainer(
        overrides: [
          jellyfinMoviesServiceProvider.overrideWithValue(stubService),
          moviesJellyfinSessionProvider.overrideWithValue(configuredSession),
          moviesFeatureFlagsProvider.overrideWithValue((
            isModuleEnabled: false,
            isFiltersEnabled: true,
          )),
        ],
      );
      addTearDown(container.dispose);

      container.listen<MoviesViewState>(moviesProvider, (_, _) {});
      await flushMicrotasks();

      expect(stubService.libraryRequests, isEmpty);
      expect(stubService.movieRequests, isEmpty);
      expect(stubService.genreRequests, isEmpty);
      expect(container.read(moviesProvider).feed.items, isEmpty);
    });

    // Context: MoviesNotifier initializes with a configured Jellyfin session and all flags enabled.
    // Expected result: Fetches movie libraries, page 1 of movies, and movie genres in parallel.
    test('build_configuredSession_loadsLibrariesPageOneAndGenres', () async {
      final StubJellyfinMoviesService stubService = StubJellyfinMoviesService(
        onGetMovieLibraries: (GetJellyfinMovieLibrariesRequest request) async {
          return CollectionResult<JellyfinMovieLibrary>.success(
            actionType: request.actionType,
            items: const <JellyfinMovieLibrary>[
              JellyfinMovieLibrary(id: 'lib-1', name: '4K Movies'),
              JellyfinMovieLibrary(id: 'lib-2', name: 'Anime Movies'),
            ],
            totalCount: 2,
          );
        },
        onGetMovieGenres: (GetJellyfinMovieGenresRequest request) async {
          return CollectionResult<JellyfinMovieGenre>.success(
            actionType: request.actionType,
            items: const <JellyfinMovieGenre>[
              JellyfinMovieGenre(id: 'g-1', name: 'Action'),
              JellyfinMovieGenre(id: 'g-2', name: 'Sci-Fi'),
            ],
            totalCount: 2,
          );
        },
        onGetMovies: (GetJellyfinMoviesRequest request) async {
          return CollectionResult<JellyfinMovieItem>.success(
            actionType: request.actionType,
            items: <JellyfinMovieItem>[
              buildMovie(id: 'm-1', title: 'Dune: Part Two'),
            ],
            totalCount: 40,
            page: 1,
            pageSize: 30,
            hasMore: true,
          );
        },
      );

      final ProviderContainer container = ProviderContainer(
        overrides: [
          jellyfinMoviesServiceProvider.overrideWithValue(stubService),
          moviesJellyfinSessionProvider.overrideWithValue(configuredSession),
        ],
      );
      addTearDown(container.dispose);

      container.listen<MoviesViewState>(moviesProvider, (_, _) {});
      await flushMicrotasks();

      final MoviesViewState state = container.read(moviesProvider);
      expect(state.libraries.length, 2);
      expect(state.genres.length, 2);
      expect(state.feed.items.length, 1);
      expect(state.feed.items.single.title, 'Dune: Part Two');
      expect(state.feed.currentPage, 1);
      expect(state.feed.hasMore, isTrue);
      expect(stubService.libraryRequests.length, 1);
      expect(stubService.movieRequests.length, 1);
      expect(stubService.genreRequests.length, 1);
      expect(stubService.movieRequests.single.libraryId, isNull);
      expect(stubService.genreRequests.single.libraryId, isNull);
    });

    // Context: User is viewing All libraries and switches scope to a specific Jellyfin movie library.
    // Expected result: Updates selectedLibraryId, resets movies pagination to page 1 with ParentId, and refreshes library-scoped genres.
    test('selectLibrary_switchesScopeResetsPageAndRefreshesGenres', () async {
      final StubJellyfinMoviesService stubService = StubJellyfinMoviesService(
        onGetMovieLibraries: (GetJellyfinMovieLibrariesRequest request) async {
          return CollectionResult<JellyfinMovieLibrary>.success(
            actionType: request.actionType,
            items: const <JellyfinMovieLibrary>[
              JellyfinMovieLibrary(id: 'lib-4k', name: '4K Movies'),
              JellyfinMovieLibrary(id: 'lib-anime', name: 'Anime Movies'),
            ],
            totalCount: 2,
          );
        },
        onGetMovieGenres: (GetJellyfinMovieGenresRequest request) async {
          return CollectionResult<JellyfinMovieGenre>.success(
            actionType: request.actionType,
            items: request.libraryId == 'lib-anime'
                ? const <JellyfinMovieGenre>[
                    JellyfinMovieGenre(id: 'g-anime', name: 'Animation'),
                  ]
                : const <JellyfinMovieGenre>[
                    JellyfinMovieGenre(id: 'g-all', name: 'Action'),
                  ],
            totalCount: 1,
          );
        },
        onGetMovies: (GetJellyfinMoviesRequest request) async {
          return CollectionResult<JellyfinMovieItem>.success(
            actionType: request.actionType,
            items: <JellyfinMovieItem>[
              buildMovie(
                id: request.libraryId == 'lib-anime' ? 'm-anime' : 'm-all',
                title: request.libraryId == 'lib-anime'
                    ? 'Spirited Away'
                    : 'Arrival',
              ),
            ],
            totalCount: 1,
            page: request.page,
          );
        },
      );

      final ProviderContainer container = ProviderContainer(
        overrides: [
          jellyfinMoviesServiceProvider.overrideWithValue(stubService),
          moviesJellyfinSessionProvider.overrideWithValue(configuredSession),
        ],
      );
      addTearDown(container.dispose);

      container.listen<MoviesViewState>(moviesProvider, (_, _) {});
      await flushMicrotasks();

      await container.read(moviesProvider.notifier).selectLibrary('lib-anime');

      final MoviesViewState state = container.read(moviesProvider);
      expect(state.selectedLibraryId, 'lib-anime');
      expect(state.feed.currentPage, 1);
      expect(state.feed.items.single.title, 'Spirited Away');
      expect(state.genres.single.name, 'Animation');
      expect(stubService.movieRequests.last.libraryId, 'lib-anime');
      expect(stubService.movieRequests.last.page, 1);
      expect(stubService.genreRequests.last.libraryId, 'lib-anime');
    });

    // Context: User has active filters applied and types rapidly in the search box.
    // Expected result: Debounces keystrokes (350ms) and issues a single server request combining searchQuery with active filters.
    test('updateSearchQuery_debouncesAndCombinesWithActiveFilters', () async {
      final StubJellyfinMoviesService stubService = StubJellyfinMoviesService(
        onGetMovies: (GetJellyfinMoviesRequest request) async {
          return CollectionResult<JellyfinMovieItem>.success(
            actionType: request.actionType,
            items: <JellyfinMovieItem>[buildMovie(id: 'm-dune', title: 'Dune')],
            totalCount: 1,
            page: 1,
          );
        },
      );

      final ProviderContainer container = ProviderContainer(
        overrides: [
          jellyfinMoviesServiceProvider.overrideWithValue(stubService),
          moviesJellyfinSessionProvider.overrideWithValue(configuredSession),
        ],
      );
      addTearDown(container.dispose);

      container.listen<MoviesViewState>(moviesProvider, (_, _) {});
      await flushMicrotasks();

      const JellyfinMovieFilterCriteria activeFilters =
          JellyfinMovieFilterCriteria(
            watchedFilter: JellyfinWatchedFilter.unwatched,
            favoritesOnly: true,
          );
      await container.read(moviesProvider.notifier).applyFilters(activeFilters);
      final int requestsBeforeSearch = stubService.movieRequests.length;

      final MoviesNotifier notifier = container.read(moviesProvider.notifier);
      notifier.updateSearchQuery('D');
      notifier.updateSearchQuery('Du');
      notifier.updateSearchQuery('Dune');

      // Immediately after rapid keystrokes, no search request has fired yet.
      expect(stubService.movieRequests.length, requestsBeforeSearch);

      await Future<void>.delayed(
        MoviesNotifier.searchDebounceDuration +
            const Duration(milliseconds: 80),
      );

      expect(stubService.movieRequests.length, requestsBeforeSearch + 1);
      final GetJellyfinMoviesRequest combinedRequest =
          stubService.movieRequests.last;
      expect(combinedRequest.searchQuery, 'Dune');
      expect(combinedRequest.filters, activeFilters);
      expect(combinedRequest.page, 1);
    });

    // Context: Page 1 has hasMore: true and page 2 returns an overlapping movie ID alongside a new movie.
    // Expected result: Deduplicates by movie ID and appends only the new movie while advancing currentPage to 2.
    test('loadNextPage_deduplicatesItemsAndAppendsPageTwo', () async {
      final StubJellyfinMoviesService stubService = StubJellyfinMoviesService(
        onGetMovies: (GetJellyfinMoviesRequest request) async {
          if (request.page == 1) {
            return CollectionResult<JellyfinMovieItem>.success(
              actionType: request.actionType,
              items: <JellyfinMovieItem>[
                buildMovie(id: 'm-1', title: 'Movie 1'),
                buildMovie(id: 'm-2', title: 'Movie 2'),
              ],
              totalCount: 3,
              page: 1,
              pageSize: 2,
              hasMore: true,
            );
          }
          return CollectionResult<JellyfinMovieItem>.success(
            actionType: request.actionType,
            items: <JellyfinMovieItem>[
              buildMovie(id: 'm-2', title: 'Movie 2 Duplicate'),
              buildMovie(id: 'm-3', title: 'Movie 3'),
            ],
            totalCount: 3,
            page: 2,
            pageSize: 2,
          );
        },
      );

      final ProviderContainer container = ProviderContainer(
        overrides: [
          jellyfinMoviesServiceProvider.overrideWithValue(stubService),
          moviesJellyfinSessionProvider.overrideWithValue(configuredSession),
        ],
      );
      addTearDown(container.dispose);

      container.listen<MoviesViewState>(moviesProvider, (_, _) {});
      await flushMicrotasks();

      await container.read(moviesProvider.notifier).loadNextPage();

      final MoviesFeedViewState feed = container.read(moviesProvider).feed;
      expect(feed.currentPage, 2);
      expect(feed.hasMore, isFalse);
      expect(
        feed.items.map((JellyfinMovieItem item) => item.id).toList(),
        <String>['m-1', 'm-2', 'm-3'],
      );
      expect(feed.items[1].title, 'Movie 2');
    });

    // Context: Page 1 succeeded and page 2 fails with a Jellyfin offline error.
    // Expected result: Preserves all page-1 items untouched and exposes paginationError for non-destructive inline retry.
    test(
      'loadNextPage_failure_preservesExistingItemsAndSetsPaginationError',
      () async {
        final StubJellyfinMoviesService stubService = StubJellyfinMoviesService(
          onGetMovies: (GetJellyfinMoviesRequest request) async {
            if (request.page == 1) {
              return CollectionResult<JellyfinMovieItem>.success(
                actionType: request.actionType,
                items: <JellyfinMovieItem>[
                  buildMovie(id: 'm-1', title: 'Movie 1'),
                ],
                totalCount: 40,
                page: 1,
                pageSize: 30,
                hasMore: true,
              );
            }
            return CollectionResult<JellyfinMovieItem>.failure(
              actionType: request.actionType,
              status: ResultStatus.offline,
              error: const OpenfinError(
                code: OpenfinErrorCodes.jellyfinServerUnreachable,
                localizationKey:
                    OpenfinErrorLocalizationKeys.jellyfinServerUnreachable,
                technicalMessage: 'Server unreachable on page 2.',
              ),
            );
          },
        );

        final ProviderContainer container = ProviderContainer(
          overrides: [
            jellyfinMoviesServiceProvider.overrideWithValue(stubService),
            moviesJellyfinSessionProvider.overrideWithValue(configuredSession),
          ],
        );
        addTearDown(container.dispose);

        container.listen<MoviesViewState>(moviesProvider, (_, _) {});
        await flushMicrotasks();

        await container.read(moviesProvider.notifier).loadNextPage();

        final MoviesFeedViewState feed = container.read(moviesProvider).feed;
        expect(feed.items.length, 1);
        expect(feed.items.single.id, 'm-1');
        expect(feed.isLoadingMore, isFalse);
        expect(feed.initialError, isNull);
        expect(
          feed.paginationError?.code,
          OpenfinErrorCodes.jellyfinServerUnreachable,
        );
      },
    );

    // Context: Two overlapping feed requests resolve out of order (first request completes after second).
    // Expected result: Generation token discards the stale earlier response so the newer query result remains active.
    test(
      'concurrentRequests_staleResponse_discardedByGenerationToken',
      () async {
        final Completer<CollectionResult<JellyfinMovieItem>> firstCompleter =
            Completer<CollectionResult<JellyfinMovieItem>>();
        final Completer<CollectionResult<JellyfinMovieItem>> secondCompleter =
            Completer<CollectionResult<JellyfinMovieItem>>();
        int callIndex = 0;

        final StubJellyfinMoviesService stubService = StubJellyfinMoviesService(
          onGetMovies: (GetJellyfinMoviesRequest request) {
            callIndex += 1;
            if (callIndex == 1) {
              return Future<CollectionResult<JellyfinMovieItem>>.value(
                CollectionResult<JellyfinMovieItem>.success(
                  actionType: request.actionType,
                  items: <JellyfinMovieItem>[
                    buildMovie(id: 'm-init', title: 'Initial'),
                  ],
                  totalCount: 1,
                  page: 1,
                ),
              );
            }
            if (callIndex == 2) {
              return firstCompleter.future;
            }
            return secondCompleter.future;
          },
        );

        final ProviderContainer container = ProviderContainer(
          overrides: [
            jellyfinMoviesServiceProvider.overrideWithValue(stubService),
            moviesJellyfinSessionProvider.overrideWithValue(configuredSession),
          ],
        );
        addTearDown(container.dispose);

        container.listen<MoviesViewState>(moviesProvider, (_, _) {});
        await flushMicrotasks();

        final MoviesNotifier notifier = container.read(moviesProvider.notifier);
        final Future<void> slowFirstRequest = notifier.applyFilters(
          const JellyfinMovieFilterCriteria(
            watchedFilter: JellyfinWatchedFilter.watched,
          ),
        );
        final Future<void> fastSecondRequest = notifier.applyFilters(
          const JellyfinMovieFilterCriteria(favoritesOnly: true),
        );

        secondCompleter.complete(
          CollectionResult<JellyfinMovieItem>.success(
            actionType: ResultActionType.fetch,
            items: <JellyfinMovieItem>[
              buildMovie(id: 'm-newest', title: 'Newest Winner'),
            ],
            totalCount: 1,
            page: 1,
          ),
        );
        await fastSecondRequest;

        firstCompleter.complete(
          CollectionResult<JellyfinMovieItem>.success(
            actionType: ResultActionType.fetch,
            items: <JellyfinMovieItem>[
              buildMovie(id: 'm-stale', title: 'Stale Response'),
            ],
            totalCount: 1,
            page: 1,
          ),
        );
        await slowFirstRequest;

        final MoviesViewState state = container.read(moviesProvider);
        expect(state.feed.items.length, 1);
        expect(state.feed.items.single.id, 'm-newest');
        expect(state.feed.items.single.title, 'Newest Winner');
      },
    );

    // Context: User has selected a library, active search query, and custom filters; section.movies.filters is toggled OFF live.
    // Expected result: Resets filters back to defaults and reloads movies while strictly preserving selectedLibraryId and searchQuery.
    test(
      'featureFlagFiltersDisabled_clearsFiltersAndReloadsPreservingLibraryAndSearch',
      () async {
        final StubJellyfinMoviesService stubService = StubJellyfinMoviesService(
          onGetMovies: (GetJellyfinMoviesRequest request) async {
            return CollectionResult<JellyfinMovieItem>.success(
              actionType: request.actionType,
              items: <JellyfinMovieItem>[buildMovie(id: 'm-1', title: 'Dune')],
              totalCount: 1,
              page: 1,
            );
          },
        );

        final ProviderContainer container = ProviderContainer(
          overrides: [
            jellyfinMoviesServiceProvider.overrideWithValue(stubService),
            moviesJellyfinSessionProvider.overrideWithValue(configuredSession),
            moviesFeatureFlagsProvider.overrideWithValue((
              isModuleEnabled: true,
              isFiltersEnabled: true,
            )),
          ],
        );
        addTearDown(container.dispose);

        container.listen<MoviesViewState>(moviesProvider, (_, _) {});
        await flushMicrotasks();

        final MoviesNotifier notifier = container.read(moviesProvider.notifier);
        await notifier.selectLibrary('lib-4k');
        await notifier.applyFilters(
          const JellyfinMovieFilterCriteria(
            sortField: JellyfinMovieSortField.communityRating,
            sortOrder: SortOrder.descending,
            favoritesOnly: true,
          ),
        );
        notifier.updateSearchQuery('Dune');
        await Future<void>.delayed(
          MoviesNotifier.searchDebounceDuration +
              const Duration(milliseconds: 60),
        );

        // Toggle section.movies.filters OFF live.
        container.updateOverrides([
          jellyfinMoviesServiceProvider.overrideWithValue(stubService),
          moviesJellyfinSessionProvider.overrideWithValue(configuredSession),
          moviesFeatureFlagsProvider.overrideWithValue((
            isModuleEnabled: true,
            isFiltersEnabled: false,
          )),
        ]);
        await flushMicrotasks();

        final MoviesViewState state = container.read(moviesProvider);
        expect(state.filters, JellyfinMovieFilterCriteria.defaults);
        expect(state.selectedLibraryId, 'lib-4k');
        expect(state.searchQuery, 'Dune');
        expect(stubService.movieRequests.last.libraryId, 'lib-4k');
        expect(stubService.movieRequests.last.searchQuery, 'Dune');
        expect(
          stubService.movieRequests.last.filters,
          JellyfinMovieFilterCriteria.defaults,
        );
      },
    );
  });
}

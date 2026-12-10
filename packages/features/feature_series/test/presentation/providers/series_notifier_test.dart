import 'dart:async';

import 'package:feature_series/feature_series.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../support/stub_jellyfin_series_service.dart';

void main() {
  group('SeriesNotifierTest', () {
    const SeriesJellyfinSessionState configuredSession =
        SeriesJellyfinSessionState(
          isConfigured: true,
          serverUrl: 'https://jellyfin.example.com',
          userId: 'user-42',
          deviceId: 'device-001',
          accessToken: 'jf-token-active',
        );

    JellyfinSeriesItem buildSeries({
      required String id,
      required String title,
      int premiereYear = 2022,
    }) {
      return JellyfinSeriesItem(
        id: id,
        title: title,
        premiereYear: premiereYear,
        status: JellyfinSeriesStatus.continuing,
        communityRating: 8.6,
      );
    }

    Future<void> flushMicrotasks() async {
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
    }

    // Context: module.series feature flag is disabled while a valid Jellyfin session exists.
    // Expected result: SeriesNotifier stays at initial state and triggers strictly zero Jellyfin network calls.
    test('build_moduleDisabled_triggersZeroNetworkCalls', () async {
      final StubJellyfinSeriesService stubService = StubJellyfinSeriesService();

      final ProviderContainer container = ProviderContainer(
        overrides: [
          jellyfinSeriesServiceProvider.overrideWithValue(stubService),
          seriesJellyfinSessionProvider.overrideWithValue(configuredSession),
          seriesFeatureFlagsProvider.overrideWithValue((
            isModuleEnabled: false,
            isFiltersEnabled: true,
          )),
        ],
      );
      addTearDown(container.dispose);

      container.listen<SeriesViewState>(seriesProvider, (_, _) {});
      await flushMicrotasks();

      expect(stubService.libraryRequests, isEmpty);
      expect(stubService.seriesRequests, isEmpty);
      expect(stubService.genreRequests, isEmpty);
      expect(container.read(seriesProvider).feed.items, isEmpty);
    });

    // Context: SeriesNotifier initializes with a configured Jellyfin session and all flags enabled.
    // Expected result: Fetches TV series libraries, page 1 of series, and series genres in parallel.
    test('build_configuredSession_loadsLibrariesPageOneAndGenres', () async {
      final StubJellyfinSeriesService stubService = StubJellyfinSeriesService(
        onGetSeriesLibraries:
            (GetJellyfinSeriesLibrariesRequest request) async {
              return CollectionResult<JellyfinSeriesLibrary>.success(
                actionType: request.actionType,
                items: const <JellyfinSeriesLibrary>[
                  JellyfinSeriesLibrary(id: 'lib-tv-1', name: 'TV Shows'),
                  JellyfinSeriesLibrary(id: 'lib-tv-2', name: 'Anime Series'),
                ],
                totalCount: 2,
              );
            },
        onGetSeriesGenres: (GetJellyfinSeriesGenresRequest request) async {
          return CollectionResult<JellyfinSeriesGenre>.success(
            actionType: request.actionType,
            items: const <JellyfinSeriesGenre>[
              JellyfinSeriesGenre(id: 'g-1', name: 'Drama'),
              JellyfinSeriesGenre(id: 'g-2', name: 'Sci-Fi'),
            ],
            totalCount: 2,
          );
        },
        onGetSeries: (GetJellyfinSeriesRequest request) async {
          return CollectionResult<JellyfinSeriesItem>.success(
            actionType: request.actionType,
            items: <JellyfinSeriesItem>[
              buildSeries(id: 's-1', title: 'Severance'),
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
          jellyfinSeriesServiceProvider.overrideWithValue(stubService),
          seriesJellyfinSessionProvider.overrideWithValue(configuredSession),
        ],
      );
      addTearDown(container.dispose);

      container.listen<SeriesViewState>(seriesProvider, (_, _) {});
      await flushMicrotasks();

      final SeriesViewState state = container.read(seriesProvider);
      expect(state.libraries.length, 2);
      expect(state.genres.length, 2);
      expect(state.feed.items.length, 1);
      expect(state.feed.items.single.title, 'Severance');
      expect(state.feed.currentPage, 1);
      expect(state.feed.hasMore, isTrue);
      expect(stubService.libraryRequests.length, 1);
      expect(stubService.seriesRequests.length, 1);
      expect(stubService.genreRequests.length, 1);
      expect(stubService.seriesRequests.single.libraryId, isNull);
      expect(stubService.genreRequests.single.libraryId, isNull);
    });

    // Context: User is viewing All libraries and switches scope to a specific Jellyfin TV library.
    // Expected result: Updates selectedLibraryId, resets series pagination to page 1 with ParentId, and refreshes library-scoped genres.
    test('selectLibrary_switchesScopeResetsPageAndRefreshesGenres', () async {
      final StubJellyfinSeriesService stubService = StubJellyfinSeriesService(
        onGetSeriesLibraries:
            (GetJellyfinSeriesLibrariesRequest request) async {
              return CollectionResult<JellyfinSeriesLibrary>.success(
                actionType: request.actionType,
                items: const <JellyfinSeriesLibrary>[
                  JellyfinSeriesLibrary(id: 'lib-drama', name: 'TV Shows'),
                  JellyfinSeriesLibrary(id: 'lib-anime', name: 'Anime Series'),
                ],
                totalCount: 2,
              );
            },
        onGetSeriesGenres: (GetJellyfinSeriesGenresRequest request) async {
          return CollectionResult<JellyfinSeriesGenre>.success(
            actionType: request.actionType,
            items: request.libraryId == 'lib-anime'
                ? const <JellyfinSeriesGenre>[
                    JellyfinSeriesGenre(id: 'g-anime', name: 'Animation'),
                  ]
                : const <JellyfinSeriesGenre>[
                    JellyfinSeriesGenre(id: 'g-all', name: 'Drama'),
                  ],
            totalCount: 1,
          );
        },
        onGetSeries: (GetJellyfinSeriesRequest request) async {
          return CollectionResult<JellyfinSeriesItem>.success(
            actionType: request.actionType,
            items: <JellyfinSeriesItem>[
              buildSeries(
                id: request.libraryId == 'lib-anime' ? 's-anime' : 's-all',
                title: request.libraryId == 'lib-anime'
                    ? 'Frieren'
                    : 'Severance',
              ),
            ],
            totalCount: 1,
            page: request.page,
          );
        },
      );

      final ProviderContainer container = ProviderContainer(
        overrides: [
          jellyfinSeriesServiceProvider.overrideWithValue(stubService),
          seriesJellyfinSessionProvider.overrideWithValue(configuredSession),
        ],
      );
      addTearDown(container.dispose);

      container.listen<SeriesViewState>(seriesProvider, (_, _) {});
      await flushMicrotasks();

      await container.read(seriesProvider.notifier).selectLibrary('lib-anime');

      final SeriesViewState state = container.read(seriesProvider);
      expect(state.selectedLibraryId, 'lib-anime');
      expect(state.feed.currentPage, 1);
      expect(state.feed.items.single.title, 'Frieren');
      expect(state.genres.single.name, 'Animation');
      expect(stubService.seriesRequests.last.libraryId, 'lib-anime');
      expect(stubService.seriesRequests.last.page, 1);
      expect(stubService.genreRequests.last.libraryId, 'lib-anime');
    });

    // Context: User has active filters applied and types rapidly in the search box.
    // Expected result: Debounces keystrokes (350ms) and issues a single server request combining searchQuery with active filters.
    test('updateSearchQuery_debouncesAndCombinesWithActiveFilters', () async {
      final StubJellyfinSeriesService stubService = StubJellyfinSeriesService(
        onGetSeries: (GetJellyfinSeriesRequest request) async {
          return CollectionResult<JellyfinSeriesItem>.success(
            actionType: request.actionType,
            items: <JellyfinSeriesItem>[
              buildSeries(id: 's-andor', title: 'Andor'),
            ],
            totalCount: 1,
            page: 1,
          );
        },
      );

      final ProviderContainer container = ProviderContainer(
        overrides: [
          jellyfinSeriesServiceProvider.overrideWithValue(stubService),
          seriesJellyfinSessionProvider.overrideWithValue(configuredSession),
        ],
      );
      addTearDown(container.dispose);

      container.listen<SeriesViewState>(seriesProvider, (_, _) {});
      await flushMicrotasks();

      const JellyfinSeriesFilterCriteria activeFilters =
          JellyfinSeriesFilterCriteria(
            watchedFilter: JellyfinWatchedFilter.unwatched,
            favoritesOnly: true,
          );
      await container.read(seriesProvider.notifier).applyFilters(activeFilters);
      final int requestsBeforeSearch = stubService.seriesRequests.length;

      final SeriesNotifier notifier = container.read(seriesProvider.notifier);
      notifier.updateSearchQuery('A');
      notifier.updateSearchQuery('An');
      notifier.updateSearchQuery('Andor');

      // Immediately after rapid keystrokes, no search request has fired yet.
      expect(stubService.seriesRequests.length, requestsBeforeSearch);

      await Future<void>.delayed(
        SeriesNotifier.searchDebounceDuration +
            const Duration(milliseconds: 80),
      );

      expect(stubService.seriesRequests.length, requestsBeforeSearch + 1);
      final GetJellyfinSeriesRequest combinedRequest =
          stubService.seriesRequests.last;
      expect(combinedRequest.searchQuery, 'Andor');
      expect(combinedRequest.filters, activeFilters);
      expect(combinedRequest.page, 1);
    });

    // Context: Page 1 has hasMore: true and page 2 returns an overlapping series ID alongside a new series.
    // Expected result: Deduplicates by series ID and appends only the new series while advancing currentPage to 2.
    test('loadNextPage_deduplicatesItemsAndAppendsPageTwo', () async {
      final StubJellyfinSeriesService stubService = StubJellyfinSeriesService(
        onGetSeries: (GetJellyfinSeriesRequest request) async {
          if (request.page == 1) {
            return CollectionResult<JellyfinSeriesItem>.success(
              actionType: request.actionType,
              items: <JellyfinSeriesItem>[
                buildSeries(id: 's-1', title: 'Series 1'),
                buildSeries(id: 's-2', title: 'Series 2'),
              ],
              totalCount: 3,
              page: 1,
              pageSize: 2,
              hasMore: true,
            );
          }
          return CollectionResult<JellyfinSeriesItem>.success(
            actionType: request.actionType,
            items: <JellyfinSeriesItem>[
              buildSeries(id: 's-2', title: 'Series 2 Duplicate'),
              buildSeries(id: 's-3', title: 'Series 3'),
            ],
            totalCount: 3,
            page: 2,
            pageSize: 2,
          );
        },
      );

      final ProviderContainer container = ProviderContainer(
        overrides: [
          jellyfinSeriesServiceProvider.overrideWithValue(stubService),
          seriesJellyfinSessionProvider.overrideWithValue(configuredSession),
        ],
      );
      addTearDown(container.dispose);

      container.listen<SeriesViewState>(seriesProvider, (_, _) {});
      await flushMicrotasks();

      await container.read(seriesProvider.notifier).loadNextPage();

      final SeriesFeedViewState feed = container.read(seriesProvider).feed;
      expect(feed.currentPage, 2);
      expect(feed.hasMore, isFalse);
      expect(
        feed.items.map((JellyfinSeriesItem item) => item.id).toList(),
        <String>['s-1', 's-2', 's-3'],
      );
      expect(feed.items[1].title, 'Series 2');
    });

    // Context: Page 1 succeeded and page 2 fails with a Jellyfin offline error.
    // Expected result: Preserves all page-1 items untouched and exposes paginationError for non-destructive inline retry.
    test(
      'loadNextPage_failure_preservesExistingItemsAndSetsPaginationError',
      () async {
        final StubJellyfinSeriesService stubService = StubJellyfinSeriesService(
          onGetSeries: (GetJellyfinSeriesRequest request) async {
            if (request.page == 1) {
              return CollectionResult<JellyfinSeriesItem>.success(
                actionType: request.actionType,
                items: <JellyfinSeriesItem>[
                  buildSeries(id: 's-1', title: 'Series 1'),
                ],
                totalCount: 40,
                page: 1,
                pageSize: 30,
                hasMore: true,
              );
            }
            return CollectionResult<JellyfinSeriesItem>.failure(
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
            jellyfinSeriesServiceProvider.overrideWithValue(stubService),
            seriesJellyfinSessionProvider.overrideWithValue(configuredSession),
          ],
        );
        addTearDown(container.dispose);

        container.listen<SeriesViewState>(seriesProvider, (_, _) {});
        await flushMicrotasks();

        await container.read(seriesProvider.notifier).loadNextPage();

        final SeriesFeedViewState feed = container.read(seriesProvider).feed;
        expect(feed.items.length, 1);
        expect(feed.items.single.id, 's-1');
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
        final Completer<CollectionResult<JellyfinSeriesItem>> firstCompleter =
            Completer<CollectionResult<JellyfinSeriesItem>>();
        final Completer<CollectionResult<JellyfinSeriesItem>> secondCompleter =
            Completer<CollectionResult<JellyfinSeriesItem>>();
        int callIndex = 0;

        final StubJellyfinSeriesService stubService = StubJellyfinSeriesService(
          onGetSeries: (GetJellyfinSeriesRequest request) {
            callIndex += 1;
            if (callIndex == 1) {
              return Future<CollectionResult<JellyfinSeriesItem>>.value(
                CollectionResult<JellyfinSeriesItem>.success(
                  actionType: request.actionType,
                  items: <JellyfinSeriesItem>[
                    buildSeries(id: 's-init', title: 'Initial'),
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
            jellyfinSeriesServiceProvider.overrideWithValue(stubService),
            seriesJellyfinSessionProvider.overrideWithValue(configuredSession),
          ],
        );
        addTearDown(container.dispose);

        container.listen<SeriesViewState>(seriesProvider, (_, _) {});
        await flushMicrotasks();

        final SeriesNotifier notifier = container.read(seriesProvider.notifier);
        final Future<void> slowFirstRequest = notifier.applyFilters(
          const JellyfinSeriesFilterCriteria(
            watchedFilter: JellyfinWatchedFilter.watched,
          ),
        );
        final Future<void> fastSecondRequest = notifier.applyFilters(
          const JellyfinSeriesFilterCriteria(favoritesOnly: true),
        );

        secondCompleter.complete(
          CollectionResult<JellyfinSeriesItem>.success(
            actionType: ResultActionType.fetch,
            items: <JellyfinSeriesItem>[
              buildSeries(id: 's-newest', title: 'Newest Winner'),
            ],
            totalCount: 1,
            page: 1,
          ),
        );
        await fastSecondRequest;

        firstCompleter.complete(
          CollectionResult<JellyfinSeriesItem>.success(
            actionType: ResultActionType.fetch,
            items: <JellyfinSeriesItem>[
              buildSeries(id: 's-stale', title: 'Stale Response'),
            ],
            totalCount: 1,
            page: 1,
          ),
        );
        await slowFirstRequest;

        final SeriesViewState state = container.read(seriesProvider);
        expect(state.feed.items.length, 1);
        expect(state.feed.items.single.id, 's-newest');
        expect(state.feed.items.single.title, 'Newest Winner');
      },
    );

    // Context: User has selected a library, active search query, and custom filters; section.series.filters is toggled OFF live.
    // Expected result: Resets filters back to defaults and reloads series while strictly preserving selectedLibraryId and searchQuery.
    test(
      'featureFlagFiltersDisabled_clearsFiltersAndReloadsPreservingLibraryAndSearch',
      () async {
        final StubJellyfinSeriesService stubService = StubJellyfinSeriesService(
          onGetSeries: (GetJellyfinSeriesRequest request) async {
            return CollectionResult<JellyfinSeriesItem>.success(
              actionType: request.actionType,
              items: <JellyfinSeriesItem>[
                buildSeries(id: 's-1', title: 'Severance'),
              ],
              totalCount: 1,
              page: 1,
            );
          },
        );

        final ProviderContainer container = ProviderContainer(
          overrides: [
            jellyfinSeriesServiceProvider.overrideWithValue(stubService),
            seriesJellyfinSessionProvider.overrideWithValue(configuredSession),
            seriesFeatureFlagsProvider.overrideWithValue((
              isModuleEnabled: true,
              isFiltersEnabled: true,
            )),
          ],
        );
        addTearDown(container.dispose);

        container.listen<SeriesViewState>(seriesProvider, (_, _) {});
        await flushMicrotasks();

        final SeriesNotifier notifier = container.read(seriesProvider.notifier);
        await notifier.selectLibrary('lib-tv-1');
        await notifier.applyFilters(
          const JellyfinSeriesFilterCriteria(
            sortField: JellyfinSeriesSortField.communityRating,
            sortOrder: SortOrder.descending,
            favoritesOnly: true,
          ),
        );
        notifier.updateSearchQuery('Severance');
        await Future<void>.delayed(
          SeriesNotifier.searchDebounceDuration +
              const Duration(milliseconds: 60),
        );

        // Toggle section.series.filters OFF live.
        container.updateOverrides([
          jellyfinSeriesServiceProvider.overrideWithValue(stubService),
          seriesJellyfinSessionProvider.overrideWithValue(configuredSession),
          seriesFeatureFlagsProvider.overrideWithValue((
            isModuleEnabled: true,
            isFiltersEnabled: false,
          )),
        ]);
        await flushMicrotasks();

        final SeriesViewState state = container.read(seriesProvider);
        expect(state.filters, JellyfinSeriesFilterCriteria.defaults);
        expect(state.selectedLibraryId, 'lib-tv-1');
        expect(state.searchQuery, 'Severance');
        expect(stubService.seriesRequests.last.libraryId, 'lib-tv-1');
        expect(stubService.seriesRequests.last.searchQuery, 'Severance');
        expect(
          stubService.seriesRequests.last.filters,
          JellyfinSeriesFilterCriteria.defaults,
        );
      },
    );
  });
}

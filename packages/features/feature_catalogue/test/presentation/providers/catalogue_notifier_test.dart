import 'package:feature_catalogue/feature_catalogue.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../support/stub_seerr_catalogue_service.dart';
import '../../support/test_catalogue_flags_notifier.dart';

void main() {
  group('CatalogueNotifierTest', () {
    const CatalogueSeerrSessionState configuredSession =
        CatalogueSeerrSessionState(
          isConfigured: true,
          serverUrl: 'https://seerr.example.com',
          sessionCredential: 'connect.sid=s%3Aactive-session',
          languageCode: 'en',
        );

    SeerrCatalogueItem buildItem({
      required int id,
      required String title,
      SeerrMediaType mediaType = SeerrMediaType.movie,
    }) {
      return SeerrCatalogueItem(
        tmdbId: id,
        mediaType: mediaType,
        title: title,
        voteAverage: 8.0,
        releaseYear: 2024,
        availabilityStatus: SeerrMediaAvailabilityStatus.available,
      );
    }

    Future<void> flushMicrotasks() async {
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
    }

    // Context: CatalogueNotifier initializes with a configured Seerr session and all flags enabled.
    // Expected result: Defaults to the Movies tab, fetches page 1 of Movies discovery, and fetches Movie genres in the active locale.
    test('loadInitial_defaultMoviesTab_fetchesPageOneAndGenres', () async {
      final StubSeerrCatalogueService stubService = StubSeerrCatalogueService(
        onDiscoverMedia: (DiscoverSeerrCatalogueRequest request) async {
          return CollectionResult<SeerrCatalogueItem>.success(
            actionType: request.actionType,
            items: <SeerrCatalogueItem>[
              buildItem(id: 1, title: 'Dune: Part Two'),
            ],
            totalCount: 20,
            page: 1,
            pageSize: 20,
            hasMore: true,
          );
        },
        onGetGenres: (GetSeerrGenresRequest request) async {
          return CollectionResult<SeerrGenre>.success(
            actionType: request.actionType,
            items: const <SeerrGenre>[
              SeerrGenre(id: 28, name: 'Action'),
              SeerrGenre(id: 878, name: 'Sci-Fi'),
            ],
            totalCount: 2,
          );
        },
      );

      final ProviderContainer container = ProviderContainer(
        overrides: [
          seerrCatalogueServiceProvider.overrideWithValue(stubService),
          catalogueSeerrSessionProvider.overrideWithValue(configuredSession),
        ],
      );
      addTearDown(container.dispose);

      // Keep provider alive while initial microtask completes.
      container.listen<CatalogueViewState>(catalogueProvider, (_, _) {});
      await flushMicrotasks();

      final CatalogueViewState state = container.read(catalogueProvider);
      expect(state.activeTab, CatalogueTab.movies);
      expect(state.feed.items.length, 1);
      expect(state.feed.items.first.title, 'Dune: Part Two');
      expect(state.feed.currentPage, 1);
      expect(state.feed.hasMore, isTrue);
      expect(state.genres.length, 2);
      expect(stubService.discoverRequests.length, 1);
      expect(
        stubService.discoverRequests.first.mediaType,
        SeerrMediaType.movie,
      );
      expect(stubService.genreRequests.length, 1);
      expect(stubService.genreRequests.first.mediaType, SeerrMediaType.movie);
    });

    // Context: User has selected a Movie genre and minVoteAverage filter, then switches from Movies to Series.
    // Expected result: Clears genreId while keeping shared filters, fetches Series discovery, and reloads TV genres.
    test('selectTab_moviesToSeries_resetsGenreAndFetchesTvGenres', () async {
      final StubSeerrCatalogueService stubService = StubSeerrCatalogueService(
        onDiscoverMedia: (DiscoverSeerrCatalogueRequest request) async {
          return CollectionResult<SeerrCatalogueItem>.success(
            actionType: request.actionType,
            items: <SeerrCatalogueItem>[
              buildItem(
                id: request.mediaType == SeerrMediaType.movie ? 10 : 20,
                title: request.mediaType == SeerrMediaType.movie
                    ? 'Movie A'
                    : 'Series B',
                mediaType: request.mediaType,
              ),
            ],
            totalCount: 1,
            page: 1,
          );
        },
        onGetGenres: (GetSeerrGenresRequest request) async {
          return CollectionResult<SeerrGenre>.success(
            actionType: request.actionType,
            items: request.mediaType == SeerrMediaType.movie
                ? const <SeerrGenre>[SeerrGenre(id: 28, name: 'Action')]
                : const <SeerrGenre>[
                    SeerrGenre(id: 10765, name: 'Sci-Fi & Fantasy'),
                  ],
            totalCount: 1,
          );
        },
      );

      final ProviderContainer container = ProviderContainer(
        overrides: [
          seerrCatalogueServiceProvider.overrideWithValue(stubService),
          catalogueSeerrSessionProvider.overrideWithValue(configuredSession),
        ],
      );
      addTearDown(container.dispose);

      container.listen<CatalogueViewState>(catalogueProvider, (_, _) {});
      await flushMicrotasks();

      final CatalogueNotifier notifier = container.read(
        catalogueProvider.notifier,
      );
      await notifier.applyFilters(
        const SeerrCatalogueFilterCriteria(genreId: 28, minVoteAverage: 7.5),
      );
      expect(container.read(catalogueProvider).filters.genreId, 28);

      await notifier.selectTab(CatalogueTab.series);

      final CatalogueViewState state = container.read(catalogueProvider);
      expect(state.activeTab, CatalogueTab.series);
      expect(state.filters.genreId, isNull);
      expect(state.filters.minVoteAverage, 7.5);
      expect(state.genres.single.id, 10765);
      expect(stubService.discoverRequests.last.mediaType, SeerrMediaType.tv);
      expect(stubService.discoverRequests.last.filters.genreId, isNull);
      expect(stubService.genreRequests.last.mediaType, SeerrMediaType.tv);
    });

    // Context: User types rapid characters into the search bar on the Movies tab.
    // Expected result: Debounces calls until ~350ms elapses and executes a single searchMedia request scoped to SeerrMediaType.movie.
    test('updateSearchQuery_debouncesAndScopesToActiveTab', () async {
      final StubSeerrCatalogueService stubService = StubSeerrCatalogueService(
        onSearchMedia: (SearchSeerrCatalogueRequest request) async {
          return CollectionResult<SeerrCatalogueItem>.success(
            actionType: request.actionType,
            items: <SeerrCatalogueItem>[buildItem(id: 99, title: 'Dune')],
            totalCount: 1,
            page: 1,
          );
        },
      );

      final ProviderContainer container = ProviderContainer(
        overrides: [
          seerrCatalogueServiceProvider.overrideWithValue(stubService),
          catalogueSeerrSessionProvider.overrideWithValue(configuredSession),
        ],
      );
      addTearDown(container.dispose);

      container.listen<CatalogueViewState>(catalogueProvider, (_, _) {});
      await flushMicrotasks();

      final CatalogueNotifier notifier = container.read(
        catalogueProvider.notifier,
      );
      notifier.updateSearchQuery('du');
      notifier.updateSearchQuery('dun');
      notifier.updateSearchQuery('dune');

      // Immediately after typing, no search request should have fired yet.
      expect(stubService.searchRequests, isEmpty);

      await Future<void>.delayed(const Duration(milliseconds: 420));

      expect(stubService.searchRequests.length, 1);
      expect(stubService.searchRequests.single.query, 'dune');
      expect(
        stubService.searchRequests.single.mediaTypeFilter,
        SeerrMediaType.movie,
      );
      expect(container.read(catalogueProvider).feed.items.single.title, 'Dune');
    });

    // Context: Page 1 succeeds with hasMore = true, then page 2 fails with an offline timeout error.
    // Expected result: Preserves page 1 items intact and records paginationError without wiping the grid.
    test(
      'loadNextPage_pageTwoFailure_preservesPageOneItemsAndSetsPaginationError',
      () async {
        final StubSeerrCatalogueService stubService = StubSeerrCatalogueService(
          onDiscoverMedia: (DiscoverSeerrCatalogueRequest request) async {
            if (request.page == 1) {
              return CollectionResult<SeerrCatalogueItem>.success(
                actionType: request.actionType,
                items: <SeerrCatalogueItem>[
                  buildItem(id: 1, title: 'Page 1 Movie'),
                ],
                totalCount: 40,
                page: 1,
                hasMore: true,
              );
            }
            return CollectionResult<SeerrCatalogueItem>.failure(
              actionType: request.actionType,
              status: ResultStatus.offline,
              error: const OpenfinError(
                code: OpenfinErrorCodes.seerrServerTimeout,
                localizationKey:
                    OpenfinErrorLocalizationKeys.seerrServerTimeout,
                technicalMessage: 'Timeout on page 2',
              ),
            );
          },
        );

        final ProviderContainer container = ProviderContainer(
          overrides: [
            seerrCatalogueServiceProvider.overrideWithValue(stubService),
            catalogueSeerrSessionProvider.overrideWithValue(configuredSession),
          ],
        );
        addTearDown(container.dispose);

        container.listen<CatalogueViewState>(catalogueProvider, (_, _) {});
        await flushMicrotasks();

        await container.read(catalogueProvider.notifier).loadNextPage();

        final CatalogueFeedViewState feed = container
            .read(catalogueProvider)
            .feed;
        expect(feed.items.length, 1);
        expect(feed.items.first.title, 'Page 1 Movie');
        expect(feed.currentPage, 1);
        expect(feed.isLoadingMore, isFalse);
        expect(
          feed.paginationError?.code,
          OpenfinErrorCodes.seerrServerTimeout,
        );
      },
    );

    // Context: Page 2 previously failed, and the user taps Retry (retryNextPage) when the server recovers.
    // Expected result: Clears paginationError, appends page 2 items to page 1 items, and advances currentPage to 2.
    test('retryNextPage_afterFailure_appendsPageTwoItems', () async {
      bool shouldFailPageTwo = true;
      final StubSeerrCatalogueService stubService = StubSeerrCatalogueService(
        onDiscoverMedia: (DiscoverSeerrCatalogueRequest request) async {
          if (request.page == 1) {
            return CollectionResult<SeerrCatalogueItem>.success(
              actionType: request.actionType,
              items: <SeerrCatalogueItem>[
                buildItem(id: 1, title: 'Page 1 Movie'),
              ],
              totalCount: 2,
              page: 1,
              hasMore: true,
            );
          }
          if (shouldFailPageTwo) {
            return CollectionResult<SeerrCatalogueItem>.failure(
              actionType: request.actionType,
              status: ResultStatus.offline,
              error: const OpenfinError(
                code: OpenfinErrorCodes.seerrServerUnreachable,
                localizationKey:
                    OpenfinErrorLocalizationKeys.seerrServerUnreachable,
                technicalMessage: 'Transient outage',
              ),
            );
          }
          return CollectionResult<SeerrCatalogueItem>.success(
            actionType: request.actionType,
            items: <SeerrCatalogueItem>[
              buildItem(id: 2, title: 'Page 2 Movie'),
            ],
            totalCount: 2,
            page: 2,
          );
        },
      );

      final ProviderContainer container = ProviderContainer(
        overrides: [
          seerrCatalogueServiceProvider.overrideWithValue(stubService),
          catalogueSeerrSessionProvider.overrideWithValue(configuredSession),
        ],
      );
      addTearDown(container.dispose);

      container.listen<CatalogueViewState>(catalogueProvider, (_, _) {});
      await flushMicrotasks();

      final CatalogueNotifier notifier = container.read(
        catalogueProvider.notifier,
      );
      await notifier.loadNextPage();
      expect(container.read(catalogueProvider).feed.paginationError, isNotNull);

      shouldFailPageTwo = false;
      await notifier.retryNextPage();

      final CatalogueFeedViewState feed = container
          .read(catalogueProvider)
          .feed;
      expect(feed.paginationError, isNull);
      expect(feed.currentPage, 2);
      expect(feed.hasMore, isFalse);
      expect(
        feed.items.map((SeerrCatalogueItem item) => item.title).toList(),
        <String>['Page 1 Movie', 'Page 2 Movie'],
      );
    });

    // Context: User has active discovery filters applied, then section.catalogue.filters is disabled live.
    // Expected result: Resets active filters back to defaults and reloads page 1 using default discovery criteria.
    test(
      'onFiltersFlagDisabled_resetsActiveFiltersAndReloadsDefault',
      () async {
        final StubSeerrCatalogueService stubService =
            StubSeerrCatalogueService();

        final ProviderContainer container = ProviderContainer(
          overrides: [
            seerrCatalogueServiceProvider.overrideWithValue(stubService),
            catalogueSeerrSessionProvider.overrideWithValue(configuredSession),
            catalogueFeatureFlagsProvider.overrideWithValue(
              CatalogueFeatureFlagsState.allEnabled,
            ),
          ],
        );
        addTearDown(container.dispose);

        container.listen<CatalogueViewState>(catalogueProvider, (_, _) {});
        await flushMicrotasks();

        await container
            .read(catalogueProvider.notifier)
            .applyFilters(
              const SeerrCatalogueFilterCriteria(
                sortField: SeerrCatalogueSortField.rating,
                minVoteAverage: 8.0,
              ),
            );
        expect(
          container.read(catalogueProvider).filters.hasActiveFilters,
          isTrue,
        );

        // Live-toggle section.catalogue.filters OFF.
        container.updateOverrides([
          seerrCatalogueServiceProvider.overrideWithValue(stubService),
          catalogueSeerrSessionProvider.overrideWithValue(configuredSession),
          catalogueFeatureFlagsProvider.overrideWithValue(
            const CatalogueFeatureFlagsState(isFiltersEnabled: false),
          ),
        ]);
        container.invalidate(catalogueFeatureFlagsProvider);
        await flushMicrotasks();

        final CatalogueViewState updated = container.read(catalogueProvider);
        expect(updated.filters, SeerrCatalogueFilterCriteria.defaults);
        expect(
          stubService.discoverRequests.last.filters,
          SeerrCatalogueFilterCriteria.defaults,
        );
      },
    );

    // Context: CatalogueNotifier has loaded Movies and unrelated flags (For You rails, trailers) are toggled live.
    // Expected result: Scoped .select(...) ignores unrelated flags and triggers 0 redundant discover or genre fetches.
    test(
      'featureFlags_unrelatedFlagsToggled_triggersZeroRedundantCatalogueFetches',
      () async {
        final StubSeerrCatalogueService stubService =
            StubSeerrCatalogueService();
        final NotifierProvider<
          TestCatalogueFlagsNotifier,
          CatalogueFeatureFlagsState
        >
        flagsProvider =
            NotifierProvider<
              TestCatalogueFlagsNotifier,
              CatalogueFeatureFlagsState
            >(TestCatalogueFlagsNotifier.new);

        final ProviderContainer container = ProviderContainer(
          overrides: [
            seerrCatalogueServiceProvider.overrideWithValue(stubService),
            catalogueSeerrSessionProvider.overrideWithValue(configuredSession),
            catalogueFeatureFlagsProvider.overrideWith(
              (Ref ref) => ref.watch(flagsProvider),
            ),
          ],
        );
        addTearDown(container.dispose);

        container.listen<CatalogueViewState>(catalogueProvider, (_, _) {});
        await flushMicrotasks();

        final int initialDiscoverCount = stubService.discoverRequests.length;
        final int initialGenreCount = stubService.genreRequests.length;

        container
            .read(flagsProvider.notifier)
            .setFlags(
              const CatalogueFeatureFlagsState(
                isTrendingEnabled: false,
                isPopularMoviesEnabled: false,
                isDetailTrailersEnabled: false,
                isBackgroundTrailerAutoplayEnabled: false,
              ),
            );
        await flushMicrotasks();

        expect(stubService.discoverRequests.length, initialDiscoverCount);
        expect(stubService.genreRequests.length, initialGenreCount);
      },
    );
  });
}

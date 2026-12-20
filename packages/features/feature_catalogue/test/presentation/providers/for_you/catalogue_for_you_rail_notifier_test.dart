import 'package:feature_catalogue/feature_catalogue.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../../support/stub_seerr_catalogue_service.dart';
import '../../../support/test_catalogue_flags_notifier.dart';

void main() {
  group('CatalogueForYouRailNotifierTest', () {
    const CatalogueSeerrSessionState validSession = CatalogueSeerrSessionState(
      isConfigured: true,
      serverUrl: 'https://seerr.example.com',
      sessionCredential: 'connect.sid=valid-session',
      languageCode: 'en',
      userId: 7,
    );

    final SeerrCatalogueItem duneMovie = SeerrCatalogueItem(
      tmdbId: 438631,
      mediaType: SeerrMediaType.movie,
      title: 'Dune',
      releaseYear: 2021,
      availabilityStatus: SeerrMediaAvailabilityStatus.available,
    );

    final SeerrCatalogueItem arrivalMovie = SeerrCatalogueItem(
      tmdbId: 329865,
      mediaType: SeerrMediaType.movie,
      title: 'Arrival',
      releaseYear: 2016,
      availabilityStatus: SeerrMediaAvailabilityStatus.requested,
    );

    final SeerrCatalogueItem bladeRunnerMovie = SeerrCatalogueItem(
      tmdbId: 335984,
      mediaType: SeerrMediaType.movie,
      title: 'Blade Runner 2049',
      releaseYear: 2017,
    );

    Future<void> flushAsync() async {
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
    }

    // Context: The Trending rail feature flag is disabled.
    // Expected result: Notifier stays idle and triggers zero Seerr network calls.
    test('build_railDisabled_staysIdleAndMakesZeroCalls', () async {
      final StubSeerrCatalogueService service = StubSeerrCatalogueService();
      final ProviderContainer container = ProviderContainer(
        overrides: [
          seerrCatalogueServiceProvider.overrideWithValue(service),
          catalogueSeerrSessionProvider.overrideWithValue(validSession),
          catalogueFeatureFlagsProvider.overrideWithValue(
            const CatalogueFeatureFlagsState(isTrendingEnabled: false),
          ),
        ],
      );
      addTearDown(container.dispose);

      final CatalogueForYouRailState state = container.read(
        catalogueForYouRailProvider(CatalogueForYouRailId.trending),
      );
      await flushAsync();

      expect(state.isLoadingInitial, isFalse);
      expect(state.items, isEmpty);
      expect(service.trendingRequests, isEmpty);
    });

    // Context: Jellyfin provides two recent watched seeds where the first yields 0 recommendations and the second yields Blade Runner 2049.
    // Expected result: Automatically skips the empty first seed, populates recommendations from the second seed, and sets source=jellyfin.
    test(
      'recommendations_jellyfinFirstSeedEmpty_fallsBackToSecondJellyfinSeed',
      () async {
        final StubSeerrCatalogueService service = StubSeerrCatalogueService(
          onGetRecommendations: (GetSeerrRecommendationsRequest request) async {
            if (request.tmdbId == 111) {
              return CollectionResult<SeerrCatalogueItem>.success(
                actionType: request.actionType,
                items: const <SeerrCatalogueItem>[],
                totalCount: 0,
                page: 1,
                pageSize: 20,
              );
            }
            return CollectionResult<SeerrCatalogueItem>.success(
              actionType: request.actionType,
              items: <SeerrCatalogueItem>[bladeRunnerMovie],
              totalCount: 1,
              page: 1,
              pageSize: 20,
            );
          },
        );

        final ProviderContainer container = ProviderContainer(
          overrides: [
            seerrCatalogueServiceProvider.overrideWithValue(service),
            catalogueSeerrSessionProvider.overrideWithValue(validSession),
            catalogueFeatureFlagsProvider.overrideWithValue(
              CatalogueFeatureFlagsState.allEnabled,
            ),
            catalogueJellyfinSeedResolverProvider.overrideWithValue(({
              int limit = 8,
            }) async {
              return CollectionResult<JellyfinRecommendationSeed>.success(
                actionType: ResultActionType.fetch,
                items: const <JellyfinRecommendationSeed>[
                  JellyfinRecommendationSeed(
                    tmdbId: 111,
                    mediaType: SeerrMediaType.movie,
                    title: 'Obscure Short Film',
                    jellyfinItemId: 'jf-111',
                  ),
                  JellyfinRecommendationSeed(
                    tmdbId: 438631,
                    mediaType: SeerrMediaType.movie,
                    title: 'Dune',
                    jellyfinItemId: 'jf-438631',
                  ),
                ],
                totalCount: 2,
              );
            }),
          ],
        );
        addTearDown(container.dispose);

        container.listen(
          catalogueForYouRailProvider(CatalogueForYouRailId.recommendations),
          (_, _) {},
          fireImmediately: true,
        );
        await flushAsync();

        final CatalogueForYouRailState state = container.read(
          catalogueForYouRailProvider(CatalogueForYouRailId.recommendations),
        );

        expect(state.items, <SeerrCatalogueItem>[bladeRunnerMovie]);
        expect(state.recommendationSeedTitle, 'Dune');
        expect(
          state.recommendationSeedSource,
          CatalogueRecommendationSeedSource.jellyfin,
        );
        expect(service.recommendationRequests.length, 2);
        expect(service.userRequestsCalls, isEmpty);
      },
    );

    // Context: Jellyfin is offline (returns failure), while the user has a recent Seerr request for Arrival that yields recommendations.
    // Expected result: Falls back silently to Seerr user requests with source=seerrRequest and zero error surfaced.
    test(
      'recommendations_jellyfinOffline_fallsBackToSeerrRequestsSilently',
      () async {
        final StubSeerrCatalogueService service = StubSeerrCatalogueService(
          onGetUserRequests: (GetSeerrUserRequestsRequest request) async {
            return CollectionResult<SeerrCatalogueItem>.success(
              actionType: request.actionType,
              items: <SeerrCatalogueItem>[arrivalMovie],
              totalCount: 1,
              page: 1,
              pageSize: 8,
            );
          },
          onGetRecommendations: (GetSeerrRecommendationsRequest request) async {
            return CollectionResult<SeerrCatalogueItem>.success(
              actionType: request.actionType,
              items: <SeerrCatalogueItem>[duneMovie],
              totalCount: 1,
              page: 1,
              pageSize: 20,
            );
          },
        );

        final ProviderContainer container = ProviderContainer(
          overrides: [
            seerrCatalogueServiceProvider.overrideWithValue(service),
            catalogueSeerrSessionProvider.overrideWithValue(validSession),
            catalogueFeatureFlagsProvider.overrideWithValue(
              CatalogueFeatureFlagsState.allEnabled,
            ),
            catalogueJellyfinSeedResolverProvider.overrideWithValue(({
              int limit = 8,
            }) async {
              return CollectionResult<JellyfinRecommendationSeed>.failure(
                actionType: ResultActionType.fetch,
                status: ResultStatus.offline,
                error: const OpenfinError(
                  code: OpenfinErrorCodes.jellyfinServerUnreachable,
                  localizationKey:
                      OpenfinErrorLocalizationKeys.jellyfinServerUnreachable,
                  technicalMessage: 'Jellyfin offline',
                ),
              );
            }),
          ],
        );
        addTearDown(container.dispose);

        container.listen(
          catalogueForYouRailProvider(CatalogueForYouRailId.recommendations),
          (_, _) {},
          fireImmediately: true,
        );
        await flushAsync();

        final CatalogueForYouRailState state = container.read(
          catalogueForYouRailProvider(CatalogueForYouRailId.recommendations),
        );

        expect(state.error, isNull);
        expect(state.items, <SeerrCatalogueItem>[duneMovie]);
        expect(state.recommendationSeedTitle, 'Arrival');
        expect(
          state.recommendationSeedSource,
          CatalogueRecommendationSeedSource.seerrRequest,
        );
      },
    );

    // Context: Neither Jellyfin nor Seerr requests yield any recommendations.
    // Expected result: Marks rail as loaded and empty so shouldHideWhenEmpty is true with zero error.
    test('recommendations_noEligibleSeeds_hidesCleanlyWithoutError', () async {
      final StubSeerrCatalogueService service = StubSeerrCatalogueService();
      final ProviderContainer container = ProviderContainer(
        overrides: [
          seerrCatalogueServiceProvider.overrideWithValue(service),
          catalogueSeerrSessionProvider.overrideWithValue(validSession),
          catalogueFeatureFlagsProvider.overrideWithValue(
            CatalogueFeatureFlagsState.allEnabled,
          ),
          catalogueJellyfinSeedResolverProvider.overrideWithValue(null),
        ],
      );
      addTearDown(container.dispose);

      container.listen(
        catalogueForYouRailProvider(CatalogueForYouRailId.recommendations),
        (_, _) {},
        fireImmediately: true,
      );
      await flushAsync();

      final CatalogueForYouRailState state = container.read(
        catalogueForYouRailProvider(CatalogueForYouRailId.recommendations),
      );

      expect(state.error, isNull);
      expect(state.items, isEmpty);
      expect(state.shouldHideWhenEmpty, isTrue);
    });

    // Context: Trending rail loads page 1 with hasMore=true and then loadNextPage() fetches page 2 containing one duplicate and one new item.
    // Expected result: Deduplicates by compositeKey and appends only the new item while advancing currentPage to 2.
    test('loadNextPage_paginatedRail_appendsUniqueItems', () async {
      final StubSeerrCatalogueService service = StubSeerrCatalogueService(
        onGetTrending: (GetSeerrTrendingRequest request) async {
          if (request.page == 1) {
            return CollectionResult<SeerrCatalogueItem>.success(
              actionType: request.actionType,
              items: <SeerrCatalogueItem>[duneMovie],
              totalCount: 2,
              page: 1,
              pageSize: 20,
              hasMore: true,
            );
          }
          return CollectionResult<SeerrCatalogueItem>.success(
            actionType: request.actionType,
            items: <SeerrCatalogueItem>[duneMovie, arrivalMovie],
            totalCount: 2,
            page: 2,
            pageSize: 20,
          );
        },
      );

      final ProviderContainer container = ProviderContainer(
        overrides: [
          seerrCatalogueServiceProvider.overrideWithValue(service),
          catalogueSeerrSessionProvider.overrideWithValue(validSession),
          catalogueFeatureFlagsProvider.overrideWithValue(
            CatalogueFeatureFlagsState.allEnabled,
          ),
        ],
      );
      addTearDown(container.dispose);

      container.listen(
        catalogueForYouRailProvider(CatalogueForYouRailId.trending),
        (_, _) {},
        fireImmediately: true,
      );
      await flushAsync();

      await container
          .read(
            catalogueForYouRailProvider(
              CatalogueForYouRailId.trending,
            ).notifier,
          )
          .loadNextPage();

      final CatalogueForYouRailState state = container.read(
        catalogueForYouRailProvider(CatalogueForYouRailId.trending),
      );

      expect(state.currentPage, 2);
      expect(state.hasMore, isFalse);
      expect(state.items, <SeerrCatalogueItem>[duneMovie, arrivalMovie]);
    });

    // Context: My Wishlist rail starts empty, then applyWatchlistItemAdded and applyWatchlistItemRemoved are invoked live.
    // Expected result: Rail becomes visible immediately when first item is added and collapses cleanly when the final item is removed.
    test('watchlist_applyAddedAndRemoved_updatesRailStateLive', () async {
      final StubSeerrCatalogueService service = StubSeerrCatalogueService();
      final ProviderContainer container = ProviderContainer(
        overrides: [
          seerrCatalogueServiceProvider.overrideWithValue(service),
          catalogueSeerrSessionProvider.overrideWithValue(validSession),
          catalogueFeatureFlagsProvider.overrideWithValue(
            CatalogueFeatureFlagsState.allEnabled,
          ),
        ],
      );
      addTearDown(container.dispose);

      container.listen(
        catalogueForYouRailProvider(CatalogueForYouRailId.watchlist),
        (_, _) {},
        fireImmediately: true,
      );
      await flushAsync();

      final CatalogueForYouRailNotifier notifier = container.read(
        catalogueForYouRailProvider(CatalogueForYouRailId.watchlist).notifier,
      );

      expect(
        container
            .read(catalogueForYouRailProvider(CatalogueForYouRailId.watchlist))
            .shouldHideWhenEmpty,
        isTrue,
      );

      notifier.applyWatchlistItemAdded(duneMovie);
      final CatalogueForYouRailState afterAdd = container.read(
        catalogueForYouRailProvider(CatalogueForYouRailId.watchlist),
      );
      expect(afterAdd.items, <SeerrCatalogueItem>[duneMovie]);
      expect(afterAdd.shouldHideWhenEmpty, isFalse);

      notifier.applyWatchlistItemRemoved(
        tmdbId: duneMovie.tmdbId,
        mediaType: duneMovie.mediaType,
      );
      final CatalogueForYouRailState afterRemove = container.read(
        catalogueForYouRailProvider(CatalogueForYouRailId.watchlist),
      );
      expect(afterRemove.items, isEmpty);
      expect(afterRemove.shouldHideWhenEmpty, isTrue);
    });

    // Context: Popular Movies rail fails with 401 unauthorized initially, then succeeds on retry().
    // Expected result: Sets isAuthExpired=true on failure and clears error/isAuthExpired upon successful retry.
    test('retry_after401AuthExpiry_recoversAndClearsAuthExpiredFlag', () async {
      bool shouldFail = true;
      final StubSeerrCatalogueService service = StubSeerrCatalogueService(
        onDiscoverMedia: (DiscoverSeerrCatalogueRequest request) async {
          if (shouldFail) {
            return CollectionResult<SeerrCatalogueItem>.failure(
              actionType: request.actionType,
              status: ResultStatus.unauthorized,
              error: const OpenfinError(
                code: OpenfinErrorCodes.seerrSessionExpired,
                localizationKey:
                    OpenfinErrorLocalizationKeys.seerrSessionExpired,
                technicalMessage: '401 Unauthorized',
              ),
            );
          }
          return CollectionResult<SeerrCatalogueItem>.success(
            actionType: request.actionType,
            items: <SeerrCatalogueItem>[duneMovie],
            totalCount: 1,
            page: 1,
            pageSize: 20,
          );
        },
      );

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
          seerrCatalogueServiceProvider.overrideWithValue(service),
          catalogueSeerrSessionProvider.overrideWithValue(validSession),
          catalogueFeatureFlagsProvider.overrideWith(
            (Ref ref) => ref.watch(flagsProvider),
          ),
        ],
      );
      addTearDown(container.dispose);

      container.listen(
        catalogueForYouRailProvider(CatalogueForYouRailId.popularMovies),
        (_, _) {},
        fireImmediately: true,
      );
      await flushAsync();

      final CatalogueForYouRailState failedState = container.read(
        catalogueForYouRailProvider(CatalogueForYouRailId.popularMovies),
      );
      expect(failedState.isAuthExpired, isTrue);
      expect(failedState.error, isNotNull);

      shouldFail = false;
      await container
          .read(
            catalogueForYouRailProvider(
              CatalogueForYouRailId.popularMovies,
            ).notifier,
          )
          .retry();

      final CatalogueForYouRailState recoveredState = container.read(
        catalogueForYouRailProvider(CatalogueForYouRailId.popularMovies),
      );
      expect(recoveredState.isAuthExpired, isFalse);
      expect(recoveredState.error, isNull);
      expect(recoveredState.items, <SeerrCatalogueItem>[duneMovie]);
    });

    // Context: Trending rail is loaded while unrelated For You rail and trailer feature flags are toggled live.
    // Expected result: Scoped .select(flags.isRailEnabled(railId)) triggers 0 redundant Trending requests.
    test(
      'featureFlags_unrelatedRailFlagsToggled_triggersZeroRedundantRailFetches',
      () async {
        final StubSeerrCatalogueService service = StubSeerrCatalogueService(
          onGetTrending: (GetSeerrTrendingRequest request) async {
            return CollectionResult<SeerrCatalogueItem>.success(
              actionType: request.actionType,
              items: <SeerrCatalogueItem>[duneMovie],
              totalCount: 1,
              page: 1,
              pageSize: 20,
            );
          },
        );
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
            seerrCatalogueServiceProvider.overrideWithValue(service),
            catalogueSeerrSessionProvider.overrideWithValue(validSession),
            catalogueFeatureFlagsProvider.overrideWith(
              (Ref ref) => ref.watch(flagsProvider),
            ),
          ],
        );
        addTearDown(container.dispose);

        container.listen(
          catalogueForYouRailProvider(CatalogueForYouRailId.trending),
          (_, _) {},
          fireImmediately: true,
        );
        await flushAsync();

        expect(service.trendingRequests, hasLength(1));

        // Toggle unrelated rails and trailer flags while keeping Trending enabled.
        container
            .read(flagsProvider.notifier)
            .setFlags(
              const CatalogueFeatureFlagsState(
                isPopularMoviesEnabled: false,
                isUpcomingMoviesEnabled: false,
                isDetailTrailersEnabled: false,
                isBackgroundTrailerAutoplayEnabled: false,
              ),
            );
        await flushAsync();

        expect(service.trendingRequests, hasLength(1));
      },
    );
  });
}

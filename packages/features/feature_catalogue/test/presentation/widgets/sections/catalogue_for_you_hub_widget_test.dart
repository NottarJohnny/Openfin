import 'package:feature_catalogue/feature_catalogue.dart';
import 'package:feature_catalogue/src/presentation/widgets/sections/catalogue_for_you_hub_widget.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../support/stub_seerr_catalogue_service.dart';
import '../../../support/test_carousel_variant_notifier.dart';
import '../../../support/test_catalogue_flags_notifier.dart';

void main() {
  group('CatalogueForYouHubWidgetTest', () {
    const CatalogueSeerrSessionState validSession = CatalogueSeerrSessionState(
      isConfigured: true,
      serverUrl: 'https://seerr.example.com',
      sessionCredential: 'connect.sid=user-session',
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

    final SeerrCatalogueItem severanceSeries = SeerrCatalogueItem(
      tmdbId: 95396,
      mediaType: SeerrMediaType.tv,
      title: 'Severance',
      releaseYear: 2022,
      availabilityStatus: SeerrMediaAvailabilityStatus.requested,
    );

    final SeerrCatalogueItem upcomingMovie = SeerrCatalogueItem(
      tmdbId: 9001,
      mediaType: SeerrMediaType.movie,
      title: 'Future Horizon',
      releaseYear: 2027,
    );

    final SeerrCatalogueItem upcomingSeries = SeerrCatalogueItem(
      tmdbId: 9002,
      mediaType: SeerrMediaType.tv,
      title: 'Starlight Chronicles',
      releaseYear: 2027,
    );

    final NotifierProvider<
      TestCatalogueFlagsNotifier,
      CatalogueFeatureFlagsState
    >
    testFlagsProvider =
        NotifierProvider<
          TestCatalogueFlagsNotifier,
          CatalogueFeatureFlagsState
        >(TestCatalogueFlagsNotifier.new);

    final NotifierProvider<
      TestCarouselVariantNotifier,
      ComponentVariantDescriptor
    >
    testVariantProvider =
        NotifierProvider<
          TestCarouselVariantNotifier,
          ComponentVariantDescriptor
        >(TestCarouselVariantNotifier.new);

    Widget buildHarness({
      required StubSeerrCatalogueService catalogueService,
      CatalogueJellyfinSeedResolver? jellyfinSeedResolver,
      ValueChanged<SeerrCatalogueItem>? onItemSelected,
      ValueChanged<CatalogueTab>? onSwitchTab,
      VoidCallback? onOpenIntegrations,
      VoidCallback? onOpenModulesSettings,
    }) {
      return ProviderScope(
        overrides: [
          seerrCatalogueServiceProvider.overrideWithValue(catalogueService),
          catalogueSeerrSessionProvider.overrideWithValue(validSession),
          catalogueFeatureFlagsProvider.overrideWith(
            (Ref ref) => ref.watch(testFlagsProvider),
          ),
          catalogueActiveCarouselVariantProvider.overrideWith(
            (Ref ref) => ref.watch(testVariantProvider),
          ),
          catalogueJellyfinSeedResolverProvider.overrideWithValue(
            jellyfinSeedResolver,
          ),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: FeatureCatalogueLocalizations.supportedLocales,
          localizationsDelegates:
              FeatureCatalogueLocalizations.localizationsDelegates,
          theme: OpenfinThemeBuilder.buildThemeData(
            configuration: const OpenfinThemeConfiguration(),
            brightness: Brightness.dark,
          ),
          home: Scaffold(
            body: GlassDockInsetScope(
              bottomInset: 84,
              child: Consumer(
                builder: (BuildContext context, WidgetRef ref, Widget? _) {
                  final CatalogueFeatureFlagsState flags = ref.watch(
                    catalogueFeatureFlagsProvider,
                  );
                  return CatalogueForYouHubWidget(
                    flags: flags,
                    onItemSelected: onItemSelected ?? (_) {},
                    onSwitchTab: onSwitchTab ?? (_) {},
                    onOpenIntegrations: onOpenIntegrations ?? () {},
                    onOpenModulesSettings: onOpenModulesSettings ?? () {},
                  );
                },
              ),
            ),
          ),
        ),
      );
    }

    // Context: All 8 For You flags are enabled with populated discovery rails, Jellyfin-seeded recommendations, empty wishlist, and See All actions.
    // Expected result: Renders contextualized "Because you watched Dune", hides empty My Wishlist, and switches to Movies tab when tapping See All on Popular Movies.
    testWidgets(
      'build_enabledRails_rendersContextualizedHeaderHidesEmptyPersonalRailAndHandlesSeeAll',
      (WidgetTester tester) async {
        CatalogueTab? switchedTab;
        final StubSeerrCatalogueService service = StubSeerrCatalogueService(
          onGetTrending: (GetSeerrTrendingRequest request) async =>
              CollectionResult<SeerrCatalogueItem>.success(
                actionType: request.actionType,
                items: <SeerrCatalogueItem>[duneMovie],
                totalCount: 1,
                page: 1,
                pageSize: 20,
              ),
          onGetRecommendations:
              (GetSeerrRecommendationsRequest request) async =>
                  CollectionResult<SeerrCatalogueItem>.success(
                    actionType: request.actionType,
                    items: <SeerrCatalogueItem>[severanceSeries],
                    totalCount: 1,
                    page: 1,
                    pageSize: 20,
                  ),
          onDiscoverMedia: (DiscoverSeerrCatalogueRequest request) async =>
              CollectionResult<SeerrCatalogueItem>.success(
                actionType: request.actionType,
                items: request.mediaType == SeerrMediaType.movie
                    ? <SeerrCatalogueItem>[duneMovie]
                    : <SeerrCatalogueItem>[severanceSeries],
                totalCount: 1,
                page: 1,
                pageSize: 20,
              ),
          onGetUpcomingMedia: (GetSeerrUpcomingMediaRequest request) async =>
              CollectionResult<SeerrCatalogueItem>.success(
                actionType: request.actionType,
                items: request.mediaType == SeerrMediaType.movie
                    ? <SeerrCatalogueItem>[upcomingMovie]
                    : <SeerrCatalogueItem>[upcomingSeries],
                totalCount: 1,
                page: 1,
                pageSize: 20,
              ),
        );

        await tester.pumpWidget(
          buildHarness(
            catalogueService: service,
            jellyfinSeedResolver: ({int limit = 8}) async {
              return CollectionResult<JellyfinRecommendationSeed>.success(
                actionType: ResultActionType.fetch,
                items: const <JellyfinRecommendationSeed>[
                  JellyfinRecommendationSeed(
                    tmdbId: 438631,
                    mediaType: SeerrMediaType.movie,
                    title: 'Dune',
                    jellyfinItemId: 'jf-dune',
                  ),
                ],
                totalCount: 1,
              );
            },
            onSwitchTab: (CatalogueTab tab) => switchedTab = tab,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Trending Now'), findsOneWidget);
        expect(find.text('Because you watched Dune'), findsOneWidget);
        expect(find.text('My Wishlist'), findsNothing);
        expect(find.text('Popular Movies'), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);

        final Finder firstSeeAll = find.text('See All').first;
        await tester.ensureVisible(firstSeeAll);
        await tester.tap(firstSeeAll);
        await tester.pump();

        expect(switchedTab, CatalogueTab.movies);
      },
    );

    // Context: User hot-swaps ComponentSlotIds.mediaCarousel from Classic Poster Rail (2:3) to Spotlight Backdrop Carousel (16:9).
    // Expected result: All visible rails switch to SpotlightBackdropCarouselWidget immediately with zero additional Seerr network requests.
    testWidgets(
      'carouselVariant_hotSwapClassicToSpotlight_updatesInPlaceWithZeroNetworkReload',
      (WidgetTester tester) async {
        final StubSeerrCatalogueService service = StubSeerrCatalogueService(
          onGetTrending: (GetSeerrTrendingRequest request) async =>
              CollectionResult<SeerrCatalogueItem>.success(
                actionType: request.actionType,
                items: <SeerrCatalogueItem>[duneMovie],
                totalCount: 1,
                page: 1,
                pageSize: 20,
              ),
        );

        await tester.pumpWidget(buildHarness(catalogueService: service));
        await tester.pumpAndSettle();

        expect(find.byType(ClassicPosterRailCarouselWidget), findsOneWidget);
        expect(find.byType(SpotlightBackdropCarouselWidget), findsNothing);
        final int trendingCallsBeforeSwap = service.trendingRequests.length;

        final ProviderContainer container = ProviderScope.containerOf(
          tester.element(find.byType(CatalogueForYouHubWidget)),
        );
        container
            .read(testVariantProvider.notifier)
            .selectVariant(ComponentVariantIds.carouselSpotlightBackdrop);
        await tester.pumpAndSettle();

        expect(find.byType(SpotlightBackdropCarouselWidget), findsOneWidget);
        expect(find.byType(ClassicPosterRailCarouselWidget), findsNothing);
        expect(service.trendingRequests.length, trendingCallsBeforeSwap);
      },
    );

    // Context: All 8 For You section flags are toggled OFF live.
    // Expected result: Displays the localized empty-hub Glass card and invokes onOpenModulesSettings when its CTA is tapped.
    testWidgets(
      'featureFlags_allDisabledLive_rendersEmptyHubWithModulesSettingsCta',
      (WidgetTester tester) async {
        int openModulesCalls = 0;
        final StubSeerrCatalogueService service = StubSeerrCatalogueService(
          onGetTrending: (GetSeerrTrendingRequest request) async =>
              CollectionResult<SeerrCatalogueItem>.success(
                actionType: request.actionType,
                items: <SeerrCatalogueItem>[duneMovie],
                totalCount: 1,
                page: 1,
                pageSize: 20,
              ),
        );

        await tester.pumpWidget(
          buildHarness(
            catalogueService: service,
            onOpenModulesSettings: () => openModulesCalls++,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Trending Now'), findsOneWidget);

        final ProviderContainer container = ProviderScope.containerOf(
          tester.element(find.byType(CatalogueForYouHubWidget)),
        );
        container
            .read(testFlagsProvider.notifier)
            .setFlags(
              const CatalogueFeatureFlagsState(
                isTrendingEnabled: false,
                isRecommendationsEnabled: false,
                isWatchlistEnabled: false,
                isRecentRequestsEnabled: false,
                isPopularMoviesEnabled: false,
                isPopularSeriesEnabled: false,
                isUpcomingMoviesEnabled: false,
                isUpcomingSeriesEnabled: false,
              ),
            );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('catalogue_for_you_empty_hub')),
          findsOneWidget,
        );
        expect(find.text('Trending Now'), findsNothing);

        await tester.tap(find.text('Open Modules Settings'));
        await tester.pump();
        expect(openModulesCalls, 1);
      },
    );

    // Context: Trending rail fails with HTTP 401 while Popular Movies loads successfully.
    // Expected result: Renders isolated GlassInlineErrorCardWidget with Open Settings CTA for Trending without blocking Popular Movies.
    testWidgets(
      'build_singleRailFailsWith401_isolatesErrorCardWhileSiblingRenders',
      (WidgetTester tester) async {
        int openIntegrationsCalls = 0;
        final StubSeerrCatalogueService service = StubSeerrCatalogueService(
          onGetTrending: (GetSeerrTrendingRequest request) async =>
              CollectionResult<SeerrCatalogueItem>.failure(
                actionType: request.actionType,
                status: ResultStatus.unauthorized,
                error: const OpenfinError(
                  code: OpenfinErrorCodes.seerrSessionExpired,
                  localizationKey:
                      OpenfinErrorLocalizationKeys.seerrSessionExpired,
                  technicalMessage: '401 Unauthorized',
                ),
              ),
          onDiscoverMedia: (DiscoverSeerrCatalogueRequest request) async =>
              CollectionResult<SeerrCatalogueItem>.success(
                actionType: request.actionType,
                items: request.mediaType == SeerrMediaType.movie
                    ? <SeerrCatalogueItem>[duneMovie]
                    : const <SeerrCatalogueItem>[],
                totalCount: request.mediaType == SeerrMediaType.movie ? 1 : 0,
                page: 1,
                pageSize: 20,
              ),
        );

        await tester.pumpWidget(
          buildHarness(
            catalogueService: service,
            onOpenIntegrations: () => openIntegrationsCalls++,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const ValueKey<String>('catalogue_for_you_rail_error_trending'),
          ),
          findsOneWidget,
        );
        expect(find.text('Open Settings'), findsOneWidget);
        expect(find.text('Popular Movies'), findsOneWidget);

        await tester.tap(find.text('Open Settings'));
        await tester.pump();
        expect(openIntegrationsCalls, 1);
      },
    );
  });
}

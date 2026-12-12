import 'package:feature_catalogue/feature_catalogue.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../support/stub_seerr_catalogue_service.dart';
import '../../support/stub_seerr_media_detail_service.dart';

void main() {
  group('CatalogueModulePageTest', () {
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
      String? overview,
    }) {
      return SeerrCatalogueItem(
        tmdbId: id,
        mediaType: mediaType,
        title: title,
        overview: overview,
        voteAverage: 8.4,
        releaseYear: 2024,
        availabilityStatus: SeerrMediaAvailabilityStatus.available,
      );
    }

    ThemeData buildDarkTheme() {
      return OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );
    }

    Widget buildTestHarness({
      required StubSeerrCatalogueService stubService,
      StubSeerrMediaDetailService? detailService,
      CatalogueSeerrSessionState session = configuredSession,
      CatalogueFeatureFlagsState flags = CatalogueFeatureFlagsState.allEnabled,
      List<GlassSlotEntry> detailSlotEntries = const <GlassSlotEntry>[],
      VoidCallback? onOpenIntegrations,
      VoidCallback? onOpenModulesSettings,
      ProviderContainer? parentContainer,
    }) {
      final Widget app = MaterialApp(
        theme: buildDarkTheme(),
        locale: const Locale('en'),
        localizationsDelegates:
            FeatureCatalogueLocalizations.localizationsDelegates,
        supportedLocales: FeatureCatalogueLocalizations.supportedLocales,
        home: Scaffold(
          body: CatalogueModulePage(
            onOpenIntegrations: onOpenIntegrations ?? () {},
            onOpenModulesSettings: onOpenModulesSettings ?? () {},
          ),
        ),
      );

      if (parentContainer != null) {
        return UncontrolledProviderScope(
          container: parentContainer,
          child: app,
        );
      }

      return ProviderScope(
        overrides: [
          seerrCatalogueServiceProvider.overrideWithValue(stubService),
          seerrMediaDetailServiceProvider.overrideWithValue(
            detailService ?? StubSeerrMediaDetailService(),
          ),
          catalogueSeerrSessionProvider.overrideWithValue(session),
          catalogueFeatureFlagsProvider.overrideWithValue(flags),
          if (detailSlotEntries.isNotEmpty)
            catalogueSlotEntriesProvider(
              UiSlotIds.catalogueDetail,
            ).overrideWithValue(detailSlotEntries),
        ],
        child: app,
      );
    }

    // Context: Seerr is connected and reachable; user opens Catalogue and switches to Series and For You tabs.
    // Expected result: Renders the Movies poster grid by default, then loads Series and Trending feeds on tab selection.
    testWidgets('build_connectedSeerr_rendersMoviesGridAndSwitchesTabs', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(900, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final StubSeerrCatalogueService stubService = StubSeerrCatalogueService(
        onDiscoverMedia: (DiscoverSeerrCatalogueRequest request) async {
          return CollectionResult<SeerrCatalogueItem>.success(
            actionType: request.actionType,
            items: <SeerrCatalogueItem>[
              buildItem(
                id: request.mediaType == SeerrMediaType.movie ? 1 : 2,
                title: request.mediaType == SeerrMediaType.movie
                    ? 'Blade Runner 2049'
                    : 'Andor',
                mediaType: request.mediaType,
              ),
            ],
            totalCount: 1,
            page: 1,
          );
        },
        onGetTrending: (GetSeerrTrendingRequest request) async {
          return CollectionResult<SeerrCatalogueItem>.success(
            actionType: request.actionType,
            items: <SeerrCatalogueItem>[
              buildItem(id: 3, title: 'Trending Sci-Fi'),
            ],
            totalCount: 1,
            page: 1,
          );
        },
      );

      await tester.pumpWidget(buildTestHarness(stubService: stubService));
      await tester.pumpAndSettle();

      expect(find.text('Blade Runner 2049'), findsOneWidget);
      expect(find.text('Movies'), findsOneWidget);
      expect(find.text('Series'), findsNothing);
      expect(find.text('For You'), findsNothing);

      await tester.tap(
        find.byKey(const ValueKey<String>('catalogue_tab_series')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Andor'), findsOneWidget);
      expect(find.text('Series'), findsOneWidget);
      expect(find.text('Movies'), findsNothing);
      expect(find.text('For You'), findsNothing);

      await tester.tap(
        find.byKey(const ValueKey<String>('catalogue_tab_for_you')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Trending Sci-Fi'), findsOneWidget);
      expect(find.text('For You'), findsOneWidget);
      expect(find.text('Movies'), findsNothing);
      expect(find.text('Series'), findsNothing);
      expect(stubService.trendingRequests.length, 1);
    });

    // Context: Seerr has not been configured yet.
    // Expected result: Displays the Seerr setup recovery panel without making any Seerr network calls and deep-links to Integrations on tap.
    testWidgets('build_unconfiguredSeerr_rendersSetupRecoveryPanel', (
      WidgetTester tester,
    ) async {
      final StubSeerrCatalogueService stubService = StubSeerrCatalogueService();
      int integrationsOpenedCount = 0;

      await tester.pumpWidget(
        buildTestHarness(
          stubService: stubService,
          session: CatalogueSeerrSessionState.unconfigured,
          onOpenIntegrations: () {
            integrationsOpenedCount += 1;
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Seerr is not configured'), findsOneWidget);
      expect(stubService.discoverRequests, isEmpty);
      expect(stubService.genreRequests, isEmpty);

      await tester.tap(find.text('Open Integrations'));
      await tester.pump();
      expect(integrationsOpenedCount, 1);
    });

    // Context: Catalogue starts with section.catalogue.filters enabled, then the flag is toggled OFF live.
    // Expected result: Filter button is initially visible and disappears immediately when the flag switches OFF.
    testWidgets('build_filtersFlagDisabledLive_hidesFilterButton', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(900, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final StubSeerrCatalogueService stubService = StubSeerrCatalogueService();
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

      await tester.pumpWidget(
        buildTestHarness(stubService: stubService, parentContainer: container),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('catalogue_filter_button')),
        findsOneWidget,
      );

      container.updateOverrides([
        seerrCatalogueServiceProvider.overrideWithValue(stubService),
        catalogueSeerrSessionProvider.overrideWithValue(configuredSession),
        catalogueFeatureFlagsProvider.overrideWithValue(
          const CatalogueFeatureFlagsState(isFiltersEnabled: false),
        ),
      ]);
      container.invalidate(catalogueFeatureFlagsProvider);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('catalogue_filter_button')),
        findsNothing,
      );
    });

    // Context: section.catalogue.trending is disabled live while the user views the For You tab.
    // Expected result: Displays the localized empty For You hub notice and triggers zero getTrending network calls.
    testWidgets(
      'build_trendingFlagDisabledLive_showsEmptyForYouHubWithoutTrendingCall',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(900, 700);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final StubSeerrCatalogueService stubService =
            StubSeerrCatalogueService();
        int modulesSettingsOpened = 0;

        await tester.pumpWidget(
          buildTestHarness(
            stubService: stubService,
            flags: const CatalogueFeatureFlagsState(
              isTrendingEnabled: false,
              isRecommendationsEnabled: false,
              isWatchlistEnabled: false,
              isRecentRequestsEnabled: false,
              isPopularMoviesEnabled: false,
              isPopularSeriesEnabled: false,
              isUpcomingMoviesEnabled: false,
              isUpcomingSeriesEnabled: false,
            ),
            onOpenModulesSettings: () {
              modulesSettingsOpened += 1;
            },
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('catalogue_tab_for_you')),
        );
        await tester.pumpAndSettle();

        expect(find.text('No For You sections enabled'), findsOneWidget);
        expect(stubService.trendingRequests, isEmpty);

        await tester.tap(find.text('Open Modules Settings'));
        await tester.pump();
        expect(modulesSettingsOpened, 1);
      },
    );

    // Context: User taps a poster card in portrait (390x844) and in landscape (1100x760).
    // Expected result: Portrait opens the dismissible Glass Detail popup; landscape opens the 38/62 split Detail pane with temporary preview metadata.
    testWidgets('build_itemTappedPortraitAndLandscape_opensDetailPreviewSlot', (
      WidgetTester tester,
    ) async {
      final StubSeerrCatalogueService stubService = StubSeerrCatalogueService(
        onDiscoverMedia: (DiscoverSeerrCatalogueRequest request) async {
          return CollectionResult<SeerrCatalogueItem>.success(
            actionType: request.actionType,
            items: <SeerrCatalogueItem>[
              buildItem(
                id: 77,
                title: 'Arrival',
                overview:
                    'A linguist works to communicate with extraterrestrials.',
              ),
            ],
            totalCount: 1,
            page: 1,
          );
        },
      );

      // 1. Portrait viewport -> dismissible Glass Popup
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildTestHarness(stubService: stubService));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Arrival'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('expandable_compact_detail_popup')),
        findsOneWidget,
      );
      expect(
        find.text('A linguist works to communicate with extraterrestrials.'),
        findsOneWidget,
      );
      final GlassDetailPaneHeaderWidget compactHeader = tester
          .widget<GlassDetailPaneHeaderWidget>(
            find.byType(GlassDetailPaneHeaderWidget),
          );
      expect(compactHeader.title, isNull);
      expect(find.byTooltip('Close detail'), findsOneWidget);

      // 2. Resize to landscape -> transitions to split Master-Detail pane
      tester.view.physicalSize = const Size(1100, 760);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('expandable_split_detail_pane')),
        findsOneWidget,
      );
      expect(
        find.text('A linguist works to communicate with extraterrestrials.'),
        findsOneWidget,
      );
      final GlassDetailPaneHeaderWidget splitHeader = tester
          .widget<GlassDetailPaneHeaderWidget>(
            find.byType(GlassDetailPaneHeaderWidget),
          );
      expect(splitHeader.title, isNull);

      // Close button remains interactive and dismisses the split Detail pane.
      await tester.tap(find.byTooltip('Close detail'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('expandable_split_detail_pane')),
        findsNothing,
      );
    });

    // Context: An injected catalogue.detail slot entry throws an exception during build.
    // Expected result: ModuleErrorBoundaryWidget isolates the failure and renders the error fallback without crashing the Catalogue grid.
    testWidgets('build_detailSlotThrows_isolatedByModuleErrorBoundary', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1100, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final StubSeerrCatalogueService stubService = StubSeerrCatalogueService(
        onDiscoverMedia: (DiscoverSeerrCatalogueRequest request) async {
          return CollectionResult<SeerrCatalogueItem>.success(
            actionType: request.actionType,
            items: <SeerrCatalogueItem>[
              buildItem(id: 500, title: 'Crash Test Movie'),
            ],
            totalCount: 1,
            page: 1,
          );
        },
      );

      await tester.pumpWidget(
        buildTestHarness(
          stubService: stubService,
          detailSlotEntries: <GlassSlotEntry>[
            GlassSlotEntry(
              id: 'broken.detail.section',
              title: 'Broken Detail',
              priority: 0,
              builder: (BuildContext context) {
                throw StateError('Simulated detail slot crash');
              },
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Crash Test Movie'));
      await tester.pumpAndSettle();

      // Acknowledge the expected error reported by ModuleErrorBoundaryWidget.
      expect(tester.takeException(), isA<StateError>());

      // Master grid remains mounted and intact alongside the isolated fallback.
      expect(find.text('Crash Test Movie'), findsWidgets);
      expect(find.text('Unable to load catalogue'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });

    // Context: Catalogue opens with the merged single-row top control bar.
    // Expected result: Search input is collapsed initially, expands full-width when tapping the circular Search button, and collapses cleanly when tapped again.
    testWidgets(
      'build_mergedTopBar_togglesFullWidthSearchFieldOnCircularButtonTap',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(900, 700);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final StubSeerrCatalogueService stubService =
            StubSeerrCatalogueService();

        await tester.pumpWidget(buildTestHarness(stubService: stubService));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('catalogue_search_toggle_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('catalogue_filter_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('catalogue_search_field')),
          findsNothing,
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('catalogue_search_toggle_button')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('catalogue_search_field')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('catalogue_search_toggle_button')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('catalogue_search_field')),
          findsNothing,
        );
      },
    );

    // Context: Landscape viewport (1200x760) on Catalogue -> For You covering both ClassicPosterRailCarouselWidget and SpotlightBackdropCarouselWidget, followed by switching to Movies grid.
    // Expected result: Tapping a For You card opens expandable_compact_detail_popup (never split pane) while preserving vertical scroll offset; switching to Movies grid still opens the 38/62 split pane on landscape.
    testWidgets(
      'forYouTab_selectCardOnLandscape_opensCenteredPopupAndPreservesScroll',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 760);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final StubSeerrCatalogueService stubService = StubSeerrCatalogueService(
          onDiscoverMedia: (DiscoverSeerrCatalogueRequest request) async {
            final bool isMovie = request.mediaType == SeerrMediaType.movie;
            return CollectionResult<SeerrCatalogueItem>.success(
              actionType: request.actionType,
              items: <SeerrCatalogueItem>[
                buildItem(
                  id: isMovie ? 101 : 201,
                  title: isMovie ? 'Popular Movie Alpha' : 'Popular Series One',
                  mediaType: request.mediaType,
                ),
              ],
              totalCount: 1,
              page: 1,
            );
          },
          onGetTrending: (GetSeerrTrendingRequest request) async {
            return CollectionResult<SeerrCatalogueItem>.success(
              actionType: request.actionType,
              items: <SeerrCatalogueItem>[
                buildItem(id: 301, title: 'Trending Hero Film'),
              ],
              totalCount: 1,
              page: 1,
            );
          },
          onGetUpcomingMedia: (GetSeerrUpcomingMediaRequest request) async {
            final bool isMovie = request.mediaType == SeerrMediaType.movie;
            return CollectionResult<SeerrCatalogueItem>.success(
              actionType: request.actionType,
              items: <SeerrCatalogueItem>[
                buildItem(
                  id: isMovie ? 401 : 501,
                  title: isMovie
                      ? 'Upcoming Movie Odyssey'
                      : 'Upcoming Series Nova',
                  mediaType: request.mediaType,
                ),
              ],
              totalCount: 1,
              page: 1,
            );
          },
        );

        final ComponentRegistry catalog =
            DefaultComponentCatalog.buildRegistry();
        final ComponentVariantDescriptor classicVariant = catalog
            .defaultVariantForSlot(ComponentSlotIds.mediaCarousel);
        final ComponentVariantDescriptor spotlightVariant = catalog
            .variantsForSlot(ComponentSlotIds.mediaCarousel)
            .firstWhere(
              (ComponentVariantDescriptor variant) =>
                  variant.variantId ==
                  ComponentVariantIds.carouselSpotlightBackdrop,
            );

        final ProviderContainer container = ProviderContainer(
          overrides: [
            seerrCatalogueServiceProvider.overrideWithValue(stubService),
            seerrMediaDetailServiceProvider.overrideWithValue(
              StubSeerrMediaDetailService(),
            ),
            catalogueSeerrSessionProvider.overrideWithValue(configuredSession),
            catalogueFeatureFlagsProvider.overrideWithValue(
              CatalogueFeatureFlagsState.allEnabled,
            ),
            catalogueActiveCarouselVariantProvider.overrideWithValue(
              classicVariant,
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          buildTestHarness(
            stubService: stubService,
            parentContainer: container,
          ),
        );
        await tester.pumpAndSettle();

        // Switch to For You tab.
        await tester.tap(
          find.byKey(const ValueKey<String>('catalogue_tab_for_you')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ClassicPosterRailCarouselWidget), findsWidgets);

        // Scroll the For You hub vertically and record exact scroll offset.
        final Finder hubScrollFinder = find.byKey(
          const PageStorageKey<String>('catalogue_for_you_hub_scroll'),
        );
        await tester.drag(hubScrollFinder, const Offset(0, -240));
        await tester.pumpAndSettle();

        final ScrollableState hubScrollable = tester.state<ScrollableState>(
          find
              .descendant(
                of: hubScrollFinder,
                matching: find.byType(Scrollable),
              )
              .first,
        );
        final double scrolledOffset = hubScrollable.position.pixels;
        expect(scrolledOffset, greaterThan(0));

        // 1. Tap a card in ClassicPosterRailCarouselWidget -> opens centered popup.
        await tester.tap(find.text('Popular Movie Alpha').first);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('expandable_compact_detail_popup')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('expandable_split_detail_pane')),
          findsNothing,
        );
        expect(hubScrollable.position.pixels, closeTo(scrolledOffset, 1.0));

        // Close popup.
        await tester.tap(find.byTooltip('Close detail'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('expandable_compact_detail_popup')),
          findsNothing,
        );
        expect(hubScrollable.position.pixels, closeTo(scrolledOffset, 1.0));

        // 2. Switch carousel variant to SpotlightBackdropCarouselWidget -> tapping card also opens centered popup.
        container.updateOverrides([
          seerrCatalogueServiceProvider.overrideWithValue(stubService),
          seerrMediaDetailServiceProvider.overrideWithValue(
            StubSeerrMediaDetailService(),
          ),
          catalogueSeerrSessionProvider.overrideWithValue(configuredSession),
          catalogueFeatureFlagsProvider.overrideWithValue(
            CatalogueFeatureFlagsState.allEnabled,
          ),
          catalogueActiveCarouselVariantProvider.overrideWithValue(
            spotlightVariant,
          ),
        ]);
        container.invalidate(catalogueActiveCarouselVariantProvider);
        await tester.pumpAndSettle();

        expect(find.byType(SpotlightBackdropCarouselWidget), findsWidgets);

        final double spotlightScrolledOffset = hubScrollable.position.pixels;
        await tester.tap(find.text('Popular Movie Alpha').first);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('expandable_compact_detail_popup')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('expandable_split_detail_pane')),
          findsNothing,
        );
        expect(
          hubScrollable.position.pixels,
          closeTo(spotlightScrolledOffset, 1.0),
        );

        await tester.tap(find.byTooltip('Close detail'));
        await tester.pumpAndSettle();

        // 3. Switch to Movies grid -> tapping a card opens the 38/62 split pane on landscape.
        await tester.tap(
          find.byKey(const ValueKey<String>('catalogue_tab_movies')),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Popular Movie Alpha').first);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('expandable_split_detail_pane')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('expandable_compact_detail_popup')),
          findsNothing,
        );
      },
    );
  });
}

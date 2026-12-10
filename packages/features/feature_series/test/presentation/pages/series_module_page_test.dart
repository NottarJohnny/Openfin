import 'package:feature_series/feature_series.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../support/stub_jellyfin_series_service.dart';

void main() {
  group('SeriesModulePageTest', () {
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
      int? endYear,
      JellyfinSeriesStatus status = JellyfinSeriesStatus.continuing,
      double? communityRating = 8.7,
      String? overview,
      bool isPlayed = false,
      int unplayedEpisodeCount = 0,
    }) {
      return JellyfinSeriesItem(
        id: id,
        title: title,
        premiereYear: premiereYear,
        endYear: endYear,
        status: status,
        communityRating: communityRating,
        overview: overview ?? 'Overview for $title.',
        genres: const <String>['Sci-Fi', 'Drama'],
        isPlayed: isPlayed,
        unplayedEpisodeCount: unplayedEpisodeCount,
      );
    }

    ThemeData buildTheme({bool reducedTransparency = false}) {
      return OpenfinThemeBuilder.buildThemeData(
        configuration: OpenfinThemeConfiguration(
          reducedTransparency: reducedTransparency,
        ),
        brightness: Brightness.dark,
      );
    }

    Widget buildTestHarness({
      required StubJellyfinSeriesService stubService,
      SeriesJellyfinSessionState session = configuredSession,
      ({bool isModuleEnabled, bool isFiltersEnabled}) flags = (
        isModuleEnabled: true,
        isFiltersEnabled: true,
      ),
      List<GlassSlotEntry> detailSlotEntries = const <GlassSlotEntry>[],
      Locale locale = const Locale('en'),
      bool reducedTransparency = false,
      VoidCallback? onOpenIntegrations,
      ProviderContainer? parentContainer,
    }) {
      final Widget app = MaterialApp(
        theme: buildTheme(reducedTransparency: reducedTransparency),
        locale: locale,
        localizationsDelegates:
            FeatureSeriesLocalizations.localizationsDelegates,
        supportedLocales: FeatureSeriesLocalizations.supportedLocales,
        home: Scaffold(
          body: SeriesModulePage(
            onOpenIntegrations: onOpenIntegrations ?? () {},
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
          jellyfinSeriesServiceProvider.overrideWithValue(stubService),
          seriesJellyfinSessionProvider.overrideWithValue(session),
          seriesFeatureFlagsProvider.overrideWithValue(flags),
          if (detailSlotEntries.isNotEmpty)
            seriesSlotEntriesProvider(
              UiSlotIds.seriesDetail,
            ).overrideWithValue(detailSlotEntries),
        ],
        child: app,
      );
    }

    // Context: Jellyfin server is not configured (SeriesJellyfinSessionState.unconfigured).
    // Expected result: Renders SeriesConnectionRecoveryWidget with Open Integrations CTA that invokes onOpenIntegrations and fires zero API calls.
    testWidgets(
      'build_unconfiguredJellyfin_rendersRecoveryPanelWithIntegrationsCta',
      (WidgetTester tester) async {
        bool openedIntegrations = false;
        final StubJellyfinSeriesService stubService =
            StubJellyfinSeriesService();

        await tester.pumpWidget(
          buildTestHarness(
            stubService: stubService,
            session: SeriesJellyfinSessionState.unconfigured,
            onOpenIntegrations: () {
              openedIntegrations = true;
            },
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Connect Jellyfin to Browse Series'), findsOneWidget);
        expect(find.text('Open Integrations'), findsOneWidget);
        expect(stubService.seriesRequests, isEmpty);

        await tester.tap(find.text('Open Integrations'));
        await tester.pump();
        expect(openedIntegrations, isTrue);
      },
    );

    // Context: Authenticated user has 2+ Jellyfin TV series libraries.
    // Expected result: Renders the horizontally scrollable library pill selector starting with 'All' followed by each TV library pill.
    testWidgets(
      'build_multipleLibraries_rendersScrollablePillSelectorStartingWithAll',
      (WidgetTester tester) async {
        final StubJellyfinSeriesService stubService = StubJellyfinSeriesService(
          onGetSeriesLibraries:
              (GetJellyfinSeriesLibrariesRequest request) async {
                return CollectionResult<JellyfinSeriesLibrary>.success(
                  actionType: request.actionType,
                  items: const <JellyfinSeriesLibrary>[
                    JellyfinSeriesLibrary(id: 'lib-tv', name: 'TV Shows'),
                    JellyfinSeriesLibrary(
                      id: 'lib-anime',
                      name: 'Anime Series',
                    ),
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
              totalCount: 1,
              page: 1,
            );
          },
        );

        await tester.pumpWidget(buildTestHarness(stubService: stubService));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('series_library_pill_selector')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('series_library_pill_all')),
          findsOneWidget,
        );
        expect(find.text('All'), findsOneWidget);
        expect(find.text('TV Shows'), findsOneWidget);
        expect(find.text('Anime Series'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('series_single_library_header')),
          findsNothing,
        );
      },
    );

    // Context: Authenticated user has only a single Jellyfin TV series library.
    // Expected result: Renders a discrete header with the library name instead of the scrollable library pill selector.
    testWidgets(
      'build_singleLibrary_rendersDiscreteHeaderInsteadOfPillSelector',
      (WidgetTester tester) async {
        final StubJellyfinSeriesService stubService = StubJellyfinSeriesService(
          onGetSeriesLibraries:
              (GetJellyfinSeriesLibrariesRequest request) async {
                return CollectionResult<JellyfinSeriesLibrary>.success(
                  actionType: request.actionType,
                  items: const <JellyfinSeriesLibrary>[
                    JellyfinSeriesLibrary(id: 'lib-main', name: 'Series Vault'),
                  ],
                  totalCount: 1,
                );
              },
          onGetSeries: (GetJellyfinSeriesRequest request) async {
            return CollectionResult<JellyfinSeriesItem>.success(
              actionType: request.actionType,
              items: <JellyfinSeriesItem>[
                buildSeries(id: 's-1', title: 'Andor'),
              ],
              totalCount: 1,
              page: 1,
            );
          },
        );

        await tester.pumpWidget(buildTestHarness(stubService: stubService));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('series_single_library_header')),
          findsOneWidget,
        );
        expect(find.text('Series Vault'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('series_library_pill_selector')),
          findsNothing,
        );
      },
    );

    // Context: Series grid renders a fully watched series alongside an unplayed series with 12 unplayed episodes.
    // Expected result: Displays 'Watched' badge on the played card, compact '12' badge with '12 unplayed episodes' semantics on the unplayed card, and zero GlassProgressBarWidget anywhere.
    testWidgets(
      'build_seriesPosterCards_rendersWatchedAndUnplayedCountBadgesWithZeroProgressBar',
      (WidgetTester tester) async {
        final StubJellyfinSeriesService stubService = StubJellyfinSeriesService(
          onGetSeries: (GetJellyfinSeriesRequest request) async {
            return CollectionResult<JellyfinSeriesItem>.success(
              actionType: request.actionType,
              items: <JellyfinSeriesItem>[
                buildSeries(
                  id: 's-watched',
                  title: 'Better Call Saul',
                  premiereYear: 2015,
                  endYear: 2022,
                  status: JellyfinSeriesStatus.ended,
                  isPlayed: true,
                ),
                buildSeries(
                  id: 's-unplayed',
                  title: 'Severance',
                  unplayedEpisodeCount: 12,
                ),
              ],
              totalCount: 2,
              page: 1,
            );
          },
        );

        final SemanticsHandle semanticsHandle = tester.ensureSemantics();
        try {
          await tester.pumpWidget(buildTestHarness(stubService: stubService));
          await tester.pumpAndSettle();

          expect(find.text('Watched'), findsOneWidget);
          expect(find.text('12'), findsOneWidget);
          expect(
            find.bySemanticsLabel(RegExp('12 unplayed episodes')),
            findsOneWidget,
          );
          expect(find.byType(GlassProgressBarWidget), findsNothing);
        } finally {
          semanticsHandle.dispose();
        }
      },
    );

    // Context: Initial Jellyfin series fetch fails with an offline server error, then succeeds on Retry.
    // Expected result: Renders offline error card with Retry action, and tapping Retry reloads and displays the series grid.
    testWidgets('build_offlineInitialLoad_rendersOfflineCardWithRetry', (
      WidgetTester tester,
    ) async {
      bool shouldFail = true;
      final StubJellyfinSeriesService stubService = StubJellyfinSeriesService(
        onGetSeries: (GetJellyfinSeriesRequest request) async {
          if (shouldFail) {
            return CollectionResult<JellyfinSeriesItem>.failure(
              actionType: request.actionType,
              status: ResultStatus.offline,
              error: const OpenfinError(
                code: OpenfinErrorCodes.jellyfinServerUnreachable,
                localizationKey:
                    OpenfinErrorLocalizationKeys.jellyfinServerUnreachable,
                technicalMessage: 'Server unreachable.',
              ),
            );
          }
          return CollectionResult<JellyfinSeriesItem>.success(
            actionType: request.actionType,
            items: <JellyfinSeriesItem>[
              buildSeries(id: 's-recovered', title: 'Silo'),
            ],
            totalCount: 1,
            page: 1,
          );
        },
      );

      await tester.pumpWidget(buildTestHarness(stubService: stubService));
      await tester.pumpAndSettle();

      expect(find.text('Unable to Load Series'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      shouldFail = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.text('Silo'), findsOneWidget);
    });

    // Context: Initial Jellyfin series fetch fails with HTTP 401 unauthorized (expired session).
    // Expected result: Renders the session-expired prompt with Re-authenticate Jellyfin CTA wired to onOpenIntegrations.
    testWidgets('build_authExpired401_rendersSessionExpiredPrompt', (
      WidgetTester tester,
    ) async {
      bool openedIntegrations = false;
      final StubJellyfinSeriesService stubService = StubJellyfinSeriesService(
        onGetSeries: (GetJellyfinSeriesRequest request) async {
          return CollectionResult<JellyfinSeriesItem>.failure(
            actionType: request.actionType,
            status: ResultStatus.unauthorized,
            error: const OpenfinError(
              code: OpenfinErrorCodes.jellyfinSessionExpired,
              localizationKey:
                  OpenfinErrorLocalizationKeys.jellyfinSessionExpired,
              technicalMessage: 'HTTP 401 Unauthorized',
            ),
          );
        },
      );

      await tester.pumpWidget(
        buildTestHarness(
          stubService: stubService,
          onOpenIntegrations: () {
            openedIntegrations = true;
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Jellyfin Session Expired'), findsOneWidget);
      expect(find.text('Re-authenticate Jellyfin'), findsOneWidget);

      await tester.tap(find.text('Re-authenticate Jellyfin'));
      await tester.pump();
      expect(openedIntegrations, isTrue);
    });

    // Context: Server returns 0 series with default filters (empty library) vs. 0 series when a filter is active (zero filter matches).
    // Expected result: Renders distinct empty-library ('No Series Found' + 'Refresh') and zero-matches ('No Matching Series' + 'Clear Filters') states.
    testWidgets(
      'build_emptyLibraryVsZeroFilterMatches_rendersDistinctEmptyStatesWithClearActions',
      (WidgetTester tester) async {
        final StubJellyfinSeriesService stubService = StubJellyfinSeriesService(
          onGetSeries: (GetJellyfinSeriesRequest request) async {
            return CollectionResult<JellyfinSeriesItem>.success(
              actionType: request.actionType,
              items: const <JellyfinSeriesItem>[],
              totalCount: 0,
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

        await tester.pumpWidget(
          buildTestHarness(
            stubService: stubService,
            parentContainer: container,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('No Series Found'), findsOneWidget);
        expect(find.text('Refresh'), findsOneWidget);

        // Apply a filter returning 0 matches.
        await container
            .read(seriesProvider.notifier)
            .applyFilters(
              const JellyfinSeriesFilterCriteria(favoritesOnly: true),
            );
        await tester.pumpAndSettle();

        expect(find.text('No Matching Series'), findsOneWidget);
        expect(find.text('Clear Filters'), findsOneWidget);

        await tester.tap(find.text('Clear Filters'));
        await tester.pumpAndSettle();

        expect(
          container.read(seriesProvider).filters,
          JellyfinSeriesFilterCriteria.defaults,
        );
        expect(find.text('No Series Found'), findsOneWidget);
      },
    );

    // Context: User scrolls down a compact portrait Series grid, taps a series to open the compact Glass Detail popup, and dismisses it.
    // Expected result: Opens the temporary Series preview in a modal popup and preserves the grid scroll offset upon dismissal.
    testWidgets(
      'selectSeries_compactViewport_opensGlassPopupWithSeriesPreviewAndPreservesScrollOnDismiss',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final List<JellyfinSeriesItem> seriesList =
            List<JellyfinSeriesItem>.generate(
              24,
              (int index) => buildSeries(
                id: 's-$index',
                title: 'Series Title $index',
                premiereYear: 2020,
                unplayedEpisodeCount: 4,
                overview: 'Synopsis for Series Title $index.',
              ),
            );
        final StubJellyfinSeriesService stubService = StubJellyfinSeriesService(
          onGetSeries: (GetJellyfinSeriesRequest request) async {
            return CollectionResult<JellyfinSeriesItem>.success(
              actionType: request.actionType,
              items: seriesList,
              totalCount: seriesList.length,
              page: 1,
            );
          },
        );

        await tester.pumpWidget(buildTestHarness(stubService: stubService));
        await tester.pumpAndSettle();

        final Finder scrollFinder = find.byKey(
          const ValueKey<String>('series_poster_grid_scroll'),
        );
        await tester.drag(scrollFinder, const Offset(0, -350));
        await tester.pumpAndSettle();

        final ScrollableState scrollableBefore = tester.state<ScrollableState>(
          find.descendant(of: scrollFinder, matching: find.byType(Scrollable)),
        );
        final double offsetBefore = scrollableBefore.position.pixels;
        expect(offsetBefore, greaterThan(0.0));

        await tester.tap(find.byType(FullBleedMediaPosterCardWidget).first);
        await tester.pumpAndSettle();

        // Compact viewport presents the Series preview in a modal popup.
        expect(
          find.byKey(const ValueKey<String>('expandable_compact_detail_popup')),
          findsOneWidget,
        );
        expect(find.text('Continuing'), findsOneWidget);
        expect(find.text('4 unplayed episodes'), findsOneWidget);
        expect(find.byTooltip('Close series preview'), findsOneWidget);

        await tester.tap(find.byTooltip('Close series preview'));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('expandable_compact_detail_popup')),
          findsNothing,
        );
        final ScrollableState scrollableAfter = tester.state<ScrollableState>(
          find.descendant(of: scrollFinder, matching: find.byType(Scrollable)),
        );
        expect(scrollableAfter.position.pixels, closeTo(offsetBefore, 1.0));
      },
    );

    // Context: User taps a series poster on a landscape / expanded viewport (1200x800), then taps Close.
    // Expected result: Opens the inline split Detail pane next to the grid (no modal dialog) with year range and status, and closes cleanly back to full-width browsing.
    testWidgets(
      'selectSeries_landscapeViewport_opensSplitDetailPaneAndClosesBackToFullWidth',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final StubJellyfinSeriesService stubService = StubJellyfinSeriesService(
          onGetSeries: (GetJellyfinSeriesRequest request) async {
            return CollectionResult<JellyfinSeriesItem>.success(
              actionType: request.actionType,
              items: <JellyfinSeriesItem>[
                buildSeries(
                  id: 's-1',
                  title: 'Better Call Saul',
                  premiereYear: 2015,
                  endYear: 2022,
                  status: JellyfinSeriesStatus.ended,
                  overview: 'The trials of criminal lawyer Jimmy McGill.',
                ),
              ],
              totalCount: 1,
              page: 1,
            );
          },
        );

        await tester.pumpWidget(buildTestHarness(stubService: stubService));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('series_poster_s-1')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(GlassModalDialogWidget), findsNothing);
        expect(find.text('2015–2022'), findsOneWidget);
        expect(find.text('Ended'), findsOneWidget);
        expect(
          find.text('The trials of criminal lawyer Jimmy McGill.'),
          findsOneWidget,
        );
        expect(find.byTooltip('Close series preview'), findsOneWidget);

        await tester.tap(find.byTooltip('Close series preview'));
        await tester.pumpAndSettle();

        expect(
          find.text('The trials of criminal lawyer Jimmy McGill.'),
          findsNothing,
        );
      },
    );

    // Context: User opens the Glass Filter Popup, and while it is open, section.series.filters is toggled OFF live.
    // Expected result: Immediately dismisses the open filter dialog and hides the Filter button from the Top Control Bar.
    testWidgets(
      'toggleSectionSeriesFiltersOff_liveWhileDialogOpen_dismissesDialogAndHidesButton',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(900, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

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

        await tester.pumpWidget(
          buildTestHarness(
            stubService: stubService,
            parentContainer: container,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('series_filter_button')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('series_filter_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Sort & Filter'), findsOneWidget);

        // Toggle section.series.filters OFF live while dialog is open.
        container.updateOverrides([
          jellyfinSeriesServiceProvider.overrideWithValue(stubService),
          seriesJellyfinSessionProvider.overrideWithValue(configuredSession),
          seriesFeatureFlagsProvider.overrideWithValue((
            isModuleEnabled: true,
            isFiltersEnabled: false,
          )),
        ]);
        await tester.pumpAndSettle();

        expect(find.text('Sort & Filter'), findsNothing);
        expect(
          find.byKey(const ValueKey<String>('series_filter_button')),
          findsNothing,
        );
      },
    );

    // Context: SeriesModulePage renders with French locale ('fr') and Reduced Transparency enabled, showing watched, singular unplayed, and plural unplayed series.
    // Expected result: Displays French localized copy ('Tout', 'Vue', singular '1 épisode non vu', plural '5 épisodes non vus') with zero BackdropFilter layers anywhere in the tree.
    testWidgets(
      'build_frenchLocaleAndReducedTransparency_rendersLocalizedCopyAndPluralsWithoutBlur',
      (WidgetTester tester) async {
        final StubJellyfinSeriesService stubService = StubJellyfinSeriesService(
          onGetSeriesLibraries:
              (GetJellyfinSeriesLibrariesRequest request) async {
                return CollectionResult<JellyfinSeriesLibrary>.success(
                  actionType: request.actionType,
                  items: const <JellyfinSeriesLibrary>[
                    JellyfinSeriesLibrary(id: 'lib-1', name: 'Séries TV'),
                    JellyfinSeriesLibrary(id: 'lib-2', name: 'Animation'),
                  ],
                  totalCount: 2,
                );
              },
          onGetSeries: (GetJellyfinSeriesRequest request) async {
            return CollectionResult<JellyfinSeriesItem>.success(
              actionType: request.actionType,
              items: <JellyfinSeriesItem>[
                buildSeries(
                  id: 's-fr-played',
                  title: 'Le Bureau des Légendes',
                  isPlayed: true,
                ),
                buildSeries(
                  id: 's-fr-one',
                  title: 'Lupin',
                  unplayedEpisodeCount: 1,
                ),
                buildSeries(
                  id: 's-fr-many',
                  title: 'Arcane',
                  unplayedEpisodeCount: 5,
                ),
              ],
              totalCount: 3,
              page: 1,
            );
          },
        );

        final SemanticsHandle semanticsHandle = tester.ensureSemantics();
        try {
          await tester.pumpWidget(
            buildTestHarness(
              stubService: stubService,
              locale: const Locale('fr'),
              reducedTransparency: true,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Tout'), findsOneWidget);
          expect(find.text('Vue'), findsOneWidget);
          expect(
            find.bySemanticsLabel(RegExp('1 épisode non vu')),
            findsOneWidget,
          );
          expect(
            find.bySemanticsLabel(RegExp('5 épisodes non vus')),
            findsOneWidget,
          );
          expect(find.byTooltip('Trier et filtrer les séries'), findsOneWidget);
          expect(find.byType(BackdropFilter), findsNothing);
        } finally {
          semanticsHandle.dispose();
        }
      },
    );

    // Context: An externally injected UiSlotIds.seriesDetail section throws a runtime exception during build.
    // Expected result: ModuleErrorBoundaryWidget isolates the crash with the error fallback while keeping the Series grid intact and interactive.
    testWidgets(
      'detailSlot_throwingInjectedSection_isolatedByModuleErrorBoundary',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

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

        final List<GlassSlotEntry> crashingEntries = <GlassSlotEntry>[
          GlassSlotEntry(
            id: 'section.series.crashing_detail',
            title: 'Crashing Detail Plugin',
            priority: 10,
            builder: (BuildContext context) {
              throw StateError('Simulated detail plugin crash');
            },
          ),
        ];

        final List<FlutterErrorDetails> reportedErrors =
            <FlutterErrorDetails>[];
        final void Function(FlutterErrorDetails)? previousOnError =
            FlutterError.onError;
        FlutterError.onError = reportedErrors.add;
        addTearDown(() {
          FlutterError.onError = previousOnError;
        });

        await tester.pumpWidget(
          buildTestHarness(
            stubService: stubService,
            detailSlotEntries: crashingEntries,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('series_poster_s-1')),
        );
        await tester.pumpAndSettle();

        // The throwing detail plugin is isolated by ModuleErrorBoundaryWidget
        // while the Series poster grid remains mounted and visible.
        expect(reportedErrors, isNotEmpty);
        expect(find.byType(ModuleErrorBoundaryWidget), findsOneWidget);
        expect(find.text('Unable to Load Series'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('series_poster_s-1')),
          findsOneWidget,
        );
      },
    );
  });
}

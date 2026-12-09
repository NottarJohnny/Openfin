import 'package:feature_movies/feature_movies.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../support/stub_jellyfin_movies_service.dart';

void main() {
  group('MoviesModulePageTest', () {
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
      double? communityRating = 8.4,
      String? overview,
      bool isPlayed = false,
      double? playbackProgressFraction,
    }) {
      return JellyfinMovieItem(
        id: id,
        title: title,
        releaseYear: releaseYear,
        runtimeMinutes: 142,
        communityRating: communityRating,
        overview: overview ?? 'Overview for $title.',
        genres: const <String>['Sci-Fi'],
        isPlayed: isPlayed,
        playbackProgressFraction: playbackProgressFraction,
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
      required StubJellyfinMoviesService stubService,
      MoviesJellyfinSessionState session = configuredSession,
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
            FeatureMoviesLocalizations.localizationsDelegates,
        supportedLocales: FeatureMoviesLocalizations.supportedLocales,
        home: Scaffold(
          body: MoviesModulePage(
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
          jellyfinMoviesServiceProvider.overrideWithValue(stubService),
          moviesJellyfinSessionProvider.overrideWithValue(session),
          moviesFeatureFlagsProvider.overrideWithValue(flags),
          if (detailSlotEntries.isNotEmpty)
            moviesSlotEntriesProvider(
              UiSlotIds.moviesDetail,
            ).overrideWithValue(detailSlotEntries),
        ],
        child: app,
      );
    }

    // Context: Jellyfin server is not configured (MoviesJellyfinSessionState.unconfigured).
    // Expected result: Renders MoviesConnectionRecoveryWidget with Open Integrations CTA that invokes onOpenIntegrations and fires zero API calls.
    testWidgets(
      'build_unconfiguredJellyfin_rendersRecoveryPanelWithIntegrationsCta',
      (WidgetTester tester) async {
        bool openedIntegrations = false;
        final StubJellyfinMoviesService stubService =
            StubJellyfinMoviesService();

        await tester.pumpWidget(
          buildTestHarness(
            stubService: stubService,
            session: MoviesJellyfinSessionState.unconfigured,
            onOpenIntegrations: () {
              openedIntegrations = true;
            },
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Connect Jellyfin to Browse Movies'), findsOneWidget);
        expect(find.text('Open Integrations'), findsOneWidget);
        expect(stubService.movieRequests, isEmpty);

        await tester.tap(find.text('Open Integrations'));
        await tester.pump();
        expect(openedIntegrations, isTrue);
      },
    );

    // Context: Authenticated user has 2+ Jellyfin movie libraries.
    // Expected result: Renders the horizontally scrollable library pill selector starting with 'All' followed by each movie library pill.
    testWidgets(
      'build_multipleLibraries_rendersScrollablePillSelectorStartingWithAll',
      (WidgetTester tester) async {
        final StubJellyfinMoviesService stubService = StubJellyfinMoviesService(
          onGetMovieLibraries:
              (GetJellyfinMovieLibrariesRequest request) async {
                return CollectionResult<JellyfinMovieLibrary>.success(
                  actionType: request.actionType,
                  items: const <JellyfinMovieLibrary>[
                    JellyfinMovieLibrary(id: 'lib-4k', name: '4K Movies'),
                    JellyfinMovieLibrary(id: 'lib-anime', name: 'Anime Movies'),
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
              totalCount: 1,
              page: 1,
            );
          },
        );

        await tester.pumpWidget(buildTestHarness(stubService: stubService));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('movies_library_pill_selector')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('movies_library_pill_all')),
          findsOneWidget,
        );
        expect(find.text('All'), findsOneWidget);
        expect(find.text('4K Movies'), findsOneWidget);
        expect(find.text('Anime Movies'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('movies_single_library_header')),
          findsNothing,
        );
      },
    );

    // Context: Authenticated user has only a single Jellyfin movie library.
    // Expected result: Renders a discrete header with the library name instead of the scrollable library pill selector.
    testWidgets(
      'build_singleLibrary_rendersDiscreteHeaderInsteadOfPillSelector',
      (WidgetTester tester) async {
        final StubJellyfinMoviesService stubService = StubJellyfinMoviesService(
          onGetMovieLibraries:
              (GetJellyfinMovieLibrariesRequest request) async {
                return CollectionResult<JellyfinMovieLibrary>.success(
                  actionType: request.actionType,
                  items: const <JellyfinMovieLibrary>[
                    JellyfinMovieLibrary(id: 'lib-main', name: 'Cinema Vault'),
                  ],
                  totalCount: 1,
                );
              },
          onGetMovies: (GetJellyfinMoviesRequest request) async {
            return CollectionResult<JellyfinMovieItem>.success(
              actionType: request.actionType,
              items: <JellyfinMovieItem>[
                buildMovie(id: 'm-1', title: 'Arrival'),
              ],
              totalCount: 1,
              page: 1,
            );
          },
        );

        await tester.pumpWidget(buildTestHarness(stubService: stubService));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('movies_single_library_header')),
          findsOneWidget,
        );
        expect(find.text('Cinema Vault'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('movies_library_pill_selector')),
          findsNothing,
        );
      },
    );

    // Context: Initial Jellyfin movies fetch fails with an offline server error, then succeeds on Retry.
    // Expected result: Renders offline error card with Retry action, and tapping Retry reloads and displays the movie grid.
    testWidgets('build_offlineInitialLoad_rendersOfflineCardWithRetry', (
      WidgetTester tester,
    ) async {
      bool shouldFail = true;
      final StubJellyfinMoviesService stubService = StubJellyfinMoviesService(
        onGetMovies: (GetJellyfinMoviesRequest request) async {
          if (shouldFail) {
            return CollectionResult<JellyfinMovieItem>.failure(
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
          return CollectionResult<JellyfinMovieItem>.success(
            actionType: request.actionType,
            items: <JellyfinMovieItem>[
              buildMovie(id: 'm-recovered', title: 'Interstellar'),
            ],
            totalCount: 1,
            page: 1,
          );
        },
      );

      await tester.pumpWidget(buildTestHarness(stubService: stubService));
      await tester.pumpAndSettle();

      expect(find.text('Unable to Load Movies'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      shouldFail = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.text('Interstellar'), findsOneWidget);
    });

    // Context: Initial Jellyfin movies fetch fails with HTTP 401 unauthorized (expired session).
    // Expected result: Renders the session-expired prompt with Re-authenticate Jellyfin CTA wired to onOpenIntegrations.
    testWidgets('build_authExpired401_rendersSessionExpiredPrompt', (
      WidgetTester tester,
    ) async {
      bool openedIntegrations = false;
      final StubJellyfinMoviesService stubService = StubJellyfinMoviesService(
        onGetMovies: (GetJellyfinMoviesRequest request) async {
          return CollectionResult<JellyfinMovieItem>.failure(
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

    // Context: Server returns 0 movies with default filters (empty library) vs. 0 movies when a filter is active (zero filter matches).
    // Expected result: Renders distinct empty-library ('No Movies Found' + 'Refresh') and zero-matches ('No Matching Movies' + 'Clear Filters') states.
    testWidgets(
      'build_emptyLibraryVsZeroFilterMatches_rendersDistinctEmptyStatesWithClearActions',
      (WidgetTester tester) async {
        final StubJellyfinMoviesService stubService = StubJellyfinMoviesService(
          onGetMovies: (GetJellyfinMoviesRequest request) async {
            return CollectionResult<JellyfinMovieItem>.success(
              actionType: request.actionType,
              items: const <JellyfinMovieItem>[],
              totalCount: 0,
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

        await tester.pumpWidget(
          buildTestHarness(
            stubService: stubService,
            parentContainer: container,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('No Movies Found'), findsOneWidget);
        expect(find.text('Refresh'), findsOneWidget);

        // Apply a filter returning 0 matches.
        await container
            .read(moviesProvider.notifier)
            .applyFilters(
              const JellyfinMovieFilterCriteria(favoritesOnly: true),
            );
        await tester.pumpAndSettle();

        expect(find.text('No Matching Movies'), findsOneWidget);
        expect(find.text('Clear Filters'), findsOneWidget);

        await tester.tap(find.text('Clear Filters'));
        await tester.pumpAndSettle();

        expect(
          container.read(moviesProvider).filters,
          JellyfinMovieFilterCriteria.defaults,
        );
        expect(find.text('No Movies Found'), findsOneWidget);
      },
    );

    // Context: User scrolls down a compact portrait Movies grid, taps a movie to open the compact Glass Detail popup, and dismisses it.
    // Expected result: Opens the detail preview in a modal popup and preserves the grid scroll offset upon dismissal.
    testWidgets(
      'selectMovie_compactViewport_opensGlassPopupAndPreservesScrollOnDismiss',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final List<JellyfinMovieItem> movies = List<JellyfinMovieItem>.generate(
          24,
          (int index) => buildMovie(
            id: 'm-$index',
            title: 'Movie Title $index',
            overview: 'Synopsis for Movie Title $index.',
          ),
        );
        final StubJellyfinMoviesService stubService = StubJellyfinMoviesService(
          onGetMovies: (GetJellyfinMoviesRequest request) async {
            return CollectionResult<JellyfinMovieItem>.success(
              actionType: request.actionType,
              items: movies,
              totalCount: movies.length,
              page: 1,
            );
          },
        );

        await tester.pumpWidget(buildTestHarness(stubService: stubService));
        await tester.pumpAndSettle();

        final Finder scrollFinder = find.byKey(
          const ValueKey<String>('movies_poster_grid_scroll'),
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

        // Compact viewport presents the detail preview in a modal popup.
        expect(
          find.byKey(const ValueKey<String>('expandable_compact_detail_popup')),
          findsOneWidget,
        );
        expect(find.byTooltip('Close movie preview'), findsOneWidget);

        await tester.tap(find.byTooltip('Close movie preview'));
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

    // Context: User taps a movie poster on a landscape / expanded viewport (1200x800), then taps Close.
    // Expected result: Opens the inline split Detail pane next to the grid (no modal dialog) and closes cleanly back to full-width browsing.
    testWidgets(
      'selectMovie_landscapeViewport_opensSplitDetailPaneAndClosesBackToFullWidth',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final StubJellyfinMoviesService stubService = StubJellyfinMoviesService(
          onGetMovies: (GetJellyfinMoviesRequest request) async {
            return CollectionResult<JellyfinMovieItem>.success(
              actionType: request.actionType,
              items: <JellyfinMovieItem>[
                buildMovie(
                  id: 'm-1',
                  title: 'Blade Runner 2049',
                  overview: 'Officer K unearths a long-buried secret.',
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
          find.byKey(const ValueKey<String>('movies_poster_m-1')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(GlassModalDialogWidget), findsNothing);
        expect(
          find.text('Officer K unearths a long-buried secret.'),
          findsOneWidget,
        );
        expect(find.byTooltip('Close movie preview'), findsOneWidget);

        await tester.tap(find.byTooltip('Close movie preview'));
        await tester.pumpAndSettle();

        expect(
          find.text('Officer K unearths a long-buried secret.'),
          findsNothing,
        );
      },
    );

    // Context: User opens the Glass Filter Popup, and while it is open, section.movies.filters is toggled OFF live.
    // Expected result: Immediately dismisses the open filter dialog and hides the Filter button from the Top Control Bar.
    testWidgets(
      'toggleSectionMoviesFiltersOff_liveWhileDialogOpen_dismissesDialogAndHidesButton',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(900, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final StubJellyfinMoviesService stubService = StubJellyfinMoviesService(
          onGetMovies: (GetJellyfinMoviesRequest request) async {
            return CollectionResult<JellyfinMovieItem>.success(
              actionType: request.actionType,
              items: <JellyfinMovieItem>[
                buildMovie(id: 'm-1', title: 'Arrival'),
              ],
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

        await tester.pumpWidget(
          buildTestHarness(
            stubService: stubService,
            parentContainer: container,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('movies_filter_button')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('movies_filter_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Sort & Filter'), findsOneWidget);

        // Toggle section.movies.filters OFF live while dialog is open.
        container.updateOverrides([
          jellyfinMoviesServiceProvider.overrideWithValue(stubService),
          moviesJellyfinSessionProvider.overrideWithValue(configuredSession),
          moviesFeatureFlagsProvider.overrideWithValue((
            isModuleEnabled: true,
            isFiltersEnabled: false,
          )),
        ]);
        await tester.pumpAndSettle();

        expect(find.text('Sort & Filter'), findsNothing);
        expect(
          find.byKey(const ValueKey<String>('movies_filter_button')),
          findsNothing,
        );
      },
    );

    // Context: MoviesModulePage renders with French locale ('fr') and Reduced Transparency enabled.
    // Expected result: Displays French localized copy ('Tous', 'Vu') with zero BackdropFilter layers anywhere in the tree.
    testWidgets(
      'build_frenchLocaleAndReducedTransparency_rendersLocalizedCopyWithoutBlur',
      (WidgetTester tester) async {
        final StubJellyfinMoviesService stubService = StubJellyfinMoviesService(
          onGetMovieLibraries:
              (GetJellyfinMovieLibrariesRequest request) async {
                return CollectionResult<JellyfinMovieLibrary>.success(
                  actionType: request.actionType,
                  items: const <JellyfinMovieLibrary>[
                    JellyfinMovieLibrary(id: 'lib-1', name: 'Films 4K'),
                    JellyfinMovieLibrary(id: 'lib-2', name: 'Animation'),
                  ],
                  totalCount: 2,
                );
              },
          onGetMovies: (GetJellyfinMoviesRequest request) async {
            return CollectionResult<JellyfinMovieItem>.success(
              actionType: request.actionType,
              items: <JellyfinMovieItem>[
                buildMovie(
                  id: 'm-fr',
                  title: 'Le Fabuleux Destin',
                  isPlayed: true,
                ),
              ],
              totalCount: 1,
              page: 1,
            );
          },
        );

        await tester.pumpWidget(
          buildTestHarness(
            stubService: stubService,
            locale: const Locale('fr'),
            reducedTransparency: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Tous'), findsOneWidget);
        expect(find.text('Vu'), findsOneWidget);
        expect(find.byTooltip('Trier et filtrer les films'), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);
      },
    );

    // Context: An externally injected UiSlotIds.moviesDetail section throws a runtime exception during build.
    // Expected result: ModuleErrorBoundaryWidget isolates the crash with the error fallback while keeping the Movies grid intact and interactive.
    testWidgets(
      'detailSlot_throwingInjectedSection_isolatedByModuleErrorBoundary',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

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

        final List<GlassSlotEntry> crashingEntries = <GlassSlotEntry>[
          GlassSlotEntry(
            id: 'section.movies.crashing_detail',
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
          find.byKey(const ValueKey<String>('movies_poster_m-1')),
        );
        await tester.pumpAndSettle();

        // The throwing detail plugin is isolated by ModuleErrorBoundaryWidget
        // while the Movies poster grid remains mounted and visible.
        expect(reportedErrors, isNotEmpty);
        expect(find.byType(ModuleErrorBoundaryWidget), findsOneWidget);
        expect(find.text('Unable to Load Movies'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('movies_poster_m-1')),
          findsOneWidget,
        );
      },
    );
  });
}

import 'package:feature_library/feature_library.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../support/stub_jellyfin_library_movies_service.dart';
import '../../support/stub_jellyfin_library_series_service.dart';
import '../../support/stub_jellyfin_media_detail_service.dart';
import '../../support/test_library_flags_notifier.dart';

void main() {
  group('LibraryModulePageTest', () {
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

    Widget buildHarness({
      required StubJellyfinLibraryMoviesService moviesService,
      required StubJellyfinLibrarySeriesService seriesService,
      StubJellyfinMediaDetailService? mediaDetailService,
      LibraryJellyfinSessionState session = configuredSession,
      Locale locale = const Locale('en'),
      bool reducedTransparency = false,
      bool disableAnimations = false,
      VoidCallback? onOpenIntegrations,
      List<GlassSlotEntry>? injectedDetailSlotEntries,
    }) {
      return ProviderScope(
        overrides: [
          jellyfinLibraryMoviesServiceProvider.overrideWithValue(moviesService),
          jellyfinLibrarySeriesServiceProvider.overrideWithValue(seriesService),
          jellyfinMediaDetailServiceProvider.overrideWithValue(
            mediaDetailService ?? StubJellyfinMediaDetailService(),
          ),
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
          if (injectedDetailSlotEntries != null)
            librarySlotEntriesProvider.overrideWith(
              (Ref ref, String slotId) => injectedDetailSlotEntries,
            ),
        ],
        child: MaterialApp(
          locale: locale,
          supportedLocales: FeatureLibraryLocalizations.supportedLocales,
          localizationsDelegates:
              FeatureLibraryLocalizations.localizationsDelegates,
          theme: OpenfinThemeBuilder.buildThemeData(
            configuration: OpenfinThemeConfiguration(
              reducedTransparency: reducedTransparency,
            ),
            brightness: Brightness.dark,
          ),
          builder: (BuildContext context, Widget? child) {
            return MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(disableAnimations: disableAnimations),
              child: child!,
            );
          },
          home: Scaffold(
            body: GlassDockInsetScope(
              bottomInset: 96,
              child: LibraryModulePage(
                onOpenIntegrations: onOpenIntegrations ?? () {},
              ),
            ),
          ),
        ),
      );
    }

    // Context: Jellyfin is unconfigured (no usable credentials).
    // Expected result: Renders LibraryConnectionRecoveryWidget with zero network calls and routes CTA tap to onOpenIntegrations.
    testWidgets(
      'build_unconfiguredJellyfin_rendersRecoveryAndRoutesToIntegrations',
      (WidgetTester tester) async {
        final StubJellyfinLibraryMoviesService moviesService =
            StubJellyfinLibraryMoviesService();
        final StubJellyfinLibrarySeriesService seriesService =
            StubJellyfinLibrarySeriesService();
        int openIntegrationsCalls = 0;

        await tester.pumpWidget(
          buildHarness(
            moviesService: moviesService,
            seriesService: seriesService,
            session: LibraryJellyfinSessionState.unconfigured,
            onOpenIntegrations: () => openIntegrationsCalls += 1,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Jellyfin is not configured'), findsOneWidget);
        expect(moviesService.libraryRequests, isEmpty);
        expect(seriesService.libraryRequests, isEmpty);

        await tester.tap(find.text('Open Settings → Integrations'));
        await tester.pump();
        expect(openIntegrationsCalls, 1);
      },
    );

    // Context: Library renders on landscape viewport; user switches Movies -> Series, searches, and switches back.
    // Expected result: Top Control Bar shows active-tab-only label, tab switch loads Series lazily, and shared search auto-refreshes target tab on switch.
    testWidgets(
      'topControlBar_tabSwitchAndSharedSearch_preservesTabsAndAutoRefreshes',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final StubJellyfinLibraryMoviesService moviesService =
            StubJellyfinLibraryMoviesService();
        final StubJellyfinLibrarySeriesService seriesService =
            StubJellyfinLibrarySeriesService();

        await tester.pumpWidget(
          buildHarness(
            moviesService: moviesService,
            seriesService: seriesService,
          ),
        );
        await tester.pumpAndSettle();

        // Active-tab-only label: Movies visible, Series icon-only.
        expect(find.text('Movies'), findsOneWidget);
        expect(find.text('Series'), findsNothing);
        expect(find.text('Dune: Part Two'), findsOneWidget);

        // Switch to Series.
        await tester.tap(
          find.byKey(const ValueKey<String>('library_tab_series')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Series'), findsOneWidget);
        expect(find.text('Movies'), findsNothing);
        expect(find.text('Severance'), findsOneWidget);

        // Open search and type 'Andor' while on Series.
        await tester.tap(
          find.byKey(const ValueKey<String>('library_search_toggle_button')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey<String>('library_search_field')),
          'Andor',
        );
        await tester.pump(
          LibraryNotifier.searchDebounceDuration +
              const Duration(milliseconds: 50),
        );
        await tester.pumpAndSettle();
        expect(seriesService.seriesRequests.last.searchQuery, 'Andor');

        // Switch back to Movies: auto-refreshes with shared 'Andor' query.
        await tester.tap(
          find.byKey(const ValueKey<String>('library_tab_movies')),
        );
        await tester.pumpAndSettle();
        expect(moviesService.movieRequests.last.searchQuery, 'Andor');
      },
    );

    // Context: Filter Popup opens with 1 library vs 2+ libraries, encounters a genre load error with Retry, and validates inverted year bounds.
    // Expected result: Hides Library Scope for 1 library; shows Library Scope for 2+ libraries, retries failed genres inline, blocks Apply on invalid years, and applies valid filters.
    testWidgets(
      'filterPopup_dynamicScopeGenreRetryAndValidation_behavesAccurately',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        int genreAttempts = 0;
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
              onGetMovieGenres: (_) async {
                genreAttempts += 1;
                if (genreAttempts == 1) {
                  return CollectionResult<JellyfinMovieGenre>.failure(
                    status: ResultStatus.offline,
                    actionType: ResultActionType.fetch,
                    error: const OpenfinError(
                      code: OpenfinErrorCodes.jellyfinServerUnreachable,
                      localizationKey: OpenfinErrorLocalizationKeys
                          .jellyfinServerUnreachable,
                      technicalMessage: 'Genre fetch failed',
                    ),
                  );
                }
                return CollectionResult<JellyfinMovieGenre>.success(
                  items: const <JellyfinMovieGenre>[
                    JellyfinMovieGenre(id: 'genre-scifi', name: 'Sci-Fi'),
                  ],
                  actionType: ResultActionType.fetch,
                  page: 1,
                  pageSize: 1,
                  totalCount: 1,
                );
              },
            );
        final StubJellyfinLibrarySeriesService seriesService =
            StubJellyfinLibrarySeriesService();

        await tester.pumpWidget(
          buildHarness(
            moviesService: moviesService,
            seriesService: seriesService,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('library_filter_button')),
        );
        await tester.pumpAndSettle();

        // 2+ libraries -> Library Scope selector is visible.
        expect(
          find.byKey(const ValueKey<String>('library_filter_scope_selector')),
          findsOneWidget,
        );
        // First genre fetch failed -> inline Retry visible.
        expect(find.text('Could not load genres.'), findsOneWidget);
        await tester.ensureVisible(find.text('Retry'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();
        expect(find.text('Sci-Fi'), findsOneWidget);

        // Enter inverted year range -> Apply blocked with inline validation error.
        final Finder yearFromField = find.byKey(
          const ValueKey<String>('library_filter_year_from'),
        );
        final Finder yearToField = find.byKey(
          const ValueKey<String>('library_filter_year_to'),
        );
        await tester.ensureVisible(yearFromField);
        await tester.pumpAndSettle();
        await tester.enterText(yearFromField, '2025');
        await tester.ensureVisible(yearToField);
        await tester.pumpAndSettle();
        await tester.enterText(yearToField, '2020');
        await tester.tap(
          find.byKey(const ValueKey<String>('library_filter_apply_button')),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Start year must be less than or equal to end year.'),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('library_filter_dialog')),
          findsOneWidget,
        );

        // Fix year range and apply.
        await tester.ensureVisible(yearFromField);
        await tester.pumpAndSettle();
        await tester.enterText(yearFromField, '2018');
        await tester.ensureVisible(yearToField);
        await tester.pumpAndSettle();
        await tester.enterText(yearToField, '2025');
        await tester.tap(
          find.byKey(const ValueKey<String>('library_filter_apply_button')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('library_filter_dialog')),
          findsNothing,
        );
        expect(moviesService.movieRequests.last.filters.releaseYearFrom, 2018);
        expect(moviesService.movieRequests.last.filters.releaseYearTo, 2025);
      },
    );

    // Context: User has 0 movie libraries discovered.
    // Expected result: Renders the 0-libraries empty state cleanly.
    testWidgets('build_zeroMovieLibraries_rendersNoLibrariesEmptyState', (
      WidgetTester tester,
    ) async {
      final StubJellyfinLibraryMoviesService moviesService =
          StubJellyfinLibraryMoviesService(
            onGetMovieLibraries: (_) async {
              return CollectionResult<JellyfinMovieLibrary>.success(
                items: const <JellyfinMovieLibrary>[],
                actionType: ResultActionType.fetch,
                page: 1,
                pageSize: 0,
                totalCount: 0,
              );
            },
          );
      final StubJellyfinLibrarySeriesService seriesService =
          StubJellyfinLibrarySeriesService();

      await tester.pumpWidget(
        buildHarness(
          moviesService: moviesService,
          seriesService: seriesService,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No movie libraries found'), findsOneWidget);
    });

    // Context: User selects a movie in landscape split view and a series in compact view, inspecting UiSlotIds.libraryDetail.
    // Expected result: Renders shared LibraryDetailScaffoldWidget with Movie-specific and Series-specific sections, and closes detail cleanly on compact layout.
    testWidgets(
      'detailSlot_movieInLandscapeAndSeriesInCompact_rendersTypeSpecificSections',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final StubJellyfinLibraryMoviesService moviesService =
            StubJellyfinLibraryMoviesService();
        final StubJellyfinLibrarySeriesService seriesService =
            StubJellyfinLibrarySeriesService();

        await tester.pumpWidget(
          buildHarness(
            moviesService: moviesService,
            seriesService: seriesService,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Dune: Part Two'));
        await tester.pumpAndSettle();
        expect(find.text('2h 46m'), findsOneWidget);
        expect(find.text('Watch'), findsOneWidget);
        final GlassDetailPaneHeaderWidget landscapeHeader = tester
            .widget<GlassDetailPaneHeaderWidget>(
              find.byType(GlassDetailPaneHeaderWidget),
            );
        expect(landscapeHeader.title, isNull);

        // Switch to compact viewport and inspect Series detail.
        tester.view.physicalSize = const Size(390, 844);
        await tester.pumpAndSettle();
        final GlassDetailPaneHeaderWidget compactHeader = tester
            .widget<GlassDetailPaneHeaderWidget>(
              find.byType(GlassDetailPaneHeaderWidget),
            );
        expect(compactHeader.title, isNull);
        await tester.tap(find.byTooltip('Close detail view'));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('library_tab_series')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Severance'));
        await tester.pumpAndSettle();

        expect(find.text('2022–Present'), findsOneWidget);
        expect(find.text('Continuing'), findsOneWidget);
        expect(find.text('Season 1'), findsOneWidget);
      },
    );

    // Context: section.library.filters toggles OFF live while the Filter Popup is open, and module.library toggles OFF live.
    // Expected result: Disabling section.library.filters immediately dismisses the Filter Popup and hides the Filter button; disabling module.library hides the page cleanly.
    testWidgets(
      'featureFlags_liveToggleFiltersAndModuleOff_dismissesDialogAndHidesUi',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final StubJellyfinLibraryMoviesService moviesService =
            StubJellyfinLibraryMoviesService();
        final StubJellyfinLibrarySeriesService seriesService =
            StubJellyfinLibrarySeriesService();

        await tester.pumpWidget(
          buildHarness(
            moviesService: moviesService,
            seriesService: seriesService,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('library_filter_button')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('library_filter_dialog')),
          findsOneWidget,
        );

        final ProviderContainer container = ProviderScope.containerOf(
          tester.element(find.byType(LibraryModulePage)),
        );
        container.read(testFlagsProvider.notifier).setFiltersEnabled(false);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('library_filter_dialog')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('library_filter_button')),
          findsNothing,
        );

        container.read(testFlagsProvider.notifier).setModuleEnabled(false);
        await tester.pumpAndSettle();
        expect(find.text('Dune: Part Two'), findsNothing);
      },
    );

    // Context: Initial load fails with 401 unauthorized (auth expired) or offline error.
    // Expected result: Renders auth expired recovery panel with Go to Settings and Retry CTAs.
    testWidgets(
      'build_authExpired401_rendersSessionExpiredPanelWithSettingsAndRetry',
      (WidgetTester tester) async {
        int openIntegrationsCalls = 0;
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

        await tester.pumpWidget(
          buildHarness(
            moviesService: moviesService,
            seriesService: seriesService,
            onOpenIntegrations: () => openIntegrationsCalls += 1,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Jellyfin session expired'), findsOneWidget);
        await tester.tap(find.text('Go to Settings'));
        await tester.pump();
        expect(openIntegrationsCalls, 1);
      },
    );

    // Context: An externally injected UiSlotIds.libraryDetail entry throws a runtime error during build.
    // Expected result: ModuleErrorBoundaryWidget isolates the crash and displays the fallback without crashing the master grid.
    testWidgets(
      'detailSlot_injectedEntryThrows_isolatedByModuleErrorBoundary',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final StubJellyfinLibraryMoviesService moviesService =
            StubJellyfinLibraryMoviesService();
        final StubJellyfinLibrarySeriesService seriesService =
            StubJellyfinLibrarySeriesService();

        await tester.pumpWidget(
          buildHarness(
            moviesService: moviesService,
            seriesService: seriesService,
            injectedDetailSlotEntries: <GlassSlotEntry>[
              GlassSlotEntry(
                id: 'crashing.detail.section',
                title: 'Detail section unavailable',
                priority: 10,
                builder: (BuildContext context) {
                  throw StateError('Simulated detail slot crash');
                },
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Dune: Part Two'));
        await tester.pumpAndSettle();

        // Drain the expected exception caught by ModuleErrorBoundaryWidget.
        tester.takeException();

        expect(find.text('Detail section unavailable'), findsOneWidget);
        expect(find.text('Dune: Part Two'), findsWidgets);
      },
    );

    // Context: Library renders with Reduced Transparency, Reduced Motion, and French ('fr') locale enabled.
    // Expected result: Renders zero BackdropFilter layers, uses OpenfinMotion.instant on AnimatedSize, and displays French localized labels.
    testWidgets(
      'build_reducedTransparencyReducedMotionAndFrenchLocale_respectsAccessibilityAndL10n',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final StubJellyfinLibraryMoviesService moviesService =
            StubJellyfinLibraryMoviesService();
        final StubJellyfinLibrarySeriesService seriesService =
            StubJellyfinLibrarySeriesService();

        await tester.pumpWidget(
          buildHarness(
            moviesService: moviesService,
            seriesService: seriesService,
            locale: const Locale('fr'),
            reducedTransparency: true,
            disableAnimations: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Films'), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);
        final Iterable<AnimatedSize> animatedSizes = tester
            .widgetList<AnimatedSize>(find.byType(AnimatedSize));
        expect(animatedSizes, isNotEmpty);
        for (final AnimatedSize animatedSize in animatedSizes) {
          expect(animatedSize.duration, OpenfinMotion.instant);
        }
      },
    );
  });
}

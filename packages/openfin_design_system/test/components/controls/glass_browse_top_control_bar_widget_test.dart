import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

enum _BrowseTestTab { movies, series }

List<GlassSegmentedOption<_BrowseTestTab>> _buildBrowseTabOptions() {
  return const <GlassSegmentedOption<_BrowseTestTab>>[
    GlassSegmentedOption<_BrowseTestTab>(
      value: _BrowseTestTab.movies,
      label: 'Movies',
      icon: Icons.movie_outlined,
      selectedIcon: Icons.movie_rounded,
      itemKey: ValueKey<String>('browse_tab_movies'),
    ),
    GlassSegmentedOption<_BrowseTestTab>(
      value: _BrowseTestTab.series,
      label: 'Series',
      icon: Icons.tv_outlined,
      selectedIcon: Icons.tv_rounded,
      itemKey: ValueKey<String>('browse_tab_series'),
    ),
  ];
}

void main() {
  group('GlassBrowseTopControlBarWidgetTest', () {
    ThemeData buildDarkTheme() {
      return OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );
    }

    // Context: GlassBrowseTopControlBarWidget renders with Movies selected, filters visible with 2 active filters, and search collapsed.
    // Expected result: Displays label only for Movies, shows circular Filter button with badge '2', hides search field, and invokes onOpenFilters on tap.
    testWidgets(
      'build_collapsedSearchWithActiveFilters_rendersActiveTabLabelAndFilterBadge',
      (WidgetTester tester) async {
        final TextEditingController controller = TextEditingController();
        addTearDown(controller.dispose);
        int openFilterCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: buildDarkTheme(),
            home: Scaffold(
              body: GlassBrowseTopControlBarWidget<_BrowseTestTab>(
                selectedTab: _BrowseTestTab.movies,
                tabOptions: _buildBrowseTabOptions(),
                onTabSelected: (_BrowseTestTab _) {},
                searchController: controller,
                isSearchActive: false,
                searchHintText: 'Search library',
                searchClearTooltip: 'Clear search',
                onSearchChanged: (String _) {},
                onSearchClear: () {},
                activeFilterCount: 2,
                filterTooltip: 'Filters',
                onOpenFilters: () => openFilterCount += 1,
                filterButtonKey: const ValueKey<String>('browse_filter_button'),
                searchToggleButtonKey: const ValueKey<String>(
                  'browse_search_toggle',
                ),
                searchFieldKey: const ValueKey<String>('browse_search_field'),
              ),
            ),
          ),
        );

        expect(find.text('Movies'), findsOneWidget);
        expect(find.text('Series'), findsNothing);
        expect(
          find.byKey(const ValueKey<String>('browse_filter_button')),
          findsOneWidget,
        );
        expect(find.text('2'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('browse_search_field')),
          findsNothing,
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('browse_filter_button')),
        );
        await tester.pump();
        expect(openFilterCount, 1);
      },
    );

    // Context: Filter section flag is turned off (isFiltersVisible: false) or disabled (isFiltersEnabled: false).
    // Expected result: Hides the filter button completely when isFiltersVisible is false, and suppresses badge and tap callback when disabled.
    testWidgets('build_filtersHiddenOrDisabled_hidesOrDisablesFilterButton', (
      WidgetTester tester,
    ) async {
      final TextEditingController controller = TextEditingController();
      addTearDown(controller.dispose);
      int openFilterCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: buildDarkTheme(),
          home: Scaffold(
            body: GlassBrowseTopControlBarWidget<_BrowseTestTab>(
              selectedTab: _BrowseTestTab.movies,
              tabOptions: _buildBrowseTabOptions(),
              onTabSelected: (_BrowseTestTab _) {},
              searchController: controller,
              isSearchActive: false,
              searchHintText: 'Search library',
              searchClearTooltip: 'Clear search',
              onSearchChanged: (String _) {},
              onSearchClear: () {},
              isFiltersVisible: false,
              activeFilterCount: 3,
              filterButtonKey: const ValueKey<String>('browse_filter_button'),
            ),
          ),
        ),
      );

      expect(
        find.byKey(const ValueKey<String>('browse_filter_button')),
        findsNothing,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: buildDarkTheme(),
          home: Scaffold(
            body: GlassBrowseTopControlBarWidget<_BrowseTestTab>(
              selectedTab: _BrowseTestTab.movies,
              tabOptions: _buildBrowseTabOptions(),
              onTabSelected: (_BrowseTestTab _) {},
              searchController: controller,
              isSearchActive: false,
              searchHintText: 'Search library',
              searchClearTooltip: 'Clear search',
              onSearchChanged: (String _) {},
              onSearchClear: () {},
              isFiltersEnabled: false,
              activeFilterCount: 3,
              filterDisabledTooltip: 'Unavailable',
              onOpenFilters: () => openFilterCount += 1,
              filterButtonKey: const ValueKey<String>('browse_filter_button'),
            ),
          ),
        ),
      );

      expect(
        find.byKey(const ValueKey<String>('browse_filter_button')),
        findsOneWidget,
      );
      expect(find.text('3'), findsNothing);
      await tester.tap(
        find.byKey(const ValueKey<String>('browse_filter_button')),
      );
      await tester.pump();
      expect(openFilterCount, 0);
    });

    // Context: User taps the search toggle to expand, types a query, and taps the close toggle to collapse.
    // Expected result: Expands GlassSearchFieldWidget, emits onSearchChanged, and on collapse clears the controller and invokes onSearchClear.
    testWidgets(
      'toggleSearch_expandTypeAndCollapse_updatesSearchAndClearsQuery',
      (WidgetTester tester) async {
        final TextEditingController controller = TextEditingController();
        addTearDown(controller.dispose);
        final List<String> typedQueries = <String>[];
        int clearCalls = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: buildDarkTheme(),
            home: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return Scaffold(
                  body: GlassBrowseTopControlBarWidget<_BrowseTestTab>(
                    selectedTab: _BrowseTestTab.movies,
                    tabOptions: _buildBrowseTabOptions(),
                    onTabSelected: (_BrowseTestTab _) {},
                    searchController: controller,
                    isSearchActive: controller.text.isNotEmpty,
                    searchHintText: 'Search library',
                    searchClearTooltip: 'Clear search',
                    onSearchChanged: (String value) {
                      typedQueries.add(value);
                      setState(() {});
                    },
                    onSearchClear: () {
                      clearCalls += 1;
                      setState(() {});
                    },
                    searchToggleButtonKey: const ValueKey<String>(
                      'browse_search_toggle',
                    ),
                    searchFieldKey: const ValueKey<String>(
                      'browse_search_field',
                    ),
                  ),
                );
              },
            ),
          ),
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('browse_search_toggle')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('browse_search_field')),
          findsOneWidget,
        );

        await tester.enterText(
          find.byKey(const ValueKey<String>('browse_search_field')),
          'Dune',
        );
        await tester.pump();
        expect(typedQueries, <String>['Dune']);

        await tester.tap(
          find.byKey(const ValueKey<String>('browse_search_toggle')),
        );
        await tester.pumpAndSettle();

        expect(clearCalls, 1);
        expect(controller.text, isEmpty);
        expect(
          find.byKey(const ValueKey<String>('browse_search_field')),
          findsNothing,
        );
      },
    );

    // Context: MediaQuery has disableAnimations enabled (Reduced Motion).
    // Expected result: AnimatedSize uses OpenfinMotion.instant (Duration.zero) for search expand/collapse.
    testWidgets('build_reducedMotionEnabled_usesInstantAnimationDuration', (
      WidgetTester tester,
    ) async {
      final TextEditingController controller = TextEditingController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            theme: buildDarkTheme(),
            home: Scaffold(
              body: GlassBrowseTopControlBarWidget<_BrowseTestTab>(
                selectedTab: _BrowseTestTab.movies,
                tabOptions: _buildBrowseTabOptions(),
                onTabSelected: (_BrowseTestTab _) {},
                searchController: controller,
                isSearchActive: false,
                searchHintText: 'Search library',
                searchClearTooltip: 'Clear search',
                onSearchChanged: (String _) {},
                onSearchClear: () {},
              ),
            ),
          ),
        ),
      );

      final Iterable<AnimatedSize> animatedSizes = tester
          .widgetList<AnimatedSize>(find.byType(AnimatedSize));
      expect(animatedSizes, isNotEmpty);
      for (final AnimatedSize animatedSize in animatedSizes) {
        expect(animatedSize.duration, OpenfinMotion.instant);
      }
    });

    // Context: GlassBrowseTopControlBarWidget renders on TV with isRefreshVisible: true, refreshTooltip, and onRefresh callback.
    // Expected result: Renders a D-Pad-focusable Refresh icon button that triggers onRefresh on activation and suppresses duplicate callbacks while isRefreshing is true.
    testWidgets(
      'build_refreshVisible_rendersFocusableRefreshButtonAndTriggersCallback',
      (WidgetTester tester) async {
        final TextEditingController controller = TextEditingController();
        addTearDown(controller.dispose);
        int refreshCount = 0;
        bool isRefreshing = false;
        late StateSetter updateState;

        await tester.pumpWidget(
          OpenfinLayoutScope(
            formFactor: OpenfinFormFactor.tv,
            child: MaterialApp(
              theme: buildDarkTheme(),
              home: StatefulBuilder(
                builder: (BuildContext context, StateSetter setState) {
                  updateState = setState;
                  return Scaffold(
                    body: GlassBrowseTopControlBarWidget<_BrowseTestTab>(
                      selectedTab: _BrowseTestTab.movies,
                      tabOptions: _buildBrowseTabOptions(),
                      onTabSelected: (_BrowseTestTab _) {},
                      searchController: controller,
                      isSearchActive: false,
                      searchHintText: 'Search catalogue',
                      searchClearTooltip: 'Clear search',
                      onSearchChanged: (String _) {},
                      onSearchClear: () {},
                      isRefreshVisible: true,
                      isRefreshing: isRefreshing,
                      refreshTooltip: 'Refresh catalogue',
                      refreshButtonKey: const ValueKey<String>(
                        'browse_refresh_button',
                      ),
                      onRefresh: () {
                        refreshCount += 1;
                      },
                    ),
                  );
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final Finder refreshButtonFinder = find.byKey(
          const ValueKey<String>('browse_refresh_button'),
        );
        expect(refreshButtonFinder, findsOneWidget);
        expect(find.byTooltip('Refresh catalogue'), findsOneWidget);
        expect(
          find.descendant(
            of: refreshButtonFinder,
            matching: find.byType(GlassFocusFrameWidget),
          ),
          findsOneWidget,
        );

        await tester.tap(refreshButtonFinder);
        await tester.pump();
        expect(refreshCount, 1);

        // While refreshing is in flight, duplicate taps are ignored.
        updateState(() {
          isRefreshing = true;
        });
        await tester.pump();
        await tester.tap(refreshButtonFinder);
        await tester.pump();
        expect(refreshCount, 1);
      },
    );

    // Context: GlassBrowseTopControlBarWidget is hosted inside AdaptiveExpandableDetailScaffold with search active ('Dune'), fullscreen detail open, and isBackInterceptEnabled gated to `!isDetailOpen`.
    // Expected result: First system BACK closes only the Media Detail pane while preserving the active search query; second system BACK collapses and clears search and restores focus to the search toggle.
    testWidgets(
      'systemBack_withSearchAndDetailOpen_closesOnlyDetailAndPreservesSearchQuery',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(960, 540);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final TextEditingController controller = TextEditingController(
          text: 'Dune',
        );
        addTearDown(controller.dispose);
        bool isDetailOpen = true;
        bool isSearchActive = true;
        int closeDetailCalls = 0;
        int clearSearchCalls = 0;
        late BuildContext scaffoldContext;

        await tester.pumpWidget(
          OpenfinLayoutScope(
            formFactor: OpenfinFormFactor.tv,
            defaultMediaDetailMode: AdaptiveDetailPresentationMode.fullscreen,
            child: MaterialApp(
              theme: buildDarkTheme(),
              home: StatefulBuilder(
                builder: (BuildContext context, StateSetter setState) {
                  scaffoldContext = context;
                  return Scaffold(
                    body: AdaptiveExpandableDetailScaffold(
                      detailPresentationMode:
                          AdaptiveDetailPresentationMode.fullscreen,
                      closeDetailTooltip: 'Close details',
                      onCloseDetail: () {
                        closeDetailCalls += 1;
                        setState(() {
                          isDetailOpen = false;
                        });
                      },
                      detail: isDetailOpen
                          ? const Center(child: Text('Dune Detail Body'))
                          : null,
                      master: Column(
                        children: <Widget>[
                          GlassBrowseTopControlBarWidget<_BrowseTestTab>(
                            selectedTab: _BrowseTestTab.movies,
                            tabOptions: _buildBrowseTabOptions(),
                            onTabSelected: (_BrowseTestTab _) {},
                            searchController: controller,
                            isSearchActive: isSearchActive,
                            isBackInterceptEnabled: !isDetailOpen,
                            searchHintText: 'Search catalogue',
                            searchClearTooltip: 'Clear search',
                            onSearchChanged: (String value) {
                              setState(() {
                                isSearchActive = value.isNotEmpty;
                              });
                            },
                            onSearchClear: () {
                              clearSearchCalls += 1;
                              setState(() {
                                isSearchActive = false;
                              });
                            },
                            searchToggleButtonKey: const ValueKey<String>(
                              'browse_search_toggle',
                            ),
                            searchFieldKey: const ValueKey<String>(
                              'browse_search_field',
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Dune Detail Body'), findsOneWidget);

        // First system BACK: dismisses ONLY Media Detail and preserves 'Dune'.
        await Navigator.of(scaffoldContext).maybePop();
        await tester.pumpAndSettle();

        expect(closeDetailCalls, 1);
        expect(isDetailOpen, isFalse);
        expect(find.text('Dune Detail Body'), findsNothing);
        expect(clearSearchCalls, 0);
        expect(controller.text, 'Dune');
        expect(
          find.byKey(const ValueKey<String>('browse_search_field')),
          findsOneWidget,
        );

        // Second system BACK: now search owns BACK -> clears and collapses search.
        await Navigator.of(scaffoldContext).maybePop();
        await tester.pumpAndSettle();

        expect(clearSearchCalls, 1);
        expect(controller.text, isEmpty);
        expect(
          find.byKey(const ValueKey<String>('browse_search_field')),
          findsNothing,
        );
        final FocusNode? primaryFocus = FocusManager.instance.primaryFocus;
        expect(primaryFocus, isNotNull);
        expect(primaryFocus, isNot(isA<FocusScopeNode>()));
      },
    );
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

enum _TestTab { movies, series, forYou }

List<GlassSegmentedOption<_TestTab>> _buildIconOptions() {
  return const <GlassSegmentedOption<_TestTab>>[
    GlassSegmentedOption<_TestTab>(
      value: _TestTab.movies,
      label: 'Movies',
      icon: Icons.movie_outlined,
      selectedIcon: Icons.movie_rounded,
      itemKey: ValueKey<String>('segmented_tab_movies'),
    ),
    GlassSegmentedOption<_TestTab>(
      value: _TestTab.series,
      label: 'Series',
      icon: Icons.tv_outlined,
      selectedIcon: Icons.tv_rounded,
      itemKey: ValueKey<String>('segmented_tab_series'),
    ),
    GlassSegmentedOption<_TestTab>(
      value: _TestTab.forYou,
      label: 'For You',
      icon: Icons.auto_awesome_outlined,
      selectedIcon: Icons.auto_awesome_rounded,
      itemKey: ValueKey<String>('segmented_tab_for_you'),
    ),
  ];
}

void main() {
  group('GlassSegmentedControlWidgetTest', () {
    ThemeData buildDarkTheme() {
      return OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );
    }

    // Context: GlassSegmentedControlWidget renders with default settings (showLabelOnlyWhenSelected is false).
    // Expected result: Displays text labels for all three options regardless of active selection.
    testWidgets('build_defaultMode_displaysAllOptionLabels', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildDarkTheme(),
          home: Scaffold(
            body: Center(
              child: GlassSegmentedControlWidget<_TestTab>(
                options: _buildIconOptions(),
                selectedValue: _TestTab.movies,
                onValueChanged: (_TestTab value) {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('Movies'), findsOneWidget);
      expect(find.text('Series'), findsOneWidget);
      expect(find.text('For You'), findsOneWidget);
    });

    // Context: GlassSegmentedControlWidget renders with showLabelOnlyWhenSelected enabled and Movies active.
    // Expected result: Displays text label only for Movies while keeping Series and For You icon-only with tooltips and >= 48dp touch targets.
    testWidgets(
      'build_showLabelOnlyWhenSelected_displaysLabelOnlyForActiveOption',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildDarkTheme(),
            home: Scaffold(
              body: Center(
                child: GlassSegmentedControlWidget<_TestTab>(
                  options: _buildIconOptions(),
                  selectedValue: _TestTab.movies,
                  isPill: true,
                  expandItems: false,
                  showLabelOnlyWhenSelected: true,
                  onValueChanged: (_TestTab value) {},
                ),
              ),
            ),
          ),
        );

        expect(find.text('Movies'), findsOneWidget);
        expect(find.text('Series'), findsNothing);
        expect(find.text('For You'), findsNothing);

        expect(find.byIcon(Icons.movie_rounded), findsOneWidget);
        expect(find.byIcon(Icons.tv_outlined), findsOneWidget);
        expect(find.byIcon(Icons.auto_awesome_outlined), findsOneWidget);

        expect(find.byTooltip('Movies'), findsOneWidget);
        expect(find.byTooltip('Series'), findsOneWidget);
        expect(find.byTooltip('For You'), findsOneWidget);

        final Size inactiveTabSize = tester.getSize(
          find.byKey(const ValueKey<String>('segmented_tab_series')),
        );
        expect(
          inactiveTabSize.width,
          greaterThanOrEqualTo(OpenfinSpacing.minimumTouchTarget),
        );
        expect(
          inactiveTabSize.height,
          greaterThanOrEqualTo(OpenfinSpacing.minimumTouchTarget),
        );
      },
    );

    // Context: User taps the inactive Series segment while showLabelOnlyWhenSelected is enabled.
    // Expected result: Invokes onValueChanged(series), collapses Movies label, expands Series label, and swaps active/inactive icons.
    testWidgets(
      'onTap_inactiveOptionInActiveOnlyMode_invokesCallbackAndExpandsSelectedLabel',
      (WidgetTester tester) async {
        _TestTab activeTab = _TestTab.movies;
        final List<_TestTab> selectedValues = <_TestTab>[];

        await tester.pumpWidget(
          MaterialApp(
            theme: buildDarkTheme(),
            home: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return Scaffold(
                  body: Center(
                    child: GlassSegmentedControlWidget<_TestTab>(
                      options: _buildIconOptions(),
                      selectedValue: activeTab,
                      isPill: true,
                      expandItems: false,
                      showLabelOnlyWhenSelected: true,
                      onValueChanged: (_TestTab nextTab) {
                        selectedValues.add(nextTab);
                        setState(() {
                          activeTab = nextTab;
                        });
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('segmented_tab_series')),
        );
        await tester.pumpAndSettle();

        expect(selectedValues, <_TestTab>[_TestTab.series]);
        expect(find.text('Series'), findsOneWidget);
        expect(find.text('Movies'), findsNothing);
        expect(find.text('For You'), findsNothing);
        expect(find.byIcon(Icons.tv_rounded), findsOneWidget);
        expect(find.byIcon(Icons.movie_outlined), findsOneWidget);
      },
    );

    // Context: showLabelOnlyWhenSelected is enabled on options that omit an icon.
    // Expected result: Keeps labels visible for iconless options so no empty button is rendered.
    testWidgets(
      'build_showLabelOnlyWhenSelectedWithoutIcon_keepsLabelVisible',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildDarkTheme(),
            home: Scaffold(
              body: Center(
                child: GlassSegmentedControlWidget<_TestTab>(
                  options: const <GlassSegmentedOption<_TestTab>>[
                    GlassSegmentedOption<_TestTab>(
                      value: _TestTab.movies,
                      label: 'Movies',
                    ),
                    GlassSegmentedOption<_TestTab>(
                      value: _TestTab.series,
                      label: 'Series',
                    ),
                  ],
                  selectedValue: _TestTab.movies,
                  isPill: true,
                  expandItems: false,
                  showLabelOnlyWhenSelected: true,
                  onValueChanged: (_TestTab value) {},
                ),
              ),
            ),
          ),
        );

        expect(find.text('Movies'), findsOneWidget);
        expect(find.text('Series'), findsOneWidget);
      },
    );

    // Context: GlassSegmentedControlWidget renders with autoCollapseInactiveLabels enabled inside a wide container (640dp).
    // Expected result: Displays all option labels simultaneously and stretches evenly across the full available width.
    testWidgets(
      'build_autoCollapseInactiveLabelsWideWidth_displaysAllLabelsEvenlyFullWidth',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildDarkTheme(),
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 640,
                  child: GlassSegmentedControlWidget<_TestTab>(
                    options: _buildIconOptions(),
                    selectedValue: _TestTab.movies,
                    isPill: true,
                    autoCollapseInactiveLabels: true,
                    onValueChanged: (_TestTab value) {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Movies'), findsOneWidget);
        expect(find.text('Series'), findsOneWidget);
        expect(find.text('For You'), findsOneWidget);

        final Size controlSize = tester.getSize(
          find.byType(GlassSegmentedControlWidget<_TestTab>),
        );
        expect(controlSize.width, closeTo(640, 0.5));

        final double moviesWidth = tester
            .getSize(find.byKey(const ValueKey<String>('segmented_tab_movies')))
            .width;
        final double seriesWidth = tester
            .getSize(find.byKey(const ValueKey<String>('segmented_tab_series')))
            .width;
        final double forYouWidth = tester
            .getSize(
              find.byKey(const ValueKey<String>('segmented_tab_for_you')),
            )
            .width;
        expect(moviesWidth, closeTo(seriesWidth, 1.0));
        expect(seriesWidth, closeTo(forYouWidth, 1.0));
      },
    );

    // Context: GlassSegmentedControlWidget renders with autoCollapseInactiveLabels enabled inside a narrow container (260dp) or high TextScaler (1.5x).
    // Expected result: Collapses inactive tabs to >= 48dp icon-only pills while expanding the active tab across remaining full width with zero overflow.
    testWidgets(
      'build_autoCollapseInactiveLabelsNarrowOrHighTextScale_collapsesInactiveAndExpandsActive',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildDarkTheme(),
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 640),
                textScaler: TextScaler.linear(1.5),
              ),
              child: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 260,
                    child: GlassSegmentedControlWidget<_TestTab>(
                      options: _buildIconOptions(),
                      selectedValue: _TestTab.movies,
                      isPill: true,
                      autoCollapseInactiveLabels: true,
                      onValueChanged: (_TestTab value) {},
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Movies'), findsOneWidget);
        expect(find.text('Series'), findsNothing);
        expect(find.text('For You'), findsNothing);

        final Size controlSize = tester.getSize(
          find.byType(GlassSegmentedControlWidget<_TestTab>),
        );
        expect(controlSize.width, closeTo(260, 0.5));

        final Size activeSize = tester.getSize(
          find.byKey(const ValueKey<String>('segmented_tab_movies')),
        );
        final Size inactiveSeriesSize = tester.getSize(
          find.byKey(const ValueKey<String>('segmented_tab_series')),
        );
        final Size inactiveForYouSize = tester.getSize(
          find.byKey(const ValueKey<String>('segmented_tab_for_you')),
        );

        expect(
          inactiveSeriesSize.width,
          greaterThanOrEqualTo(OpenfinSpacing.minimumTouchTarget),
        );
        expect(
          inactiveSeriesSize.height,
          greaterThanOrEqualTo(OpenfinSpacing.minimumTouchTarget),
        );
        expect(
          inactiveForYouSize.width,
          greaterThanOrEqualTo(OpenfinSpacing.minimumTouchTarget),
        );
        expect(activeSize.width, greaterThan(inactiveSeriesSize.width));
      },
    );

    // Context: GlassSegmentedControlWidget renders inside a narrow container (260dp) with autoCollapseInactiveLabels disabled (false).
    // Expected result: Behavior remains unchanged and all option labels remain mounted instead of collapsing to icon-only.
    testWidgets('build_autoCollapseDisabledNarrowWidth_keepsAllLabelsMounted', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildDarkTheme(),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 260,
                child: GlassSegmentedControlWidget<_TestTab>(
                  options: _buildIconOptions(),
                  selectedValue: _TestTab.movies,
                  isPill: true,
                  onValueChanged: (_TestTab value) {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Movies'), findsOneWidget);
      expect(find.text('Series'), findsOneWidget);
      expect(find.text('For You'), findsOneWidget);
    });
  });
}

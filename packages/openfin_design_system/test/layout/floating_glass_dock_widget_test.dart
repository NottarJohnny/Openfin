import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

List<GlassDockDestination> _buildSampleDestinations() {
  return const <GlassDockDestination>[
    GlassDockDestination(
      id: 'catalogue',
      icon: Icons.explore_outlined,
      selectedIcon: Icons.explore_rounded,
      label: 'Catalogue',
    ),
    GlassDockDestination(
      id: 'movies',
      icon: Icons.movie_outlined,
      selectedIcon: Icons.movie_rounded,
      label: 'Movies',
    ),
    GlassDockDestination(
      id: 'series',
      icon: Icons.tv_outlined,
      selectedIcon: Icons.tv_rounded,
      label: 'Series',
    ),
    GlassDockDestination(
      id: 'settings',
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings_rounded,
      label: 'Settings',
    ),
  ];
}

void main() {
  group('FloatingGlassDockWidgetTest', () {
    // Context: FloatingGlassDockWidget renders four destinations with index 0 (Catalogue) active.
    // Expected result: Displays text label only for Catalogue while keeping Movies, Series, and Settings icon-only.
    testWidgets('build_fourDestinations_displaysLabelOnlyForActiveTab', (
      WidgetTester tester,
    ) async {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: darkTheme,
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: FloatingGlassDockWidget(
                destinations: _buildSampleDestinations(),
                selectedIndex: 0,
                enableHaptics: false,
                onDestinationSelected: (int selectedIndex) {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('Catalogue'), findsOneWidget);
      expect(find.text('Movies'), findsNothing);
      expect(find.text('Series'), findsNothing);
      expect(find.text('Settings'), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('floating_dock_item_movies')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('floating_dock_item_series')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('floating_dock_item_settings')),
        findsOneWidget,
      );
    });

    // Context: User taps the inactive Series destination on FloatingGlassDockWidget.
    // Expected result: Invokes onDestinationSelected(2), collapses Catalogue label, and expands Series label.
    testWidgets(
      'onTap_inactiveDestination_invokesCallbackAndExpandsSelectedLabel',
      (WidgetTester tester) async {
        final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
          configuration: const OpenfinThemeConfiguration(),
          brightness: Brightness.dark,
        );
        int activeIndex = 0;
        final List<int> tappedIndices = <int>[];

        await tester.pumpWidget(
          MaterialApp(
            theme: darkTheme,
            home: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return Scaffold(
                  body: Align(
                    alignment: Alignment.bottomCenter,
                    child: FloatingGlassDockWidget(
                      destinations: _buildSampleDestinations(),
                      selectedIndex: activeIndex,
                      enableHaptics: false,
                      onDestinationSelected: (int destinationIndex) {
                        tappedIndices.add(destinationIndex);
                        setState(() {
                          activeIndex = destinationIndex;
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
          find.byKey(const ValueKey<String>('floating_dock_item_series')),
        );
        await tester.pumpAndSettle();

        expect(tappedIndices, <int>[2]);
        expect(find.text('Series'), findsOneWidget);
        expect(find.text('Catalogue'), findsNothing);
        expect(find.text('Movies'), findsNothing);
        expect(find.text('Settings'), findsNothing);
      },
    );

    // Context: Destinations are dynamically reduced from four to two while selectedIndex still points to 3.
    // Expected result: Clamps selectedIndex safely without throwing and displays the last remaining destination label.
    testWidgets(
      'build_destinationsRemovedBeyondSelectedIndex_clampsIndexSafely',
      (WidgetTester tester) async {
        final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
          configuration: const OpenfinThemeConfiguration(),
          brightness: Brightness.dark,
        );
        final List<GlassDockDestination> reducedDestinations =
            _buildSampleDestinations().sublist(0, 2);

        await tester.pumpWidget(
          MaterialApp(
            theme: darkTheme,
            home: Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: FloatingGlassDockWidget(
                  destinations: reducedDestinations,
                  selectedIndex: 3,
                  enableHaptics: false,
                  onDestinationSelected: (int selectedIndex) {},
                ),
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.text('Movies'), findsOneWidget);
        expect(find.text('Catalogue'), findsNothing);
      },
    );

    // Context: FloatingGlassDockWidget receives an empty list of destinations.
    // Expected result: Renders SizedBox.shrink without mounting any GlassSurfaceWidget or throwing.
    testWidgets('build_emptyDestinations_rendersSizedBoxShrink', (
      WidgetTester tester,
    ) async {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: darkTheme,
          home: Scaffold(
            body: FloatingGlassDockWidget(
              destinations: const <GlassDockDestination>[],
              selectedIndex: 0,
              enableHaptics: false,
              onDestinationSelected: (int selectedIndex) {},
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(GlassSurfaceWidget), findsNothing);
      expect(find.byType(SizedBox), findsOneWidget);
    });

    // Context: FloatingGlassDockWidget renders four destinations on a narrow 360dp phone width at 1.5x accessibility text scale.
    // Expected result: Renders cleanly with zero layout overflow exceptions.
    testWidgets('build_narrow360dpWithLargeTextScale_rendersWithoutOverflow', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 800),
            textScaler: TextScaler.linear(1.5),
          ),
          child: MaterialApp(
            theme: darkTheme,
            home: Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: FloatingGlassDockWidget(
                  destinations: _buildSampleDestinations(),
                  selectedIndex: 3,
                  enableHaptics: false,
                  onDestinationSelected: (int selectedIndex) {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Settings'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('floating_dock_item_catalogue')),
        findsOneWidget,
      );
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('GlassTabbedDetailScaffoldWidgetTest', () {
    Widget createScaffoldHarness({
      required Size viewportSize,
      required Widget child,
    }) {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );

      return MediaQuery(
        data: MediaQueryData(size: viewportSize),
        child: MaterialApp(
          theme: darkTheme,
          home: Scaffold(body: child),
        ),
      );
    }

    // Context: Three pill tabs are provided to GlassTabbedDetailScaffoldWidget on a wide viewport (900x800) with the first tab selected.
    // Expected result: Renders a zero-blur full-width pill GlassSegmentedControlWidget displaying all tab labels simultaneously and invokes onTabSelected when another tab is tapped.
    testWidgets('build_multipleTabs_rendersPillTabBarAndSwitchesActiveTab', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(900, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      String selectedTab = 'theme';
      final List<String> selections = <String>[];

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return createScaffoldHarness(
              viewportSize: const Size(900, 800),
              child: GlassTabbedDetailScaffoldWidget<String>(
                tabBarKey: const ValueKey<String>('test_tab_bar'),
                selectedTab: selectedTab,
                onTabSelected: (String nextTab) {
                  selections.add(nextTab);
                  setState(() {
                    selectedTab = nextTab;
                  });
                },
                tabs: const <GlassSegmentedOption<String>>[
                  GlassSegmentedOption<String>(
                    value: 'theme',
                    label: 'Theme',
                    icon: Icons.palette_outlined,
                    selectedIcon: Icons.palette_rounded,
                    itemKey: ValueKey<String>('tab_theme'),
                  ),
                  GlassSegmentedOption<String>(
                    value: 'language',
                    label: 'Language',
                    icon: Icons.translate_outlined,
                    selectedIcon: Icons.translate_rounded,
                    itemKey: ValueKey<String>('tab_language'),
                  ),
                  GlassSegmentedOption<String>(
                    value: 'accessibility',
                    label: 'Accessibility',
                    icon: Icons.accessibility_new_outlined,
                    selectedIcon: Icons.accessibility_new_rounded,
                    itemKey: ValueKey<String>('tab_accessibility'),
                  ),
                ],
                body: Text('Active body: $selectedTab'),
              ),
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      final Finder tabBarFinder = find.byKey(
        const ValueKey<String>('test_tab_bar'),
      );
      expect(tabBarFinder, findsOneWidget);
      expect(find.byType(BackdropFilter), findsNothing);

      final double tabBarWidth = tester.getSize(tabBarFinder).width;
      expect(tabBarWidth, closeTo(900 - (OpenfinSpacing.medium * 2), 0.5));

      // Wide viewport fits all tab labels simultaneously.
      expect(find.text('Theme'), findsOneWidget);
      expect(find.text('Language'), findsOneWidget);
      expect(find.text('Accessibility'), findsOneWidget);
      expect(find.text('Active body: theme'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('tab_language')));
      await tester.pumpAndSettle();

      expect(selections, <String>['language']);
      expect(find.text('Theme'), findsOneWidget);
      expect(find.text('Language'), findsOneWidget);
      expect(find.text('Accessibility'), findsOneWidget);
      expect(find.text('Active body: language'), findsOneWidget);
    });

    // Context: Only one tab is supplied to GlassTabbedDetailScaffoldWidget with the default hideTabBarWhenSingleTab enabled.
    // Expected result: Omits GlassSegmentedControlWidget and renders the body directly.
    testWidgets('build_singleTab_hidesTabBarByDefault', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        createScaffoldHarness(
          viewportSize: const Size(600, 800),
          child: GlassTabbedDetailScaffoldWidget<String>(
            tabBarKey: const ValueKey<String>('single_tab_bar'),
            selectedTab: 'jellyfin',
            onTabSelected: (String _) {},
            tabs: const <GlassSegmentedOption<String>>[
              GlassSegmentedOption<String>(
                value: 'jellyfin',
                label: 'Jellyfin',
                icon: Icons.play_circle_outline_rounded,
                itemKey: ValueKey<String>('tab_jellyfin'),
              ),
            ],
            body: const Text('Single Integration Body'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(GlassSegmentedControlWidget<String>), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('single_tab_bar')),
        findsNothing,
      );
      expect(find.text('Single Integration Body'), findsOneWidget);
    });

    // Context: Four French tabs render inside a narrow 320x640 portrait viewport.
    // Expected result: Auto-collapses inactive tabs to icon-only pills while keeping the active label visible inside a full-width pill bar with zero overflow exceptions, zero BackdropFilter layers, and >= 48dp touch targets.
    testWidgets(
      'build_narrowViewportFourFrenchTabs_rendersWithoutOverflowAndPreservesTouchTargets',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        String selectedTab = 'fiche_media';
        const List<GlassSegmentedOption<String>> frenchTabs =
            <GlassSegmentedOption<String>>[
              GlassSegmentedOption<String>(
                value: 'general',
                label: 'Général',
                icon: Icons.tune_outlined,
                selectedIcon: Icons.tune_rounded,
                itemKey: ValueKey<String>('tab_general'),
              ),
              GlassSegmentedOption<String>(
                value: 'catalogue',
                label: 'Catalogue',
                icon: Icons.explore_outlined,
                selectedIcon: Icons.explore_rounded,
                itemKey: ValueKey<String>('tab_catalogue'),
              ),
              GlassSegmentedOption<String>(
                value: 'bibliotheque',
                label: 'Bibliothèque',
                icon: Icons.video_library_outlined,
                selectedIcon: Icons.video_library_rounded,
                itemKey: ValueKey<String>('tab_bibliotheque'),
              ),
              GlassSegmentedOption<String>(
                value: 'fiche_media',
                label: 'Fiche média',
                icon: Icons.movie_filter_outlined,
                selectedIcon: Icons.movie_filter_rounded,
                itemKey: ValueKey<String>('tab_fiche_media'),
              ),
            ];

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return createScaffoldHarness(
                viewportSize: const Size(320, 640),
                child: GlassTabbedDetailScaffoldWidget<String>(
                  tabBarKey: const ValueKey<String>('narrow_french_tab_bar'),
                  selectedTab: selectedTab,
                  onTabSelected: (String nextTab) {
                    setState(() {
                      selectedTab = nextTab;
                    });
                  },
                  tabs: frenchTabs,
                  body: Center(child: Text('Contenu : $selectedTab')),
                ),
              );
            },
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(BackdropFilter), findsNothing);

        final double tabBarWidth = tester
            .getSize(
              find.byKey(const ValueKey<String>('narrow_french_tab_bar')),
            )
            .width;
        expect(tabBarWidth, closeTo(320 - (OpenfinSpacing.medium * 2), 0.5));

        // Auto-collapsed: only active tab displays its label; inactive tabs are icon-only.
        expect(find.text('Fiche média'), findsOneWidget);
        expect(find.text('Général'), findsNothing);
        expect(find.text('Catalogue'), findsNothing);
        expect(find.text('Bibliothèque'), findsNothing);

        for (final GlassSegmentedOption<String> tab in frenchTabs) {
          final Size tabSize = tester.getSize(find.byKey(tab.itemKey!));
          expect(
            tabSize.width,
            greaterThanOrEqualTo(OpenfinSpacing.minimumTouchTarget),
          );
          expect(
            tabSize.height,
            greaterThanOrEqualTo(OpenfinSpacing.minimumTouchTarget),
          );
        }

        await tester.tap(
          find.byKey(const ValueKey<String>('tab_bibliotheque')),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Bibliothèque'), findsOneWidget);
        expect(find.text('Fiche média'), findsNothing);
        expect(find.text('Général'), findsNothing);
        expect(find.text('Catalogue'), findsNothing);
      },
    );
  });
}

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('GlassNavigationRailWidgetTest', () {
    ThemeData buildDarkTheme() {
      return OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );
    }

    List<GlassDockDestination> buildDestinations() {
      return const <GlassDockDestination>[
        GlassDockDestination(
          id: 'catalogue',
          label: 'Catalogue',
          icon: Icons.explore_outlined,
          selectedIcon: Icons.explore_rounded,
        ),
        GlassDockDestination(
          id: 'library',
          label: 'Library',
          icon: Icons.video_library_outlined,
          selectedIcon: Icons.video_library_rounded,
        ),
        GlassDockDestination(
          id: 'settings',
          label: 'Settings',
          icon: Icons.settings_outlined,
          selectedIcon: Icons.settings_rounded,
        ),
      ];
    }

    // Context: Collapsible GlassNavigationRailWidget is mounted alongside focusable page content on TV.
    // Expected result: Collapses to 76dp icon-only when content is focused, expands to 228dp with labels when rail receives focus, and collapses again when focus returns to content.
    testWidgets(
      'build_collapsibleRail_expandsOnFocusAndCollapsesWhenContentFocused',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(960, 540);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final FocusScopeNode railFocusScope = FocusScopeNode();
        final FocusNode contentFocusNode = FocusNode();
        addTearDown(railFocusScope.dispose);
        addTearDown(contentFocusNode.dispose);

        await tester.pumpWidget(
          OpenfinLayoutScope(
            formFactor: OpenfinFormFactor.tv,
            child: MaterialApp(
              theme: buildDarkTheme(),
              home: Scaffold(
                body: Row(
                  children: <Widget>[
                    GlassNavigationRailWidget(
                      destinations: buildDestinations(),
                      selectedIndex: 0,
                      railFocusScopeNode: railFocusScope,
                      onDestinationSelected: (int _) {},
                    ),
                    Expanded(
                      child: Center(
                        child: GlassActionButtonWidget(
                          label: 'Browse Content',
                          focusNode: contentFocusNode,
                          autofocus: true,
                          onPressed: () {},
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final Finder railContainerFinder = find.byKey(
          const ValueKey<String>('glass_navigation_rail_container'),
        );
        expect(
          tester.getSize(railContainerFinder).width,
          OpenfinSpacing.tvNavigationRailCollapsedWidth,
        );
        expect(find.text('Catalogue'), findsNothing);

        // Move focus into the rail -> expands to 228dp with destination labels.
        railFocusScope.requestFocus();
        await tester.pumpAndSettle();

        expect(
          tester.getSize(railContainerFinder).width,
          OpenfinSpacing.tvNavigationRailExpandedWidth,
        );
        expect(find.text('Catalogue'), findsOneWidget);
        expect(find.text('Library'), findsOneWidget);
        expect(find.text('Settings'), findsOneWidget);

        // Return focus to page content -> collapses back to 76dp icon-only.
        contentFocusNode.requestFocus();
        await tester.pumpAndSettle();

        expect(
          tester.getSize(railContainerFinder).width,
          OpenfinSpacing.tvNavigationRailCollapsedWidth,
        );
        expect(find.text('Catalogue'), findsNothing);
      },
    );

    // Context: GlassNavigationRailWidget has isCollapsible set to false while focus resides in page content.
    // Expected result: Remains persistently expanded at 228dp with all destination labels visible.
    testWidgets('build_nonCollapsibleRail_remainsExpandedWithoutFocus', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(960, 540);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final FocusNode contentFocusNode = FocusNode();
      addTearDown(contentFocusNode.dispose);

      await tester.pumpWidget(
        OpenfinLayoutScope(
          formFactor: OpenfinFormFactor.tv,
          child: MaterialApp(
            theme: buildDarkTheme(),
            home: Scaffold(
              body: Row(
                children: <Widget>[
                  GlassNavigationRailWidget(
                    destinations: buildDestinations(),
                    selectedIndex: 0,
                    isCollapsible: false,
                    onDestinationSelected: (int _) {},
                  ),
                  Expanded(
                    child: Center(
                      child: GlassActionButtonWidget(
                        label: 'Content Area',
                        focusNode: contentFocusNode,
                        autofocus: true,
                        onPressed: () {},
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Finder railContainerFinder = find.byKey(
        const ValueKey<String>('glass_navigation_rail_container'),
      );
      expect(
        tester.getSize(railContainerFinder).width,
        OpenfinSpacing.tvNavigationRailExpandedWidth,
      );
      expect(find.text('Catalogue'), findsOneWidget);
      expect(find.text('Library'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);
    });

    // Context: GlassNavigationRailWidget destinations dynamically shrink below selectedIndex and then become empty (live module hot-toggling).
    // Expected result: Clamps selectedIndex defensively and collapses to SizedBox.shrink when empty without throwing a RangeError.
    testWidgets(
      'build_emptyOrShrunkDestinations_clampsSelectionWithoutThrowing',
      (WidgetTester tester) async {
        List<GlassDockDestination> destinations = buildDestinations();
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
                    body: GlassNavigationRailWidget(
                      destinations: destinations,
                      selectedIndex: 2,
                      isCollapsible: false,
                      onDestinationSelected: (int _) {},
                    ),
                  );
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Shrink to a single destination while selectedIndex stays out of bounds (2).
        updateState(() {
          destinations = <GlassDockDestination>[buildDestinations().last];
        });
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Settings'), findsOneWidget);
        expect(find.text('Catalogue'), findsNothing);

        // Empty destinations list collapses cleanly to SizedBox.shrink.
        updateState(() {
          destinations = const <GlassDockDestination>[];
        });
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const ValueKey<String>('glass_navigation_rail_container')),
          findsNothing,
        );
      },
    );

    // Context: User navigates GlassNavigationRailWidget with real D-Pad keys (ArrowDown, Select, ArrowRight).
    // Expected result: Moving focus with ArrowDown switches the active destination immediately without pressing Select while keeping focus in the rail; Select and ArrowRight then move focus to page content.
    testWidgets(
      'onKeyEvent_dpadFocusSelectAndRight_switchesOnFocusAndMovesFocusToContent',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(960, 540);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final FocusScopeNode railFocusScope = FocusScopeNode();
        final FocusNode contentFocusNode = FocusNode();
        addTearDown(railFocusScope.dispose);
        addTearDown(contentFocusNode.dispose);

        final List<int> selectedIndices = <int>[];
        int activeIndex = 0;
        int exitToContentCalls = 0;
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
                    body: Row(
                      children: <Widget>[
                        GlassNavigationRailWidget(
                          destinations: buildDestinations(),
                          selectedIndex: activeIndex,
                          railFocusScopeNode: railFocusScope,
                          onDestinationSelected: (int nextIndex) {
                            selectedIndices.add(nextIndex);
                            setState(() {
                              activeIndex = nextIndex;
                            });
                          },
                          onExitRailToContent: () {
                            exitToContentCalls += 1;
                            contentFocusNode.requestFocus();
                          },
                        ),
                        Expanded(
                          child: Center(
                            child: GlassActionButtonWidget(
                              label: 'Page Action',
                              focusNode: contentFocusNode,
                              onPressed: () {},
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Focus first rail item (`Catalogue`), move DOWN to `Library` -> selects immediately while staying in rail.
        railFocusScope.requestFocus();
        await tester.pumpAndSettle();

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();

        expect(selectedIndices, <int>[1]);
        expect(exitToContentCalls, 0);
        expect(railFocusScope.hasFocus, isTrue);

        // Press SELECT -> exits rail to page content without re-emitting selection.
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();

        expect(selectedIndices, <int>[1]);
        expect(exitToContentCalls, 1);
        expect(contentFocusNode.hasFocus, isTrue);

        // Programmatically change activeIndex to `Settings` (2) while rail is unfocused.
        updateState(() {
          activeIndex = 2;
        });
        await tester.pumpAndSettle();

        // Re-enter rail -> syncs focus to `Settings` without bouncing back to `Library`.
        railFocusScope.requestFocus();
        await tester.pumpAndSettle();

        expect(activeIndex, 2);
        expect(selectedIndices, <int>[1]);

        // Press RIGHT -> moves focus to page content.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();

        expect(exitToContentCalls, 2);
        expect(contentFocusNode.hasFocus, isTrue);
      },
    );
  });
}

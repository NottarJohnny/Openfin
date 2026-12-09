import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('GlassSinglePaneScaffoldTest', () {
    // Context: GlassSinglePaneScaffold renders inside GlassDockInsetScope(bottomInset: 100) on a compact portrait viewport (390x844) with bottom safe-area inset (24dp).
    // Expected result: Outer GlassSurfaceWidget stays inside the bottom SafeArea with OpenfinSpacing.small bottom margin (844.0 - 24.0 - OpenfinSpacing.small).
    testWidgets(
      'build_compactViewportWithDockInset_extendsGlassPaneToBottomEdge',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        tester.view.padding = const FakeViewPadding(bottom: 24.0);
        tester.view.viewPadding = const FakeViewPadding(bottom: 24.0);
        addTearDown(tester.view.reset);

        final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
          configuration: const OpenfinThemeConfiguration(),
          brightness: Brightness.dark,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: darkTheme,
            home: const Scaffold(
              body: GlassDockInsetScope(
                bottomInset: 100,
                child: GlassSinglePaneScaffold(
                  centerContent: true,
                  child: Text('Compact Pane Content'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final Rect paneRect = tester.getRect(
          find.byType(GlassSurfaceWidget).first,
        );
        expect(paneRect.bottom, 844.0 - 24.0 - OpenfinSpacing.small);
        expect(paneRect.left, OpenfinSpacing.small);
        expect(paneRect.right, 390.0 - OpenfinSpacing.small);
      },
    );

    // Context: GlassSinglePaneScaffold renders inside GlassDockInsetScope(bottomInset: 100) on a landscape expanded viewport (1600x900).
    // Expected result: Outer GlassSurfaceWidget is width-capped at OpenfinSpacing.expandedMaxContentWidth (minus horizontal padding) and extends down to 900.0 - OpenfinSpacing.small (beneath the dock).
    testWidgets(
      'build_landscapeSplitViewportWithDockInset_capsWidthAndExtendsBehindDock',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1600, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
          configuration: const OpenfinThemeConfiguration(),
          brightness: Brightness.dark,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: darkTheme,
            home: const Scaffold(
              body: GlassDockInsetScope(
                bottomInset: 100,
                child: GlassSinglePaneScaffold(
                  centerContent: true,
                  child: Text('Expanded Landscape Content'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final Rect paneRect = tester.getRect(
          find.byType(GlassSurfaceWidget).first,
        );
        expect(
          paneRect.width,
          OpenfinSpacing.expandedMaxContentWidth -
              (OpenfinSpacing.extraLarge * 2),
        );
        expect(paneRect.bottom, 900.0 - OpenfinSpacing.small);
      },
    );

    // Context: GlassSinglePaneScaffold(centerContent: true) hosts tall content with a bottom action button inside GlassDockInsetScope(bottomInset: 100) on a short viewport (390x320).
    // Expected result: Scrolling to the bottom places the action button completely above the 100dp dock inset (buttonRect.bottom <= 320.0 - 100.0) and tapping it invokes its callback.
    testWidgets(
      'build_centerContentOnShortViewport_scrollsToExposeBottomActionAboveDock',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 320);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
          configuration: const OpenfinThemeConfiguration(),
          brightness: Brightness.dark,
        );
        int actionPressedCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: darkTheme,
            home: Scaffold(
              body: GlassDockInsetScope(
                bottomInset: 100,
                child: GlassSinglePaneScaffold(
                  centerContent: true,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const SizedBox(height: 360),
                      GlassActionButtonWidget(
                        label: 'Bottom Action',
                        onPressed: () {
                          actionPressedCount++;
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final ScrollableState scrollableState = tester.state<ScrollableState>(
          find.byType(Scrollable),
        );
        scrollableState.position.jumpTo(
          scrollableState.position.maxScrollExtent,
        );
        await tester.pumpAndSettle();

        final Finder actionButtonFinder = find.widgetWithText(
          GlassActionButtonWidget,
          'Bottom Action',
        );
        final Rect buttonRect = tester.getRect(actionButtonFinder);
        expect(buttonRect.bottom, lessThanOrEqualTo(320.0 - 100.0));

        await tester.tap(actionButtonFinder);
        await tester.pumpAndSettle();

        expect(actionPressedCount, 1);
      },
    );

    // Context: GlassSinglePaneScaffold renders with OpenfinThemeConfiguration(reducedTransparency: true).
    // Expected result: Renders cleanly with zero BackdropFilter widgets.
    testWidgets('build_reducedTransparencyEnabled_omitsBackdropFilter', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(
          reducedTransparency: true,
        ),
        brightness: Brightness.dark,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: darkTheme,
          home: const Scaffold(
            body: GlassDockInsetScope(
              bottomInset: 100,
              child: GlassSinglePaneScaffold(
                centerContent: true,
                child: Text('Reduced Transparency Content'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(BackdropFilter), findsNothing);
      expect(find.text('Reduced Transparency Content'), findsOneWidget);
    });
  });
}

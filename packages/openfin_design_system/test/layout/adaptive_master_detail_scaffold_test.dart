import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('AdaptiveMasterDetailScaffoldTest', () {
    // Context: On a compact viewport (390x844), user scrolls the Master list down, opens Detail, then taps Back.
    // Expected result: Compact Detail opens with a Back button while Master goes Offstage, and tapping Back restores Master at its exact scroll offset.
    testWidgets(
      'build_compactViewport_opensDetailWithBackButtonAndPreservesMasterScroll',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final ScrollController masterScrollController = ScrollController();
        addTearDown(masterScrollController.dispose);

        final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
          configuration: const OpenfinThemeConfiguration(),
          brightness: Brightness.dark,
        );
        bool isDetailOpen = false;
        int backPressedCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: darkTheme,
            home: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return Scaffold(
                  body: AdaptiveMasterDetailScaffold(
                    isDetailOpenOnCompact: isDetailOpen,
                    compactBackLabel: 'Back',
                    compactBackTooltip: 'Return to list',
                    compactDetailTitle: 'Selected Detail',
                    onCompactDetailClosed: () {
                      backPressedCount++;
                      setState(() {
                        isDetailOpen = false;
                      });
                    },
                    master: ListView.builder(
                      controller: masterScrollController,
                      itemCount: 30,
                      itemBuilder: (BuildContext itemContext, int itemIndex) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: OpenfinSpacing.small,
                            vertical: OpenfinSpacing.extraExtraSmall,
                          ),
                          child: GlassCardWidget(
                            onTap: () {
                              setState(() {
                                isDetailOpen = true;
                              });
                            },
                            child: Text('Master Item $itemIndex'),
                          ),
                        );
                      },
                    ),
                    detail: const Center(child: Text('Detail Body Content')),
                  ),
                );
              },
            ),
          ),
        );

        masterScrollController.jumpTo(220.0);
        await tester.pump();
        expect(masterScrollController.offset, 220.0);

        await tester.tap(find.text('Master Item 6'));
        await tester.pumpAndSettle();

        expect(find.text('Detail Body Content'), findsOneWidget);
        expect(find.text('Back'), findsOneWidget);
        expect(find.text('Selected Detail'), findsOneWidget);
        expect(find.text('Master Item 6'), findsNothing);

        await tester.tap(find.text('Back'));
        await tester.pumpAndSettle();

        expect(backPressedCount, 1);
        expect(find.text('Detail Body Content'), findsNothing);
        expect(find.text('Master Item 6'), findsOneWidget);
        expect(masterScrollController.offset, 220.0);
      },
    );

    // Context: AdaptiveMasterDetailScaffold renders at medium (800dp) and expanded (1280dp) widths.
    // Expected result: Displays Master and Detail side by side in a 38/62 split without a compact Back button.
    testWidgets(
      'build_mediumAndExpandedViewports_rendersSideBySideSplitWithoutBackButton',
      (WidgetTester tester) async {
        final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
          configuration: const OpenfinThemeConfiguration(),
          brightness: Brightness.dark,
        );

        const List<Size> splitViewportSizes = <Size>[
          Size(800, 900),
          Size(1280, 900),
        ];

        for (final Size viewportSize in splitViewportSizes) {
          tester.view.physicalSize = viewportSize;
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            MaterialApp(
              theme: darkTheme,
              home: Scaffold(
                body: AdaptiveMasterDetailScaffold(
                  isDetailOpenOnCompact: false,
                  compactBackLabel: 'Back',
                  compactBackTooltip: 'Return to list',
                  onCompactDetailClosed: () {},
                  master: const Center(
                    key: ValueKey<String>('split_master_content'),
                    child: Text('Master Pane'),
                  ),
                  detail: const Center(
                    key: ValueKey<String>('split_detail_content'),
                    child: Text('Detail Pane'),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Master Pane'), findsOneWidget);
          expect(find.text('Detail Pane'), findsOneWidget);
          expect(find.text('Back'), findsNothing);

          final double masterWidth = tester
              .getSize(
                find.byKey(const ValueKey<String>('split_master_content')),
              )
              .width;
          final double detailWidth = tester
              .getSize(
                find.byKey(const ValueKey<String>('split_detail_content')),
              )
              .width;
          expect(detailWidth, greaterThan(masterWidth));
          expect(
            masterWidth / (masterWidth + detailWidth),
            closeTo(0.38, 0.03),
          );
        }

        addTearDown(tester.view.reset);
      },
    );

    // Context: AdaptiveMasterDetailScaffold renders on a medium split viewport with detail set to null and an emptyDetail fallback supplied.
    // Expected result: Renders the emptyDetail fallback inside the right-hand Detail pane.
    testWidgets(
      'build_splitViewportWithNullDetail_rendersEmptyDetailFallback',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(840, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
          configuration: const OpenfinThemeConfiguration(),
          brightness: Brightness.dark,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: darkTheme,
            home: Scaffold(
              body: AdaptiveMasterDetailScaffold(
                isDetailOpenOnCompact: false,
                compactBackLabel: 'Back',
                compactBackTooltip: 'Return to list',
                onCompactDetailClosed: () {},
                master: const Center(child: Text('Master Pane')),
                detail: null,
                emptyDetail: const GlassEmptyStateWidget(
                  icon: Icons.inbox_outlined,
                  title: 'Nothing Selected',
                  message: 'Pick an item from the list.',
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Master Pane'), findsOneWidget);
        expect(find.text('Nothing Selected'), findsOneWidget);
        expect(find.text('Pick an item from the list.'), findsOneWidget);
      },
    );
  });
}

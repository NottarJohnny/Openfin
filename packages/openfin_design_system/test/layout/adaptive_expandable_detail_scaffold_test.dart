import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('AdaptiveExpandableDetailScaffoldTest', () {
    ThemeData buildDarkTheme() {
      return OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );
    }

    // Context: Landscape viewport (1024x720) with no item selected (detail is null).
    // Expected result: Renders Master full-width without any split detail pane or popup overlay.
    testWidgets('build_noSelection_rendersFullWidthOnLandscape', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1024, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildDarkTheme(),
          home: Scaffold(
            body: AdaptiveExpandableDetailScaffold(
              master: const Center(
                key: ValueKey<String>('expandable_master_content'),
                child: Text('Full-Width Grid'),
              ),
              detail: null,
              onCloseDetail: () {},
              closeDetailTooltip: 'Close details',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Full-Width Grid'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('expandable_split_detail_pane')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('expandable_compact_detail_popup')),
        findsNothing,
      );

      final double masterWidth = tester
          .getSize(
            find.byKey(const ValueKey<String>('expandable_master_content')),
          )
          .width;
      expect(masterWidth, greaterThan(900.0));

      final double paneBottomEdge = tester
          .getBottomRight(find.byType(GlassSurfaceWidget).first)
          .dy;
      expect(720.0 - paneBottomEdge, closeTo(OpenfinSpacing.small, 1.0));
    });

    // Context: Landscape viewport (1200x760) with an item selected.
    // Expected result: Renders a 38/62 split Master-Detail layout with a Close button that invokes onCloseDetail and returns to full width.
    testWidgets('build_itemSelectedLandscape_rendersSplitWithCloseButton', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      bool isSelected = true;
      int closeCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: buildDarkTheme(),
          home: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return Scaffold(
                body: AdaptiveExpandableDetailScaffold(
                  master: const Center(
                    key: ValueKey<String>('split_master_pane'),
                    child: Text('Master Grid'),
                  ),
                  detail: isSelected
                      ? const Center(
                          key: ValueKey<String>('split_detail_body'),
                          child: Text('Selected Item Detail'),
                        )
                      : null,
                  detailTitle: 'Item Preview',
                  closeDetailLabel: 'Close',
                  closeDetailTooltip: 'Close details',
                  onCloseDetail: () {
                    closeCount += 1;
                    setState(() {
                      isSelected = false;
                    });
                  },
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Master Grid'), findsOneWidget);
      expect(find.text('Selected Item Detail'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('expandable_split_detail_pane')),
        findsOneWidget,
      );

      final double masterWidth = tester
          .getSize(find.byKey(const ValueKey<String>('split_master_pane')))
          .width;
      final double detailWidth = tester
          .getSize(find.byKey(const ValueKey<String>('split_detail_body')))
          .width;
      expect(detailWidth, greaterThan(masterWidth));
      expect(masterWidth / (masterWidth + detailWidth), closeTo(0.38, 0.04));

      await tester.tap(find.byTooltip('Close details'));
      await tester.pumpAndSettle();

      expect(closeCount, 1);
      expect(find.text('Selected Item Detail'), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('expandable_split_detail_pane')),
        findsNothing,
      );
    });

    // Context: Portrait phone viewport (390x844) with Master scrolled down and an item selected.
    // Expected result: Opens a dismissible Glass popup over Master; tapping the barrier dismisses it while preserving Master's exact scroll offset.
    testWidgets(
      'build_itemSelectedPortrait_rendersDismissiblePopupPreservingMaster',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        tester.view.padding = const FakeViewPadding(bottom: 24.0);
        tester.view.viewPadding = const FakeViewPadding(bottom: 24.0);
        addTearDown(tester.view.reset);

        final ScrollController scrollController = ScrollController();
        addTearDown(scrollController.dispose);

        bool isSelected = false;
        int closeCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: buildDarkTheme(),
            home: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return Scaffold(
                  body: AdaptiveExpandableDetailScaffold(
                    master: ListView.builder(
                      controller: scrollController,
                      itemCount: 30,
                      itemBuilder: (BuildContext itemContext, int index) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: OpenfinSpacing.small,
                            vertical: OpenfinSpacing.extraExtraSmall,
                          ),
                          child: GlassCardWidget(
                            onTap: () {
                              setState(() {
                                isSelected = true;
                              });
                            },
                            child: Text('Poster $index'),
                          ),
                        );
                      },
                    ),
                    detail: isSelected
                        ? const Padding(
                            padding: EdgeInsets.all(OpenfinSpacing.medium),
                            child: Text('Portrait Detail Preview'),
                          )
                        : null,
                    detailTitle: 'Details',
                    closeDetailTooltip: 'Close details',
                    onCloseDetail: () {
                      closeCount += 1;
                      setState(() {
                        isSelected = false;
                      });
                    },
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        scrollController.jumpTo(180.0);
        await tester.pump();
        expect(scrollController.offset, 180.0);

        final double portraitPaneBottom = tester
            .getBottomRight(find.byType(GlassSurfaceWidget).first)
            .dy;
        expect(
          portraitPaneBottom,
          closeTo(844.0 - 24.0 - OpenfinSpacing.small, 1.0),
        );

        await tester.tap(find.text('Poster 5'));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('expandable_compact_detail_popup')),
          findsOneWidget,
        );
        expect(find.text('Portrait Detail Preview'), findsOneWidget);
        expect(scrollController.offset, 180.0);

        // Tap top-left corner of the barrier outside the centered popup.
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        expect(closeCount, 1);
        expect(find.text('Portrait Detail Preview'), findsNothing);
        expect(scrollController.offset, 180.0);
      },
    );
  });
}

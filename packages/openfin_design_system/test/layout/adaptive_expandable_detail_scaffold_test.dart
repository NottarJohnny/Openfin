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
      expect(720.0 - paneBottomEdge, closeTo(OpenfinSpacing.medium, 1.0));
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
        expect(portraitPaneBottom, closeTo(844.0 - OpenfinSpacing.small, 1.0));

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

    // Context: Landscape tablet viewport (1200x760) with detailPresentationMode set to popupAlways, a scrolled master list, and a non-null detailOriginGlobalRect.
    // Expected result: Keeps master full-width (> 1000dp) without a split pane, opens the centered popup, preserves master scroll offset, and dismisses cleanly via Close button and barrier tap.
    testWidgets(
      'build_popupAlwaysOnLandscape_rendersCenteredPopupAndPreservesFullWidthMaster',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 760);
        tester.view.devicePixelRatio = 1.0;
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
                    detailPresentationMode:
                        AdaptiveDetailPresentationMode.popupAlways,
                    detailOriginGlobalRect: isSelected
                        ? const Rect.fromLTWH(120, 180, 168, 252)
                        : null,
                    master: ListView.builder(
                      key: const ValueKey<String>('popup_always_master_list'),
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
                            child: Text('Carousel Row $index'),
                          ),
                        );
                      },
                    ),
                    detail: isSelected
                        ? const Center(
                            child: Text('Landscape Popup Detail Body'),
                          )
                        : null,
                    detailTitle: 'Media Details',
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

        scrollController.jumpTo(220.0);
        await tester.pump();
        expect(scrollController.offset, 220.0);

        await tester.tap(find.text('Carousel Row 6'));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('expandable_split_detail_pane')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('expandable_compact_detail_popup')),
          findsOneWidget,
        );
        expect(find.text('Landscape Popup Detail Body'), findsOneWidget);

        final double masterWidth = tester
            .getSize(
              find.byKey(const ValueKey<String>('popup_always_master_list')),
            )
            .width;
        expect(masterWidth, greaterThan(1000.0));
        expect(scrollController.offset, 220.0);

        // Dismiss via Close button.
        await tester.tap(find.byTooltip('Close details'));
        await tester.pumpAndSettle();

        expect(closeCount, 1);
        expect(
          find.byKey(const ValueKey<String>('expandable_compact_detail_popup')),
          findsNothing,
        );
        expect(scrollController.offset, 220.0);

        // Re-open and dismiss via barrier tap.
        await tester.tap(find.text('Carousel Row 6'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('expandable_compact_detail_popup')),
          findsOneWidget,
        );

        await tester.tapAt(const Offset(12, 12));
        await tester.pumpAndSettle();

        expect(closeCount, 2);
        expect(
          find.byKey(const ValueKey<String>('expandable_compact_detail_popup')),
          findsNothing,
        );
        expect(scrollController.offset, 220.0);
      },
    );

    // Context: AdaptiveExpandableDetailScaffold uses popupAlways with MediaQuery(disableAnimations: true) and a non-null detailOriginGlobalRect.
    // Expected result: Opens and closes the centered popup immediately with zero animation exceptions or layout overflows.
    testWidgets(
      'build_popupAlwaysReducedMotion_transitionsInstantlyWithoutOverflow',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 760);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        bool isSelected = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: buildDarkTheme(),
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(1200, 760),
                disableAnimations: true,
              ),
              child: StatefulBuilder(
                builder: (BuildContext context, StateSetter setState) {
                  return Scaffold(
                    body: AdaptiveExpandableDetailScaffold(
                      detailPresentationMode:
                          AdaptiveDetailPresentationMode.popupAlways,
                      detailOriginGlobalRect: isSelected
                          ? const Rect.fromLTWH(80, 120, 168, 252)
                          : null,
                      master: Center(
                        child: GlassActionButtonWidget(
                          label: 'Open Reduced Motion Detail',
                          onPressed: () {
                            setState(() {
                              isSelected = true;
                            });
                          },
                        ),
                      ),
                      detail: isSelected
                          ? const Center(child: Text('Reduced Motion Detail'))
                          : null,
                      closeDetailTooltip: 'Close details',
                      onCloseDetail: () {
                        setState(() {
                          isSelected = false;
                        });
                      },
                    ),
                  );
                },
              ),
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.text('Open Reduced Motion Detail'));
        await tester.pump();

        expect(
          find.byKey(const ValueKey<String>('expandable_compact_detail_popup')),
          findsOneWidget,
        );
        expect(find.text('Reduced Motion Detail'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byTooltip('Close details'));
        await tester.pump();

        expect(
          find.byKey(const ValueKey<String>('expandable_compact_detail_popup')),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );

    // Context: Portrait viewport transitions from closed detail to an open compact detail popup with animations enabled.
    // Expected result: Disables Master pane BackdropFilter while popup is open, keeps popup blur deferred mid-transition (0 BackdropFilters), and activates popup blur (1 BackdropFilter) once settled.
    testWidgets(
      'build_compactPopupTransition_disablesMasterBlurAndDefersPopupBlurUntilSettled',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        bool isDetailOpen = false;
        late StateSetter triggerSetState;

        await tester.pumpWidget(
          MaterialApp(
            theme: buildDarkTheme(),
            home: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                triggerSetState = setState;
                return Scaffold(
                  body: AdaptiveExpandableDetailScaffold(
                    master: const Center(child: Text('Master Catalog')),
                    detail: isDetailOpen
                        ? const Center(child: Text('Popup Detail Body'))
                        : null,
                    detailTitle: 'Details',
                    closeDetailTooltip: 'Close details',
                    onCloseDetail: () => setState(() => isDetailOpen = false),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Master pane alone uses 1 BackdropFilter when closed.
        expect(find.byType(BackdropFilter), findsOneWidget);

        // Open compact popup and advance mid-transition before completion.
        triggerSetState(() => isDetailOpen = true);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        // Master blur is disabled and popup blur is still deferred mid-morph.
        final GlassSurfaceWidget masterSurfaceDuringPopup = tester
            .widget<GlassSurfaceWidget>(find.byType(GlassSurfaceWidget).first);
        expect(masterSurfaceDuringPopup.enableBlur, isFalse);
        expect(find.byType(BackdropFilter), findsNothing);

        // Once settled, popup enables its BackdropFilter while Master stays unblurred (1 total).
        await tester.pumpAndSettle();
        expect(find.byType(BackdropFilter), findsOneWidget);
      },
    );

    // Context: Canonical 960x540 TV viewport uses AdaptiveDetailPresentationMode.fullscreen with a selected detail widget.
    // Expected result: Renders fullscreen detail pane instead of a 38/62 split or compact popup, keeps Master Offstage with blur disabled, and maintains <= 1 BackdropFilter inside the scaffold.
    testWidgets(
      'build_fullscreenModeOn960x540_rendersFullscreenDetailInsteadOfSplit',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(960, 540);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          OpenfinLayoutScope(
            formFactor: OpenfinFormFactor.tv,
            defaultMediaDetailMode: AdaptiveDetailPresentationMode.fullscreen,
            child: MaterialApp(
              theme: buildDarkTheme(),
              home: Scaffold(
                body: AdaptiveExpandableDetailScaffold(
                  detailPresentationMode:
                      AdaptiveDetailPresentationMode.fullscreen,
                  master: const Center(
                    key: ValueKey<String>('tv_master_grid'),
                    child: Text('TV Master Grid'),
                  ),
                  detail: const Center(
                    key: ValueKey<String>('tv_fullscreen_detail_body'),
                    child: Text('TV Fullscreen Detail'),
                  ),
                  detailTitle: 'Interstellar',
                  closeDetailTooltip: 'Close details',
                  onCloseDetail: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const ValueKey<String>('expandable_fullscreen_detail_pane'),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('expandable_split_detail_pane')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('expandable_compact_detail_popup')),
          findsNothing,
        );
        expect(find.text('TV Fullscreen Detail'), findsOneWidget);

        final Offstage masterOffstage = tester.widget<Offstage>(
          find
              .ancestor(
                of: find.byKey(
                  const ValueKey<String>('tv_master_grid'),
                  skipOffstage: false,
                ),
                matching: find.byType(Offstage),
              )
              .first,
        );
        expect(masterOffstage.offstage, isTrue);

        // Only the fullscreen detail surface paints a BackdropFilter (Master blur is off).
        expect(find.byType(BackdropFilter), findsOneWidget);
      },
    );

    // Context: User focuses a specific card in Master, opens fullscreen detail on TV, and closes detail.
    // Expected result: Opening detail transfers focus into fullscreen detail; closing detail deterministically restores focus back to the exact originating master FocusNode.
    testWidgets('closeDetail_fullscreenMode_restoresFocusToOriginatingControl', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(960, 540);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final FocusNode cardOneNode = FocusNode(debugLabel: 'card_1');
      final FocusNode cardTwoNode = FocusNode(debugLabel: 'card_2');
      final FocusNode detailActionNode = FocusNode(debugLabel: 'detail_action');
      addTearDown(cardOneNode.dispose);
      addTearDown(cardTwoNode.dispose);
      addTearDown(detailActionNode.dispose);

      bool isDetailOpen = false;

      await tester.pumpWidget(
        OpenfinLayoutScope(
          formFactor: OpenfinFormFactor.tv,
          defaultMediaDetailMode: AdaptiveDetailPresentationMode.fullscreen,
          child: MaterialApp(
            theme: buildDarkTheme(),
            home: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return Scaffold(
                  body: AdaptiveExpandableDetailScaffold(
                    detailPresentationMode:
                        AdaptiveDetailPresentationMode.fullscreen,
                    master: Row(
                      children: <Widget>[
                        GlassActionButtonWidget(
                          label: 'Card 1',
                          focusNode: cardOneNode,
                          onPressed: () {},
                        ),
                        const SizedBox(width: OpenfinSpacing.small),
                        GlassActionButtonWidget(
                          label: 'Card 2',
                          focusNode: cardTwoNode,
                          onPressed: () {
                            setState(() {
                              isDetailOpen = true;
                            });
                          },
                        ),
                      ],
                    ),
                    detail: isDetailOpen
                        ? Center(
                            child: GlassActionButtonWidget(
                              label: 'Play Movie',
                              focusNode: detailActionNode,
                              autofocus: true,
                              onPressed: () {},
                            ),
                          )
                        : null,
                    detailTitle: 'Card 2 Details',
                    closeDetailTooltip: 'Close details',
                    onCloseDetail: () {
                      setState(() {
                        isDetailOpen = false;
                      });
                    },
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Focus Card 2 and open fullscreen detail.
      cardTwoNode.requestFocus();
      await tester.pumpAndSettle();
      expect(cardTwoNode.hasFocus, isTrue);

      await tester.tap(find.text('Card 2'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('expandable_fullscreen_detail_pane')),
        findsOneWidget,
      );
      expect(cardTwoNode.hasFocus, isFalse);

      // Close detail via Close button -> focus restores deterministically to Card 2.
      await tester.tap(find.byTooltip('Close details'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('expandable_fullscreen_detail_pane')),
        findsNothing,
      );
      expect(cardTwoNode.hasFocus, isTrue);
    });

    // Context: Fullscreen detail opens without any autofocus: true descendant, and when closing detail the originating master card has been replaced so fallback focus must land inside Master.
    // Expected result: Opening fullscreen detail focuses an interactive descendant (not a bare FocusScopeNode); closing detail after originating node disposal also focuses an interactive descendant inside Master rather than a bare FocusScopeNode.
    testWidgets(
      'openAndCloseFullscreenDetail_withoutAutofocus_focusesInteractiveDescendants',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(960, 540);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        bool isDetailOpen = false;
        bool removeOriginalCard = false;
        final FocusNode transientCardNode = FocusNode(
          debugLabel: 'transient_card',
        );
        final FocusNode survivingCardNode = FocusNode(
          debugLabel: 'surviving_card',
        );
        addTearDown(transientCardNode.dispose);
        addTearDown(survivingCardNode.dispose);

        await tester.pumpWidget(
          OpenfinLayoutScope(
            formFactor: OpenfinFormFactor.tv,
            defaultMediaDetailMode: AdaptiveDetailPresentationMode.fullscreen,
            child: MaterialApp(
              theme: buildDarkTheme(),
              home: StatefulBuilder(
                builder: (BuildContext context, StateSetter setState) {
                  return Scaffold(
                    body: AdaptiveExpandableDetailScaffold(
                      detailPresentationMode:
                          AdaptiveDetailPresentationMode.fullscreen,
                      master: Row(
                        children: <Widget>[
                          if (!removeOriginalCard)
                            GlassActionButtonWidget(
                              key: const ValueKey<String>('transient_card_btn'),
                              label: 'Transient Card',
                              focusNode: transientCardNode,
                              onPressed: () {
                                setState(() {
                                  isDetailOpen = true;
                                  removeOriginalCard = true;
                                });
                              },
                            ),
                          GlassActionButtonWidget(
                            key: const ValueKey<String>('surviving_card_btn'),
                            label: 'Surviving Card',
                            focusNode: survivingCardNode,
                            onPressed: () {},
                          ),
                        ],
                      ),
                      detail: isDetailOpen
                          ? Center(
                              child: GlassActionButtonWidget(
                                label: 'Watch Now',
                                onPressed: () {},
                              ),
                            )
                          : null,
                      detailTitle: 'Interstellar',
                      closeDetailTooltip: 'Close details',
                      onCloseDetail: () {
                        setState(() {
                          isDetailOpen = false;
                        });
                      },
                    ),
                  );
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        transientCardNode.requestFocus();
        await tester.pumpAndSettle();
        expect(transientCardNode.hasFocus, isTrue);

        // Open fullscreen detail (which has NO autofocus: true children).
        await tester.tap(find.text('Transient Card'));
        await tester.pumpAndSettle();

        final FocusNode? detailFocus = FocusManager.instance.primaryFocus;
        expect(detailFocus, isNotNull);
        expect(detailFocus, isNot(isA<FocusScopeNode>()));

        // Close detail when the originating card is gone -> fallback focuses Surviving Card, not bare scope.
        await tester.tap(find.byTooltip('Close details'));
        await tester.pumpAndSettle();

        final FocusNode? restoredFocus = FocusManager.instance.primaryFocus;
        expect(restoredFocus, isNotNull);
        expect(restoredFocus, isNot(isA<FocusScopeNode>()));
        expect(survivingCardNode.hasFocus, isTrue);
      },
    );
  });
}

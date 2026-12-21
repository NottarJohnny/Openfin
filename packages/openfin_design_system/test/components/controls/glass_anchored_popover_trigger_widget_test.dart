import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

final class _TestRouterDelegate extends RouterDelegate<Object>
    with ChangeNotifier, PopNavigatorRouterDelegateMixin<Object> {
  _TestRouterDelegate({required this.pageBuilder});

  final WidgetBuilder pageBuilder;

  @override
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return Navigator(
      key: navigatorKey,
      pages: <Page<Object?>>[
        MaterialPage<void>(child: Builder(builder: pageBuilder)),
      ],
      onDidRemovePage: (Page<Object?> page) {},
    );
  }

  @override
  Future<void> setNewRoutePath(Object configuration) async {}
}

final class _TestRouteInformationParser extends RouteInformationParser<Object> {
  @override
  Future<Object> parseRouteInformation(
    RouteInformation routeInformation,
  ) async {
    return const Object();
  }
}

void main() {
  group('GlassAnchoredPopoverTriggerWidgetTest', () {
    Widget buildHarness({
      required Widget child,
      bool reducedTransparency = false,
      double dockBottomInset = 84.0,
    }) {
      return MaterialApp(
        theme: OpenfinThemeBuilder.buildThemeData(
          configuration: OpenfinThemeConfiguration(
            reducedTransparency: reducedTransparency,
          ),
          brightness: Brightness.dark,
        ),
        home: Scaffold(
          body: GlassDockInsetScope(bottomInset: dockBottomInset, child: child),
        ),
      );
    }

    // Context: GlassAnchoredPopoverTriggerWidget is mounted near the top of the viewport in its closed state, then tapped.
    // Expected result: Mounts zero BackdropFilter layers while closed, opens downward when tapped, invokes item callback, and closes automatically.
    testWidgets('tapTrigger_nearTopOfViewport_opensDownwardAndSelectsItem', (
      WidgetTester tester,
    ) async {
      bool selectedWatched = false;
      final List<GlassPopoverMenuItemData> items = <GlassPopoverMenuItemData>[
        GlassPopoverMenuItemData(
          id: 'mark_watched',
          label: 'Mark as watched',
          icon: Icons.check_circle_rounded,
          onSelected: () {
            selectedWatched = true;
          },
        ),
        GlassPopoverMenuItemData(
          id: 'restart',
          label: 'Restart from beginning',
          icon: Icons.replay_rounded,
          onSelected: () {},
        ),
      ];

      await tester.pumpWidget(
        buildHarness(
          child: Align(
            alignment: Alignment.topRight,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: GlassAnchoredPopoverTriggerWidget(
                items: items,
                triggerBuilder:
                    (
                      BuildContext context,
                      VoidCallback togglePopover,
                      bool isOpen,
                    ) {
                      return GlassIconActionButtonWidget(
                        key: const ValueKey<String>('popover_trigger'),
                        icon: Icons.more_vert_rounded,
                        tooltip: 'More options',
                        isActive: isOpen,
                        onPressed: togglePopover,
                      );
                    },
              ),
            ),
          ),
        ),
      );

      // Closed state must mount zero BackdropFilter layers.
      expect(find.byType(BackdropFilter), findsNothing);
      expect(
        find.byKey(
          const ValueKey<String>('glass_anchored_popover_surface_downward'),
        ),
        findsNothing,
      );

      await tester.tap(find.byKey(const ValueKey<String>('popover_trigger')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(
          const ValueKey<String>('glass_anchored_popover_surface_downward'),
        ),
        findsOneWidget,
      );
      expect(find.byType(BackdropFilter), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('glass_popover_item_mark_watched')),
      );
      await tester.pumpAndSettle();

      expect(selectedWatched, isTrue);
      expect(
        find.byKey(
          const ValueKey<String>('glass_anchored_popover_surface_downward'),
        ),
        findsNothing,
      );
      expect(find.byType(BackdropFilter), findsNothing);
    });

    // Context: Trigger is positioned near the bottom of the viewport above the Floating Glass Dock (84dp bottom inset).
    // Expected result: Opening the popover automatically flips upward to clear the Floating Glass Dock without clipping.
    testWidgets(
      'tapTrigger_nearBottomAboveDock_flipsUpwardToClearFloatingGlassDock',
      (WidgetTester tester) async {
        final List<GlassPopoverMenuItemData> items = <GlassPopoverMenuItemData>[
          GlassPopoverMenuItemData(
            id: 'mark_watched',
            label: 'Mark as watched',
            onSelected: () {},
          ),
          GlassPopoverMenuItemData(
            id: 'restart',
            label: 'Restart from beginning',
            onSelected: () {},
          ),
        ];

        await tester.pumpWidget(
          buildHarness(
            dockBottomInset: 96,
            child: Align(
              alignment: Alignment.bottomRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 24, bottom: 100),
                child: GlassAnchoredPopoverTriggerWidget(
                  items: items,
                  triggerBuilder:
                      (
                        BuildContext context,
                        VoidCallback togglePopover,
                        bool isOpen,
                      ) {
                        return GlassIconActionButtonWidget(
                          key: const ValueKey<String>('bottom_trigger'),
                          icon: Icons.more_vert_rounded,
                          tooltip: 'More options',
                          onPressed: togglePopover,
                        );
                      },
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byKey(const ValueKey<String>('bottom_trigger')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const ValueKey<String>('glass_anchored_popover_surface_upward'),
          ),
          findsOneWidget,
        );
        expect(find.text('Mark as watched'), findsOneWidget);
        expect(find.text('Restart from beginning'), findsOneWidget);
      },
    );

    // Context: Reduced Transparency mode is enabled and an external controller opens the popover, then the barrier is tapped.
    // Expected result: Popover renders cleanly with zero BackdropFilter layers and dismisses when tapping outside on the barrier.
    testWidgets(
      'open_reducedTransparencyAndBarrierDismiss_mountsZeroBackdropFilters',
      (WidgetTester tester) async {
        final GlassAnchoredPopoverController controller =
            GlassAnchoredPopoverController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildHarness(
            reducedTransparency: true,
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: GlassAnchoredPopoverTriggerWidget(
                  controller: controller,
                  items: <GlassPopoverMenuItemData>[
                    GlassPopoverMenuItemData(
                      id: 'toggle',
                      label: 'Mark as watched',
                      onSelected: () {},
                    ),
                  ],
                  triggerBuilder:
                      (
                        BuildContext context,
                        VoidCallback togglePopover,
                        bool isOpen,
                      ) {
                        return GlassIconActionButtonWidget(
                          icon: Icons.more_vert_rounded,
                          tooltip: 'More options',
                          onPressed: togglePopover,
                        );
                      },
                ),
              ),
            ),
          ),
        );

        controller.open();
        await tester.pumpAndSettle();

        expect(find.text('Mark as watched'), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);

        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        expect(find.text('Mark as watched'), findsNothing);
      },
    );

    // Context: Anchored popover is opened from a focused trigger button inside a Router + PopScope detail host, then dismissed via D-Pad goBack, Escape, and Android system BACK.
    // Expected result: Each BACK press dismisses strictly the popover without leaking to the underlying PopScope, restores focus to the originating trigger FocusNode, and allows subsequent BACK presses after dismissal to reach the underlying PopScope.
    testWidgets(
      'dismissWithBackOrEscape_whileOpen_consumesBackAndRestoresTriggerFocus',
      (WidgetTester tester) async {
        final FocusNode triggerFocusNode = FocusNode(
          debugLabel: 'popover_trigger_node',
        );
        final RootBackButtonDispatcher backButtonDispatcher =
            RootBackButtonDispatcher();
        int underlyingPopScopeBackCalls = 0;

        final _TestRouterDelegate routerDelegate = _TestRouterDelegate(
          pageBuilder: (BuildContext pageContext) {
            return PopScope(
              canPop: false,
              onPopInvokedWithResult: (bool didPop, Object? result) {
                if (!didPop) {
                  underlyingPopScopeBackCalls += 1;
                }
              },
              child: Scaffold(
                body: GlassDockInsetScope(
                  bottomInset: 0.0,
                  child: Align(
                    alignment: Alignment.topRight,
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: GlassAnchoredPopoverTriggerWidget(
                        items: <GlassPopoverMenuItemData>[
                          GlassPopoverMenuItemData(
                            id: 'audio_track',
                            label: 'English 5.1',
                            onSelected: () {},
                          ),
                          GlassPopoverMenuItemData(
                            id: 'subtitle_track',
                            label: 'French',
                            onSelected: () {},
                          ),
                        ],
                        triggerBuilder:
                            (
                              BuildContext context,
                              VoidCallback togglePopover,
                              bool isOpen,
                            ) {
                              return GlassIconActionButtonWidget(
                                key: const ValueKey<String>(
                                  'router_popover_trigger',
                                ),
                                focusNode: triggerFocusNode,
                                icon: Icons.more_vert_rounded,
                                tooltip: 'More options',
                                isActive: isOpen,
                                onPressed: togglePopover,
                              );
                            },
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
        addTearDown(triggerFocusNode.dispose);
        addTearDown(routerDelegate.dispose);

        await tester.pumpWidget(
          OpenfinLayoutScope(
            formFactor: OpenfinFormFactor.tv,
            child: MaterialApp.router(
              theme: OpenfinThemeBuilder.buildThemeData(
                configuration: const OpenfinThemeConfiguration(),
                brightness: Brightness.dark,
              ),
              routerDelegate: routerDelegate,
              routeInformationParser: _TestRouteInformationParser(),
              backButtonDispatcher: backButtonDispatcher,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Focus trigger, open via SELECT, dismiss via LogicalKeyboardKey.goBack.
        triggerFocusNode.requestFocus();
        await tester.pumpAndSettle();
        expect(triggerFocusNode.hasFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(find.text('English 5.1'), findsOneWidget);
        expect(triggerFocusNode.hasFocus, isFalse);

        await tester.sendKeyDownEvent(
          LogicalKeyboardKey.goBack,
          physicalKey: PhysicalKeyboardKey.escape,
          platform: 'web',
        );
        await tester.sendKeyUpEvent(
          LogicalKeyboardKey.goBack,
          physicalKey: PhysicalKeyboardKey.escape,
          platform: 'web',
        );
        await tester.pumpAndSettle();

        expect(find.text('English 5.1'), findsNothing);
        expect(underlyingPopScopeBackCalls, 0);
        expect(triggerFocusNode.hasFocus, isTrue);

        // 2. Re-open and dismiss via LogicalKeyboardKey.escape.
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(find.text('English 5.1'), findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();

        expect(find.text('English 5.1'), findsNothing);
        expect(underlyingPopScopeBackCalls, 0);
        expect(triggerFocusNode.hasFocus, isTrue);

        // 3. Re-open and dismiss via Android system BACK (BackButtonDispatcher).
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(find.text('English 5.1'), findsOneWidget);

        await backButtonDispatcher.didPopRoute();
        await tester.pumpAndSettle();

        expect(find.text('English 5.1'), findsNothing);
        expect(underlyingPopScopeBackCalls, 0);
        expect(triggerFocusNode.hasFocus, isTrue);

        // 4. With popover closed, system BACK reaches the underlying PopScope cleanly.
        await backButtonDispatcher.didPopRoute();
        await tester.pumpAndSettle();
        expect(underlyingPopScopeBackCalls, 1);
      },
    );
  });
}

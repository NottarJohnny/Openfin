import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('PlayerAnchoredPopoverMenuWidgetTest', () {
    // Context: PlayerAnchoredPopoverMenuWidget is anchored to a bottom-right trigger button via a shared LayerLink.
    // Expected result: The popover's bottom-right corner aligns horizontally with the trigger button's top-right corner and sits directly above it.
    testWidgets(
      'build_anchoredToTrigger_alignsBottomRightToTriggerTopRightAboveButton',
      (WidgetTester tester) async {
        final LayerLink anchorLink = LayerLink();
        const Key triggerKey = Key('popover_trigger_button');
        const Key popoverTitleKey = Key('popover_surface_marker');

        final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
          configuration: const OpenfinThemeConfiguration(),
          brightness: Brightness.dark,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: darkTheme,
            home: Scaffold(
              body: SizedBox(
                width: 800,
                height: 400,
                child: Stack(
                  children: <Widget>[
                    Positioned(
                      right: 48,
                      bottom: 24,
                      child: CompositedTransformTarget(
                        link: anchorLink,
                        child: const SizedBox(
                          key: triggerKey,
                          width: 44,
                          height: 44,
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: PlayerAnchoredPopoverMenuWidget(
                        key: popoverTitleKey,
                        anchorLink: anchorLink,
                        title: 'Subtitles',
                        options: <PlayerHudPopoverOptionData>[
                          PlayerHudPopoverOptionData(
                            id: 'off',
                            label: 'Off',
                            isSelected: true,
                            onSelected: () {},
                          ),
                          PlayerHudPopoverOptionData(
                            id: 'fr',
                            label: 'French',
                            isSelected: false,
                            onSelected: () {},
                          ),
                        ],
                        onDismiss: () {},
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final Rect triggerRect = tester.getRect(find.byKey(triggerKey));
        final Rect popoverRect = tester.getRect(
          find.byType(GlassSurfaceWidget),
        );

        expect(popoverRect.right, closeTo(triggerRect.right, 1.0));
        expect(popoverRect.bottom, lessThan(triggerRect.top));
        expect(
          triggerRect.top - popoverRect.bottom,
          closeTo(OpenfinSpacing.extraSmall, 1.0),
        );
      },
    );
  });
}

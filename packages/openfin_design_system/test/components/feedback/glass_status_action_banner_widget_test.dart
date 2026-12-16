import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('GlassStatusActionBannerWidgetTest', () {
    Widget buildHarness({required Widget child, required double width}) {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );

      return MaterialApp(
        theme: darkTheme,
        home: Scaffold(
          body: Center(
            child: SizedBox(width: width, child: child),
          ),
        ),
      );
    }

    // Context: GlassStatusActionBannerWidget renders with a positive status tone and a trailing action button across wide and narrow widths.
    // Expected result: Renders zero BackdropFilter layers, displays the status badge and summary text without overflow, and invokes onActionPressed.
    testWidgets('build_withTrailingAction_rendersSemanticToneAndTriggersAction', (
      WidgetTester tester,
    ) async {
      int actionPressCount = 0;

      for (final double containerWidth in <double>[640.0, 320.0]) {
        await tester.pumpWidget(
          buildHarness(
            width: containerWidth,
            child: GlassStatusActionBannerWidget(
              statusLabel: 'VPN (WireGuard) • Connected',
              summaryText:
                  'Traffic routes exclusively through your encrypted WireGuard tunnel.',
              tone: GlassStatusTone.positive,
              icon: Icons.shield_rounded,
              actionLabel: 'Manage Network & VPN',
              onActionPressed: () {
                actionPressCount++;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('VPN (WireGuard) • Connected'), findsOneWidget);
        expect(
          find.text(
            'Traffic routes exclusively through your encrypted WireGuard tunnel.',
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(GlassStatusActionBannerWidget),
            matching: find.byType(BackdropFilter),
          ),
          findsNothing,
        );

        await tester.tap(find.text('Manage Network & VPN'));
        await tester.pumpAndSettle();
      }

      expect(actionPressCount, 2);
    });
  });
}

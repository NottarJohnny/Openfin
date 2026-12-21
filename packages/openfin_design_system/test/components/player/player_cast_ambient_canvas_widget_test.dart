import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('PlayerCastAmbientCanvasWidgetTest', () {
    Widget wrapWithTheme(Widget child, {bool reducedTransparency = false}) {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: OpenfinThemeConfiguration(
          reducedTransparency: reducedTransparency,
        ),
        brightness: Brightness.dark,
      );
      return MaterialApp(
        theme: darkTheme,
        home: Scaffold(body: SizedBox(width: 840, height: 390, child: child)),
      );
    }

    // Context: PlayerCastAmbientCanvasWidget is rendered in normal Glass mode and then in Reduced Transparency mode.
    // Expected result: Displays the casting status pill with the connected receiver name, mounts 1 BackdropFilter in normal mode, and mounts zero BackdropFilter layers under Reduced Transparency.
    testWidgets(
      'build_rendersStatusPillWithDeviceNameAndRespectsReducedTransparency',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          wrapWithTheme(
            const PlayerCastAmbientCanvasWidget(
              castingStatusLabel: 'Casting to Living Room TV',
            ),
          ),
        );

        expect(find.text('Casting to Living Room TV'), findsOneWidget);
        expect(find.byIcon(Icons.cast_connected_rounded), findsWidgets);
        expect(find.byType(BackdropFilter), findsOneWidget);

        await tester.pumpWidget(
          wrapWithTheme(
            const PlayerCastAmbientCanvasWidget(
              castingStatusLabel: 'Casting to Living Room TV',
            ),
            reducedTransparency: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Casting to Living Room TV'), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);
      },
    );

    // Context: PlayerCastAmbientCanvasWidget renders with both a VPN relay badge and an iOS foreground info banner.
    // Expected result: Renders both the GlassStatusBadgeWidget and GlassCompactNoticeStripWidget while keeping total BackdropFilter layers <= 1.
    testWidgets('build_withVpnBadgeAndInfoBanner_rendersBothWithinBlurBudget', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const PlayerCastAmbientCanvasWidget(
            castingStatusLabel: 'Casting to Living Room TV',
            vpnRelayBadgeLabel: 'Relaying via VPN',
            infoBannerMessage:
                'Keep Openfin open in the foreground while casting over VPN.',
          ),
        ),
      );

      expect(find.text('Casting to Living Room TV'), findsOneWidget);
      expect(find.text('Relaying via VPN'), findsOneWidget);
      expect(
        find.text(
          'Keep Openfin open in the foreground while casting over VPN.',
        ),
        findsOneWidget,
      );
      expect(find.byType(GlassStatusBadgeWidget), findsOneWidget);
      expect(find.byType(GlassCompactNoticeStripWidget), findsOneWidget);
      final int blurLayerCount = tester
          .widgetList<BackdropFilter>(find.byType(BackdropFilter))
          .length;
      expect(blurLayerCount, lessThanOrEqualTo(1));
    });
  });
}

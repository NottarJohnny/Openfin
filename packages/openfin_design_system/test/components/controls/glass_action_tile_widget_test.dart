import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('GlassActionTileWidgetTest', () {
    Widget buildHarness(Widget child) {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );

      return MaterialApp(
        theme: darkTheme,
        home: Scaffold(body: Center(child: child)),
      );
    }

    // Context: GlassActionTileWidget renders in both enabled (non-null onTap) and disabled (null onTap) states.
    // Expected result: Uses zero BackdropFilter layers, enforces >= 48dp touch height, invokes onTap when enabled, and dims opacity when disabled.
    testWidgets(
      'build_enabledAndDisabledStates_rendersZeroBlurAndInvokesCallback',
      (WidgetTester tester) async {
        int tapCount = 0;

        await tester.pumpWidget(
          buildHarness(
            GlassActionTileWidget(
              icon: Icons.upload_file_rounded,
              title: 'Import .conf File',
              subtitle: 'Load a standard wg-quick configuration into memory',
              onTap: () {
                tapCount++;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Import .conf File'), findsOneWidget);
        expect(
          find.text('Load a standard wg-quick configuration into memory'),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(GlassActionTileWidget),
            matching: find.byType(BackdropFilter),
          ),
          findsNothing,
        );
        expect(
          tester.getSize(find.byType(GlassActionTileWidget)).height,
          greaterThanOrEqualTo(OpenfinSpacing.minimumTouchTarget),
        );

        await tester.tap(find.byType(GlassActionTileWidget));
        await tester.pumpAndSettle();
        expect(tapCount, 1);

        await tester.pumpWidget(
          buildHarness(
            const GlassActionTileWidget(
              icon: Icons.qr_code_scanner_rounded,
              title: 'Scan QR Code',
              subtitle: 'Camera unavailable on this device',
              showTrailingChevron: false,
              onTap: null,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final Opacity disabledOpacity = tester.widget<Opacity>(
          find.descendant(
            of: find.byType(GlassActionTileWidget),
            matching: find.byType(Opacity),
          ),
        );
        expect(disabledOpacity.opacity, closeTo(0.45, 0.001));
        expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);

        await tester.tap(find.byType(GlassActionTileWidget));
        await tester.pumpAndSettle();
        expect(tapCount, 1);
      },
    );
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('GlassQrCodeCardWidgetTest', () {
    // Context: GlassQrCodeCardWidget receives a valid LAN pairing URL and optional caption under standard Dark Cinema theme.
    // Expected result: Renders a GlassQrCodePainter inside an opaque #FFFFFF quiet-zone box with #000000 modules, displays caption, and consumes zero BackdropFilter layers.
    testWidgets('build_validData_rendersQrPainterWithOpaqueQuietZone', (
      WidgetTester tester,
    ) async {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );
      const String sampleUrl =
          'http://192.168.1.42:54321/pair/0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';

      await tester.pumpWidget(
        MaterialApp(
          theme: darkTheme,
          home: const Scaffold(
            body: Center(
              child: GlassQrCodeCardWidget(
                data: sampleUrl,
                size: 200.0,
                caption: 'Scan with your phone',
                semanticsLabel: 'Companion pairing QR code',
              ),
            ),
          ),
        ),
      );

      expect(find.byType(BackdropFilter), findsNothing);
      expect(find.text('Scan with your phone'), findsOneWidget);

      final Finder customPaintFinder = find.descendant(
        of: find.byType(GlassQrCodeCardWidget),
        matching: find.byWidgetPredicate(
          (Widget widget) =>
              widget is CustomPaint && widget.painter is GlassQrCodePainter,
        ),
      );
      expect(customPaintFinder, findsOneWidget);

      final CustomPaint customPaint = tester.widget<CustomPaint>(
        customPaintFinder,
      );
      final GlassQrCodePainter painter =
          customPaint.painter! as GlassQrCodePainter;
      expect(painter.encodedData, sampleUrl);
      expect(painter.quietZoneModules, 4);
      expect(
        painter.backgroundColor,
        GlassQrCodePainter.opaqueWhiteQuietZoneColor,
      );
      expect(painter.moduleColor, GlassQrCodePainter.opaqueBlackModuleColor);

      final Finder qrPlateFinder = find.descendant(
        of: find.byType(GlassQrCodeCardWidget),
        matching: find.byWidgetPredicate(
          (Widget widget) =>
              widget is DecoratedBox &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).color ==
                  GlassQrCodePainter.opaqueWhiteQuietZoneColor,
        ),
      );
      expect(qrPlateFinder, findsOneWidget);
    });

    // Context: GlassQrCodeCardWidget renders with Reduced Transparency enabled and OS highContrast active.
    // Expected result: Preserves the opaque #FFFFFF quiet zone and #000000 module contrast with zero BackdropFilter layers.
    testWidgets('build_reducedTransparency_preservesHighContrastQrSurface', (
      WidgetTester tester,
    ) async {
      final ThemeData reducedDarkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(
          reducedTransparency: true,
        ),
        brightness: Brightness.dark,
      );

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(highContrast: true),
          child: MaterialApp(
            theme: reducedDarkTheme,
            home: const Scaffold(
              body: Center(
                child: GlassQrCodeCardWidget(
                  data: 'http://192.168.1.42:54321/pair/abcd',
                  size: 180.0,
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.byType(BackdropFilter), findsNothing);
      final CustomPaint customPaint = tester.widget<CustomPaint>(
        find.descendant(
          of: find.byType(GlassQrCodeCardWidget),
          matching: find.byWidgetPredicate(
            (Widget widget) =>
                widget is CustomPaint && widget.painter is GlassQrCodePainter,
          ),
        ),
      );
      final GlassQrCodePainter painter =
          customPaint.painter! as GlassQrCodePainter;
      expect(painter.backgroundColor, const Color(0xFFFFFFFF));
      expect(painter.moduleColor, const Color(0xFF000000));
    });
  });
}

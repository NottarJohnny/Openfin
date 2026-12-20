import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('GlassCompactNoticeStripWidgetTest', () {
    Widget wrapWithTheme(Widget child, {bool reducedTransparency = false}) {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: OpenfinThemeConfiguration(
          reducedTransparency: reducedTransparency,
        ),
        brightness: Brightness.dark,
      );
      return MaterialApp(
        theme: darkTheme,
        home: Scaffold(body: Center(child: child)),
      );
    }

    // Context: GlassCompactNoticeStripWidget renders in standard translucent Glass mode with an info message.
    // Expected result: Displays the message and leading icon while mounting zero BackdropFilter layers and retaining a subtle translucent inner highlight gradient.
    testWidgets('build_rendersMessageWithZeroBackdropFilter', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const GlassCompactNoticeStripWidget(
            message: 'Keep Openfin open in the foreground while casting.',
          ),
        ),
      );

      expect(
        find.text('Keep Openfin open in the foreground while casting.'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.info_outline_rounded), findsOneWidget);
      expect(find.byType(BackdropFilter), findsNothing);

      final DecoratedBox surfaceDecoratedBox = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(ClipRRect),
          matching: find.byType(DecoratedBox),
        ),
      );
      final BoxDecoration boxDecoration =
          surfaceDecoratedBox.decoration as BoxDecoration;
      expect(boxDecoration.gradient, isNotNull);
    });

    // Context: GlassCompactNoticeStripWidget renders when Reduced Transparency accessibility mode is active.
    // Expected result: Mounts zero BackdropFilter layers, switches to a fully opaque fill (alpha == 1.0), and omits the translucent highlight gradient.
    testWidgets('build_reducedTransparencyMode_rendersOpaqueWithoutBlur', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const GlassCompactNoticeStripWidget(
            message: 'Keep Openfin open in the foreground while casting.',
            tone: GlassStatusTone.warning,
            icon: Icons.warning_amber_rounded,
          ),
          reducedTransparency: true,
        ),
      );

      expect(
        find.text('Keep Openfin open in the foreground while casting.'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
      expect(find.byType(BackdropFilter), findsNothing);

      final DecoratedBox surfaceDecoratedBox = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(ClipRRect),
          matching: find.byType(DecoratedBox),
        ),
      );
      final BoxDecoration boxDecoration =
          surfaceDecoratedBox.decoration as BoxDecoration;
      expect(boxDecoration.color?.a, closeTo(1.0, 0.001));
      expect(boxDecoration.gradient, isNull);
    });
  });
}

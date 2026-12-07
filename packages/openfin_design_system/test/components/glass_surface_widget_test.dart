import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('GlassSurfaceWidgetTest', () {
    // Context: GlassSurfaceWidget renders at GlassSurfaceLevel.regular with Reduced Transparency disabled.
    // Expected result: Renders a BackdropFilter and paints the tier's translucentFillColor with top inner highlight gradient.
    testWidgets(
      'build_regularLevelNormalMode_appliesBackdropFilterAndTranslucentFill',
      (WidgetTester tester) async {
        final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
          configuration: const OpenfinThemeConfiguration(),
          brightness: Brightness.dark,
        );
        final OpenfinGlassThemeExtension glassExtension = darkTheme
            .extension<OpenfinGlassThemeExtension>()!;

        await tester.pumpWidget(
          MaterialApp(
            theme: darkTheme,
            home: const Scaffold(
              body: GlassSurfaceWidget(child: Text('Regular Glass Pane')),
            ),
          ),
        );

        expect(find.byType(BackdropFilter), findsOneWidget);
        final DecoratedBox surfaceDecoratedBox = tester.widget<DecoratedBox>(
          find.descendant(
            of: find.byType(ClipRRect),
            matching: find.byType(DecoratedBox),
          ),
        );
        final BoxDecoration boxDecoration =
            surfaceDecoratedBox.decoration as BoxDecoration;
        expect(
          boxDecoration.color,
          glassExtension.regularSurface.translucentFillColor,
        );
        expect(boxDecoration.gradient, isNotNull);
      },
    );

    // Context: GlassSurfaceWidget renders at GlassSurfaceLevel.subtle or with enableBlur set to false.
    // Expected result: Omits BackdropFilter completely so scrolling cards and nested previews consume 0 blur layers.
    testWidgets('build_subtleLevelAndDisabledBlur_omitsBackdropFilter', (
      WidgetTester tester,
    ) async {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: darkTheme,
          home: const Scaffold(
            body: Column(
              children: <Widget>[
                GlassSurfaceWidget(
                  level: GlassSurfaceLevel.subtle,
                  child: Text('Subtle Card'),
                ),
                GlassSurfaceWidget(
                  enableBlur: false,
                  child: Text('Nested Regular Preview'),
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.byType(BackdropFilter), findsNothing);
      expect(find.text('Subtle Card'), findsOneWidget);
      expect(find.text('Nested Regular Preview'), findsOneWidget);
    });

    // Context: GlassSurfaceWidget renders at GlassSurfaceLevel.dock with user Reduced Transparency enabled.
    // Expected result: Omits BackdropFilter, switches to opaqueFillColor, and drops the translucent inner highlight gradient.
    testWidgets(
      'build_userReducedTransparencyEnabled_omitsBackdropFilterAndUsesOpaqueFill',
      (WidgetTester tester) async {
        final ThemeData reducedDarkTheme = OpenfinThemeBuilder.buildThemeData(
          configuration: const OpenfinThemeConfiguration(
            reducedTransparency: true,
          ),
          brightness: Brightness.dark,
        );
        final OpenfinGlassThemeExtension glassExtension = reducedDarkTheme
            .extension<OpenfinGlassThemeExtension>()!;

        await tester.pumpWidget(
          MaterialApp(
            theme: reducedDarkTheme,
            home: const Scaffold(
              body: GlassSurfaceWidget(
                level: GlassSurfaceLevel.dock,
                child: Text('Reduced Transparency Dock'),
              ),
            ),
          ),
        );

        expect(find.byType(BackdropFilter), findsNothing);
        final DecoratedBox surfaceDecoratedBox = tester.widget<DecoratedBox>(
          find.descendant(
            of: find.byType(ClipRRect),
            matching: find.byType(DecoratedBox),
          ),
        );
        final BoxDecoration boxDecoration =
            surfaceDecoratedBox.decoration as BoxDecoration;
        expect(boxDecoration.color, glassExtension.dockSurface.opaqueFillColor);
        expect(boxDecoration.gradient, isNull);
      },
    );

    // Context: User Reduced Transparency is false, while host OS MediaQuery enables highContrast accessibility mode.
    // Expected result: OS highContrast automatically overrides translucent mode, omitting BackdropFilter and rendering opaqueFillColor.
    testWidgets(
      'build_osHighContrastEnabled_overridesPreferenceAndOmitsBackdropFilter',
      (WidgetTester tester) async {
        final ThemeData standardLightTheme = OpenfinThemeBuilder.buildThemeData(
          configuration: const OpenfinThemeConfiguration(),
          brightness: Brightness.light,
        );
        final OpenfinGlassThemeExtension glassExtension = standardLightTheme
            .extension<OpenfinGlassThemeExtension>()!;

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(highContrast: true),
            child: MaterialApp(
              theme: standardLightTheme,
              home: const Scaffold(
                body: GlassSurfaceWidget(
                  level: GlassSurfaceLevel.elevated,
                  child: Text('High Contrast Overlay'),
                ),
              ),
            ),
          ),
        );

        expect(find.byType(BackdropFilter), findsNothing);
        final DecoratedBox surfaceDecoratedBox = tester.widget<DecoratedBox>(
          find.descendant(
            of: find.byType(ClipRRect),
            matching: find.byType(DecoratedBox),
          ),
        );
        final BoxDecoration boxDecoration =
            surfaceDecoratedBox.decoration as BoxDecoration;
        expect(
          boxDecoration.color,
          glassExtension.elevatedSurface.opaqueFillColor,
        );
        expect(boxDecoration.gradient, isNull);
      },
    );
  });
}

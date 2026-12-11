import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('GlassNavigationPillTileWidgetTest', () {
    Widget buildHarness({
      required Widget child,
      Brightness brightness = Brightness.dark,
      bool reducedTransparency = false,
      bool disableAnimations = false,
    }) {
      final ThemeData themeData = OpenfinThemeBuilder.buildThemeData(
        configuration: OpenfinThemeConfiguration(
          reducedTransparency: reducedTransparency,
        ),
        brightness: brightness,
      );

      return MaterialApp(
        theme: themeData,
        builder: (BuildContext context, Widget? appChild) {
          return MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(disableAnimations: disableAnimations),
            child: appChild!,
          );
        },
        home: Scaffold(body: Center(child: child)),
      );
    }

    // Context: GlassNavigationPillTileWidget renders in both inactive and selected states with distinct outlined and filled icons.
    // Expected result: Both states use OpenfinRadius.pill, zero BackdropFilter, >= 48dp height, swap to selectedIcon with primary fill + WCAG AA ink when selected, and invoke onTap.
    testWidgets(
      'build_inactiveAndSelectedStates_rendersPillGeometrySwapIconAndInvokesTap',
      (WidgetTester tester) async {
        int tapCount = 0;

        await tester.pumpWidget(
          buildHarness(
            child: GlassNavigationPillTileWidget(
              label: 'Appearance & Language',
              icon: Icons.palette_outlined,
              selectedIcon: Icons.palette_rounded,
              isSelected: false,
              onTap: () => tapCount += 1,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(BackdropFilter), findsNothing);
        expect(find.byIcon(Icons.palette_outlined), findsOneWidget);
        expect(find.byIcon(Icons.palette_rounded), findsNothing);
        expect(find.text('Appearance & Language'), findsOneWidget);

        final Size inactiveSize = tester.getSize(
          find.byType(GlassNavigationPillTileWidget),
        );
        expect(
          inactiveSize.height,
          greaterThanOrEqualTo(OpenfinSpacing.minimumTouchTarget),
        );

        final AnimatedContainer inactiveContainer = tester
            .widget<AnimatedContainer>(find.byType(AnimatedContainer));
        final BoxDecoration inactiveDecoration =
            inactiveContainer.decoration! as BoxDecoration;
        expect(inactiveDecoration.borderRadius, OpenfinRadius.pill);
        expect(inactiveDecoration.color, Colors.transparent);

        final InkWell inactiveInkWell = tester.widget<InkWell>(
          find.byType(InkWell),
        );
        expect(inactiveInkWell.borderRadius, OpenfinRadius.pill);

        await tester.tap(find.byType(GlassNavigationPillTileWidget));
        await tester.pump();
        expect(tapCount, 1);

        // Rebuild in selected state.
        await tester.pumpWidget(
          buildHarness(
            child: GlassNavigationPillTileWidget(
              label: 'Appearance & Language',
              icon: Icons.palette_outlined,
              selectedIcon: Icons.palette_rounded,
              isSelected: true,
              onTap: () => tapCount += 1,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(BackdropFilter), findsNothing);
        expect(find.byIcon(Icons.palette_rounded), findsOneWidget);
        expect(find.byIcon(Icons.palette_outlined), findsNothing);

        final Size selectedSize = tester.getSize(
          find.byType(GlassNavigationPillTileWidget),
        );
        expect(
          selectedSize.height,
          greaterThanOrEqualTo(OpenfinSpacing.minimumTouchTarget),
        );

        final BuildContext tileContext = tester.element(
          find.byType(GlassNavigationPillTileWidget),
        );
        final ColorScheme colorScheme = Theme.of(tileContext).colorScheme;
        final AnimatedContainer selectedContainer = tester
            .widget<AnimatedContainer>(find.byType(AnimatedContainer));
        final BoxDecoration selectedDecoration =
            selectedContainer.decoration! as BoxDecoration;
        expect(selectedDecoration.borderRadius, OpenfinRadius.pill);
        expect(selectedDecoration.color, colorScheme.primary);

        final Text selectedLabel = tester.widget<Text>(
          find.text('Appearance & Language'),
        );
        final Color activeInkColor = selectedLabel.style!.color!;
        final double contrastRatio =
            OpenfinContrastResolver.calculateContrastRatio(
              colorScheme.primary,
              activeInkColor,
            );
        expect(
          contrastRatio,
          greaterThanOrEqualTo(
            OpenfinContrastResolver.wcagAaMinimumContrastRatio,
          ),
        );
      },
    );

    // Context: GlassNavigationPillTileWidget renders with Reduced Transparency and Reduced Motion enabled.
    // Expected result: Uses opaque subtle fill and border in inactive state and substitutes OpenfinMotion.instant on AnimatedContainer.
    testWidgets(
      'build_reducedTransparencyAndReducedMotion_usesOpaqueSurfaceAndInstantDuration',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildHarness(
            brightness: Brightness.light,
            reducedTransparency: true,
            disableAnimations: true,
            child: GlassNavigationPillTileWidget(
              label: 'Modules & Feature Flags',
              icon: Icons.extension_outlined,
              isSelected: false,
              onTap: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        final BuildContext tileContext = tester.element(
          find.byType(GlassNavigationPillTileWidget),
        );
        final OpenfinGlassThemeExtension glassTheme =
            tileContext.openfinGlassTheme;
        final AnimatedContainer container = tester.widget<AnimatedContainer>(
          find.byType(AnimatedContainer),
        );
        final BoxDecoration decoration = container.decoration! as BoxDecoration;

        expect(container.duration, OpenfinMotion.instant);
        expect(decoration.color, glassTheme.subtleSurface.opaqueFillColor);
        expect(
          (decoration.border! as Border).top.color,
          glassTheme.subtleSurface.opaqueBorderColor,
        );
        expect(find.byType(BackdropFilter), findsNothing);
      },
    );
  });
}

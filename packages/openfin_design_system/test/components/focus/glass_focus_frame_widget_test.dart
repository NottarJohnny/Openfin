import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('GlassFocusFrameWidgetTest', () {
    ThemeData buildTheme({bool reducedTransparency = false}) {
      return OpenfinThemeBuilder.buildThemeData(
        configuration: OpenfinThemeConfiguration(
          reducedTransparency: reducedTransparency,
        ),
        brightness: Brightness.dark,
      );
    }

    // Context: GlassFocusFrameWidget wraps a focusable InkWell with enableScale: true inside OpenfinLayoutScope(formFactor: OpenfinFormFactor.tv) and receives focus.
    // Expected result: Renders a primary luminous foreground border (OpenfinSpacing.focusRingWidth), an outer glow shadow, focus scale lift, and zero BackdropFilter layers.
    testWidgets('build_whenFocusedOnTv_displaysPrimaryFocusBorderAndScale', (
      WidgetTester tester,
    ) async {
      final ThemeData theme = buildTheme();
      final FocusNode focusNode = FocusNode();
      addTearDown(focusNode.dispose);

      await tester.pumpWidget(
        OpenfinLayoutScope(
          formFactor: OpenfinFormFactor.tv,
          child: MaterialApp(
            theme: theme,
            home: Scaffold(
              body: Center(
                child: GlassFocusFrameWidget(
                  enableScale: true,
                  child: InkWell(
                    focusNode: focusNode,
                    onTap: () {},
                    child: const SizedBox(
                      width: 140,
                      height: 60,
                      child: Center(child: Text('Poster')),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      focusNode.requestFocus();
      await tester.pumpAndSettle();

      final Finder frameFinder = find.byType(GlassFocusFrameWidget);
      expect(
        find.descendant(of: frameFinder, matching: find.byType(BackdropFilter)),
        findsNothing,
      );

      final AnimatedScale animatedScale = tester.widget<AnimatedScale>(
        find.descendant(of: frameFinder, matching: find.byType(AnimatedScale)),
      );
      expect(animatedScale.scale, OpenfinFocusTokens.defaultFocusScale);

      final List<DecoratedBox> decoratedBoxes = tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: frameFinder,
              matching: find.byType(DecoratedBox),
            ),
          )
          .toList();
      final DecoratedBox glowBox = decoratedBoxes.firstWhere(
        (DecoratedBox box) => box.position == DecorationPosition.background,
      );
      final DecoratedBox ringBox = decoratedBoxes.firstWhere(
        (DecoratedBox box) => box.position == DecorationPosition.foreground,
      );

      final BoxDecoration glowDecoration = glowBox.decoration as BoxDecoration;
      expect(glowDecoration.boxShadow, isNotNull);
      expect(glowDecoration.boxShadow, isNotEmpty);

      final BoxDecoration ringDecoration = ringBox.decoration as BoxDecoration;
      expect(
        ringDecoration.border,
        Border.all(
          color: theme.colorScheme.primary,
          width: OpenfinSpacing.focusRingWidth,
        ),
      );
    });

    // Context: GlassFocusFrameWidget is focused on TV while MediaQuery reports disableAnimations: true (OS Reduced Motion).
    // Expected result: Suppresses focus scale lift (scale == 1.0) and uses OpenfinMotion.instant while preserving the crisp primary focus border.
    testWidgets(
      'build_whenReducedMotionActive_suppressesFocusScaleButKeepsBorder',
      (WidgetTester tester) async {
        final ThemeData theme = buildTheme();
        final FocusNode focusNode = FocusNode();
        addTearDown(focusNode.dispose);

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: OpenfinLayoutScope(
              formFactor: OpenfinFormFactor.tv,
              child: MaterialApp(
                theme: theme,
                home: Scaffold(
                  body: Center(
                    child: GlassFocusFrameWidget(
                      enableScale: true,
                      child: InkWell(
                        focusNode: focusNode,
                        onTap: () {},
                        child: const SizedBox(
                          width: 140,
                          height: 60,
                          child: Center(child: Text('Reduced Motion Card')),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        focusNode.requestFocus();
        await tester.pump();

        final Finder frameFinder = find.byType(GlassFocusFrameWidget);
        final AnimatedScale animatedScale = tester.widget<AnimatedScale>(
          find.descendant(
            of: frameFinder,
            matching: find.byType(AnimatedScale),
          ),
        );
        expect(animatedScale.scale, 1.0);
        expect(animatedScale.duration, OpenfinMotion.instant);

        final DecoratedBox ringBox = tester
            .widgetList<DecoratedBox>(
              find.descendant(
                of: frameFinder,
                matching: find.byType(DecoratedBox),
              ),
            )
            .firstWhere(
              (DecoratedBox box) =>
                  box.position == DecorationPosition.foreground,
            );
        final BoxDecoration ringDecoration =
            ringBox.decoration as BoxDecoration;
        expect(
          ringDecoration.border,
          Border.all(
            color: theme.colorScheme.primary,
            width: OpenfinSpacing.focusRingWidth,
          ),
        );
      },
    );

    // Context: GlassFocusFrameWidget is focused on TV while Reduced Transparency is active in OpenfinThemeConfiguration.
    // Expected result: Omits the translucent outer glow shadow (boxShadow == null) while preserving the opaque primary focus ring border.
    testWidgets(
      'build_whenReducedTransparencyActive_omitsGlowAndKeepsOpaqueBorder',
      (WidgetTester tester) async {
        final ThemeData theme = buildTheme(reducedTransparency: true);
        final FocusNode focusNode = FocusNode();
        addTearDown(focusNode.dispose);

        await tester.pumpWidget(
          OpenfinLayoutScope(
            formFactor: OpenfinFormFactor.tv,
            child: MaterialApp(
              theme: theme,
              home: Scaffold(
                body: Center(
                  child: GlassFocusFrameWidget(
                    enableScale: true,
                    child: InkWell(
                      focusNode: focusNode,
                      onTap: () {},
                      child: const SizedBox(
                        width: 140,
                        height: 60,
                        child: Center(child: Text('Reduced Transparency Card')),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        focusNode.requestFocus();
        await tester.pumpAndSettle();

        final Finder frameFinder = find.byType(GlassFocusFrameWidget);
        final List<DecoratedBox> decoratedBoxes = tester
            .widgetList<DecoratedBox>(
              find.descendant(
                of: frameFinder,
                matching: find.byType(DecoratedBox),
              ),
            )
            .toList();
        final DecoratedBox glowBox = decoratedBoxes.firstWhere(
          (DecoratedBox box) => box.position == DecorationPosition.background,
        );
        final DecoratedBox ringBox = decoratedBoxes.firstWhere(
          (DecoratedBox box) => box.position == DecorationPosition.foreground,
        );

        final BoxDecoration glowDecoration =
            glowBox.decoration as BoxDecoration;
        expect(glowDecoration.boxShadow, isNull);

        final BoxDecoration ringDecoration =
            ringBox.decoration as BoxDecoration;
        expect(
          ringDecoration.border,
          Border.all(
            color: theme.colorScheme.primary,
            width: OpenfinSpacing.focusRingWidth,
          ),
        );
      },
    );
  });
}

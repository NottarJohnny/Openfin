import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('GlassShimmerScopeWidgetTest', () {
    Widget wrapWithTheme(Widget child, {bool disableAnimations = false}) {
      return MaterialApp(
        theme: OpenfinThemeBuilder.buildThemeData(
          configuration: const OpenfinThemeConfiguration(),
          brightness: Brightness.dark,
        ),
        home: MediaQuery(
          data: MediaQueryData(
            size: const Size(600, 800),
            disableAnimations: disableAnimations,
          ),
          child: Scaffold(body: child),
        ),
      );
    }

    // Context: Multiple GlassShimmerBoxWidget placeholders (including a nested GlassShimmerScopeWidget) are mounted inside one GlassShimmerScopeWidget.
    // Expected result: Every descendant AnimatedBuilder subscribes to the exact same shared AnimationController instance with zero BackdropFilter layers.
    testWidgets(
      'build_multipleDescendantsInScope_sharesSingleAnimationController',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          wrapWithTheme(
            const GlassShimmerScopeWidget(
              child: Column(
                children: <Widget>[
                  GlassShimmerBoxWidget(width: 120, height: 24),
                  GlassShimmerBoxWidget(width: 120, height: 24),
                  GlassShimmerScopeWidget(
                    child: GlassShimmerBoxWidget(width: 120, height: 24),
                  ),
                ],
              ),
            ),
          ),
        );

        final List<AnimatedBuilder> shimmerBuilders = tester
            .widgetList<AnimatedBuilder>(
              find.descendant(
                of: find.byType(GlassShimmerBoxWidget),
                matching: find.byType(AnimatedBuilder),
              ),
            )
            .toList();

        expect(shimmerBuilders, hasLength(3));
        final Listenable sharedController = shimmerBuilders.first.listenable;
        for (final AnimatedBuilder builder in shimmerBuilders) {
          expect(identical(builder.listenable, sharedController), isTrue);
        }
        expect(find.byType(BackdropFilter), findsNothing);
      },
    );

    // Context: OS Reduced Motion (disableAnimations: true) is active on a GlassShimmerScopeWidget tree.
    // Expected result: Stops shimmer animations completely so zero AnimatedBuilder widgets are mounted under GlassShimmerBoxWidget.
    testWidgets('build_reducedMotionEnabled_rendersStaticBoxesWithoutTicker', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const GlassShimmerScopeWidget(
            child: Column(
              children: <Widget>[
                GlassShimmerBoxWidget(width: 120, height: 24),
                GlassShimmerBoxWidget(width: 120, height: 24),
              ],
            ),
          ),
          disableAnimations: true,
        ),
      );

      expect(find.byType(GlassShimmerBoxWidget), findsNWidgets(2));
      expect(
        find.descendant(
          of: find.byType(GlassShimmerBoxWidget),
          matching: find.byType(AnimatedBuilder),
        ),
        findsNothing,
      );
    });

    // Context: A single GlassShimmerBoxWidget is mounted standalone outside any GlassShimmerScopeWidget.
    // Expected result: Lazily allocates its own local AnimationController and animates cleanly without throwing.
    testWidgets('build_standaloneBoxOutsideScope_animatesWithLocalController', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(const GlassShimmerBoxWidget(width: 140, height: 32)),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.descendant(
          of: find.byType(GlassShimmerBoxWidget),
          matching: find.byType(AnimatedBuilder),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });
}

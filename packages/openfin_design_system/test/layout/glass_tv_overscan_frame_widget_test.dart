import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('GlassTvOverscanFrameWidgetTest', () {
    ThemeData buildDarkTheme() {
      return OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );
    }

    // Context: GlassTvOverscanFrameWidget renders at canonical 960x540 TV viewport with isOverscanEnabled: true.
    // Expected result: Applies the 5% safe-area inset (48dp horizontal x 27dp vertical) around its child.
    testWidgets('build_overscanEnabled_applies48x27Padding', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(960, 540);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildDarkTheme(),
          home: const Scaffold(
            body: GlassTvOverscanFrameWidget(
              isOverscanEnabled: true,
              child: ColoredBox(
                key: ValueKey<String>('overscan_child'),
                color: Colors.black,
                child: SizedBox.expand(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final AnimatedPadding animatedPadding = tester.widget<AnimatedPadding>(
        find.byType(AnimatedPadding),
      );
      expect(
        animatedPadding.padding,
        const EdgeInsets.symmetric(
          horizontal: OpenfinSpacing.tvOverscanHorizontal,
          vertical: OpenfinSpacing.tvOverscanVertical,
        ),
      );

      final Rect childRect = tester.getRect(
        find.byKey(const ValueKey<String>('overscan_child')),
      );
      expect(childRect.left, 48.0);
      expect(childRect.top, 27.0);
      expect(childRect.width, 960.0 - 96.0);
      expect(childRect.height, 540.0 - 54.0);
    });

    // Context: GlassTvOverscanFrameWidget toggles isOverscanEnabled from true to false live.
    // Expected result: Collapses AnimatedPadding cleanly to EdgeInsets.zero so the child spans the full 960x540 viewport.
    testWidgets('build_overscanDisabled_collapsesPaddingToZero', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(960, 540);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      bool isOverscanEnabled = true;
      late StateSetter updateState;

      await tester.pumpWidget(
        MaterialApp(
          theme: buildDarkTheme(),
          home: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              updateState = setState;
              return Scaffold(
                body: GlassTvOverscanFrameWidget(
                  isOverscanEnabled: isOverscanEnabled,
                  child: const ColoredBox(
                    key: ValueKey<String>('overscan_child'),
                    color: Colors.black,
                    child: SizedBox.expand(),
                  ),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      updateState(() {
        isOverscanEnabled = false;
      });
      await tester.pumpAndSettle();

      final AnimatedPadding animatedPadding = tester.widget<AnimatedPadding>(
        find.byType(AnimatedPadding),
      );
      expect(animatedPadding.padding, EdgeInsets.zero);

      final Rect childRect = tester.getRect(
        find.byKey(const ValueKey<String>('overscan_child')),
      );
      expect(childRect, const Rect.fromLTWH(0.0, 0.0, 960.0, 540.0));
    });
  });
}

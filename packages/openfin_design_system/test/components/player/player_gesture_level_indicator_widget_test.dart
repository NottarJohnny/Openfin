import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('PlayerGestureLevelIndicatorWidgetTest', () {
    Widget wrapIndicator(PlayerHudGestureIndicatorData data) {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );
      return MaterialApp(
        theme: darkTheme,
        home: Scaffold(
          body: SizedBox(
            width: 800,
            height: 400,
            child: PlayerGestureLevelIndicatorWidget(data: data),
          ),
        ),
      );
    }

    // Context: Brightness gesture indicator is rendered with level 0.8.
    // Expected result: Positions on the left side with horizontalEdgeMargin and places the brightness icon underneath the vertical bar.
    testWidgets(
      'build_brightnessIndicator_alignsLeftWithMarginAndIconUnderneath',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          wrapIndicator(
            const PlayerHudGestureIndicatorData(
              isBrightness: true,
              normalizedLevel: 0.8,
              semanticsLabel: 'Brightness',
            ),
          ),
        );

        final Rect surfaceRect = tester.getRect(
          find.byType(GlassSurfaceWidget),
        );
        final Rect iconRect = tester.getRect(
          find.byIcon(Icons.brightness_high_rounded),
        );

        expect(
          surfaceRect.left,
          closeTo(PlayerGestureLevelIndicatorWidget.horizontalEdgeMargin, 1.0),
        );
        expect(iconRect.top, greaterThan(surfaceRect.center.dy));
      },
    );

    // Context: Volume gesture indicator is rendered with level 0.4.
    // Expected result: Positions on the right side with horizontalEdgeMargin and places the volume icon underneath the vertical bar.
    testWidgets(
      'build_volumeIndicator_alignsRightWithMarginAndIconUnderneath',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          wrapIndicator(
            const PlayerHudGestureIndicatorData(
              isBrightness: false,
              normalizedLevel: 0.4,
              semanticsLabel: 'Volume',
            ),
          ),
        );

        final Rect surfaceRect = tester.getRect(
          find.byType(GlassSurfaceWidget),
        );
        final Rect iconRect = tester.getRect(
          find.byIcon(Icons.volume_down_rounded),
        );

        expect(
          800.0 - surfaceRect.right,
          closeTo(PlayerGestureLevelIndicatorWidget.horizontalEdgeMargin, 1.0),
        );
        expect(iconRect.top, greaterThan(surfaceRect.center.dy));
      },
    );
  });
}

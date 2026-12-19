import 'package:feature_player/src/presentation/widgets/player_gesture_overlay_widget.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';

void main() {
  group('PlayerGestureOverlayWidgetTest', () {
    // Context: A high-frequency vertical drag (10 rapid moves within < 10 ms) occurs on the left half of PlayerGestureOverlayWidget followed by lift-off.
    // Expected result: Coalesces intermediate pointer moves into fewer throttled callbacks than raw moves and flushes the full accumulated vertical delta on drag end without losing travel.
    testWidgets(
      'verticalDrag_highFrequencyMoves_coalescesUpdatesAndFlushesTotalDeltaOnEnd',
      (WidgetTester tester) async {
        final List<({bool isBrightness, double delta})> recordedUpdates =
            <({bool isBrightness, double delta})>[];
        bool? startedIsBrightness;
        int endCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 800,
                height: 400,
                child: PlayerGestureOverlayWidget(
                  isControlsLocked: false,
                  onSingleTap: () {},
                  onDoubleTapLeft: () {},
                  onDoubleTapRight: () {},
                  onVerticalSwipeStart: (bool isBrightness) {
                    startedIsBrightness = isBrightness;
                  },
                  onVerticalSwipeUpdate:
                      (bool isBrightness, double normalizedDelta) {
                        recordedUpdates.add((
                          isBrightness: isBrightness,
                          delta: normalizedDelta,
                        ));
                      },
                  onVerticalSwipeEnd: () => endCount += 1,
                  onPinchFitModeChanged: (PlayerVideoFitMode _) {},
                ),
              ),
            ),
          ),
        );

        final TestGesture gesture = await tester.startGesture(
          const Offset(150, 340),
        );
        // Move past kTouchSlop (18px) so ScaleGestureRecognizer enters onScaleStart
        // before measuring the high-frequency coalesced drag updates.
        await gesture.moveBy(const Offset(0, -26));
        await tester.pump();

        // Emit 10 rapid upward moves of 13px each (130px total = 0.5 of 260dp range)
        // in the same frame window so intermediate updates coalesce.
        for (int stepIndex = 0; stepIndex < 10; stepIndex += 1) {
          await gesture.moveBy(const Offset(0, -13));
        }
        await tester.pump();

        expect(startedIsBrightness, isTrue);
        // First move flushes immediately; subsequent moves inside the 33ms
        // throttle window coalesce until either timer expiry or gesture end.
        expect(recordedUpdates.length, lessThan(10));

        await gesture.up();
        // Allow DoubleTapGestureRecognizer's 40ms disambiguation timer to drain cleanly.
        await tester.pump(const Duration(milliseconds: 500));

        expect(endCount, 1);
        final double totalDelta = recordedUpdates.fold<double>(
          0.0,
          (double sum, ({bool isBrightness, double delta}) entry) =>
              sum + entry.delta,
        );
        expect(totalDelta, closeTo(130.0 / 260.0, 0.001));
        expect(
          recordedUpdates.every(
            (({bool isBrightness, double delta}) entry) => entry.isBrightness,
          ),
          isTrue,
        );
      },
    );
  });
}

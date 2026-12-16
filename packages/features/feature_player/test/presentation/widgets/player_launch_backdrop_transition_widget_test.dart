import 'package:feature_player/src/presentation/widgets/player_launch_backdrop_transition_widget.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('PlayerLaunchBackdropTransitionWidgetTest', () {
    // Context: Normal motion is active and isVisible transitions true -> false
    // once the first video frame renders, then later transitions false -> true.
    // Expected result: Animates AnimatedOpacity over OpenfinMotion.standard
    // (220ms), disables hit testing immediately via IgnorePointer, unmounts the
    // child after fade completion, and remounts immediately when shown again.
    testWidgets(
      'build_normalMotionDismiss_fadesOutOverStandardDurationThenUnmounts',
      (WidgetTester tester) async {
        Widget buildHost({required bool isVisible}) {
          return MaterialApp(
            home: Scaffold(
              body: PlayerLaunchBackdropTransitionWidget(
                isVisible: isVisible,
                child: const Text('Launch Backdrop Overlay'),
              ),
            ),
          );
        }

        await tester.pumpWidget(buildHost(isVisible: true));

        expect(find.text('Launch Backdrop Overlay'), findsOneWidget);
        final AnimatedOpacity visibleOpacity = tester.widget<AnimatedOpacity>(
          find.byType(AnimatedOpacity),
        );
        expect(visibleOpacity.opacity, 1.0);
        expect(visibleOpacity.duration, OpenfinMotion.standard);
        final IgnorePointer visiblePointer = tester.widget<IgnorePointer>(
          find.descendant(
            of: find.byType(PlayerLaunchBackdropTransitionWidget),
            matching: find.byType(IgnorePointer),
          ),
        );
        expect(visiblePointer.ignoring, isFalse);

        // Begin fade-out dismissal.
        await tester.pumpWidget(buildHost(isVisible: false));
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('Launch Backdrop Overlay'), findsOneWidget);
        final AnimatedOpacity fadingOpacity = tester.widget<AnimatedOpacity>(
          find.byType(AnimatedOpacity),
        );
        expect(fadingOpacity.opacity, 0.0);
        final IgnorePointer fadingPointer = tester.widget<IgnorePointer>(
          find.descendant(
            of: find.byType(PlayerLaunchBackdropTransitionWidget),
            matching: find.byType(IgnorePointer),
          ),
        );
        expect(fadingPointer.ignoring, isTrue);

        // Complete the 220ms fade-out so onEnd unmounts the child.
        await tester.pump(OpenfinMotion.standard);
        await tester.pump();

        expect(find.text('Launch Backdrop Overlay'), findsNothing);
        expect(find.byType(AnimatedOpacity), findsNothing);

        // Re-showing (e.g., Next Episode or Retry) remounts immediately.
        await tester.pumpWidget(buildHost(isVisible: true));
        expect(find.text('Launch Backdrop Overlay'), findsOneWidget);
      },
    );

    // Context: OS Reduced Motion (MediaQueryData.disableAnimations = true) is
    // active when isVisible transitions true -> false.
    // Expected result: Dismisses instantaneously (0ms) and unmounts the child
    // on the very next frame with no AnimatedOpacity fade-out.
    testWidgets(
      'build_reducedMotionActive_dismissesInstantaneouslyAndUnmountsImmediately',
      (WidgetTester tester) async {
        Widget buildHost({required bool isVisible}) {
          return MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: MaterialApp(
              home: Scaffold(
                body: PlayerLaunchBackdropTransitionWidget(
                  isVisible: isVisible,
                  child: const Text('Launch Backdrop Overlay'),
                ),
              ),
            ),
          );
        }

        await tester.pumpWidget(buildHost(isVisible: true));
        expect(find.text('Launch Backdrop Overlay'), findsOneWidget);
        final AnimatedOpacity visibleOpacity = tester.widget<AnimatedOpacity>(
          find.byType(AnimatedOpacity),
        );
        expect(visibleOpacity.duration, OpenfinMotion.instant);

        await tester.pumpWidget(buildHost(isVisible: false));
        expect(find.text('Launch Backdrop Overlay'), findsNothing);
        expect(find.byType(AnimatedOpacity), findsNothing);
      },
    );
  });
}

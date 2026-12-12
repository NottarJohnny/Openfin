import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('GlassInlineErrorCardWidgetTest', () {
    // Context: Rendering GlassInlineErrorCardWidget with title, message, and retry callback.
    // Expected result: Displays title, message, and retry button, invokes onRetry on tap, and introduces zero BackdropFilter layers.
    testWidgets('build_retryOnly_rendersZeroBlurCardAndInvokesRetry', (
      WidgetTester tester,
    ) async {
      int retryCalls = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: OpenfinThemeBuilder.buildThemeData(
            configuration: const OpenfinThemeConfiguration(),
            brightness: Brightness.dark,
          ),
          home: Scaffold(
            body: GlassInlineErrorCardWidget(
              title: 'Trending Now',
              message: 'Could not load this section right now.',
              retryLabel: 'Retry',
              onRetry: () => retryCalls++,
            ),
          ),
        ),
      );

      expect(find.text('Trending Now'), findsOneWidget);
      expect(
        find.text('Could not load this section right now.'),
        findsOneWidget,
      );
      expect(find.text('Retry'), findsOneWidget);
      expect(find.byType(BackdropFilter), findsNothing);

      await tester.tap(find.text('Retry'));
      await tester.pump();

      expect(retryCalls, 1);
    });

    // Context: Rendering GlassInlineErrorCardWidget with an optional secondary action (e.g. Open Settings on 401/403) in Reduced Transparency mode.
    // Expected result: Renders both primary Retry and secondary Open Settings buttons cleanly and invokes onSecondaryAction on tap.
    testWidgets(
      'build_withSecondaryActionAndReducedTransparency_invokesSecondaryCallback',
      (WidgetTester tester) async {
        int secondaryCalls = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: OpenfinThemeBuilder.buildThemeData(
              configuration: const OpenfinThemeConfiguration(
                reducedTransparency: true,
              ),
              brightness: Brightness.dark,
            ),
            home: Scaffold(
              body: GlassInlineErrorCardWidget(
                title: 'My Wishlist',
                message: 'Session expired.',
                retryLabel: 'Retry',
                onRetry: () {},
                secondaryActionLabel: 'Open Settings',
                onSecondaryAction: () => secondaryCalls++,
                tone: GlassStatusTone.warning,
              ),
            ),
          ),
        );

        expect(find.text('Open Settings'), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);

        await tester.tap(find.text('Open Settings'));
        await tester.pump();

        expect(secondaryCalls, 1);
      },
    );
  });
}

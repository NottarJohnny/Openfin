import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('GlassStepProgressRowWidgetTest', () {
    // Context: GlassStepProgressRowWidget is rendered across all GlassStepProgressState variants (pending, inProgress, success, warning, error, skipped).
    // Expected result: Renders CircularProgressIndicator for inProgress, distinct semantic leading Icons and GlassStatusBadgeWidget tones for all other states, optional detail text, and zero BackdropFilter layers.
    testWidgets('build_rendersStatusBadgeAndProgressIndicatorPerState', (
      WidgetTester tester,
    ) async {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );

      final List<
        ({
          GlassStepProgressState state,
          GlassStatusTone expectedTone,
          IconData? expectedIcon,
          String label,
        })
      >
      cases =
          <
            ({
              GlassStepProgressState state,
              GlassStatusTone expectedTone,
              IconData? expectedIcon,
              String label,
            })
          >[
            (
              state: GlassStepProgressState.pending,
              expectedTone: GlassStatusTone.neutral,
              expectedIcon: Icons.schedule_rounded,
              label: 'Pending',
            ),
            (
              state: GlassStepProgressState.inProgress,
              expectedTone: GlassStatusTone.info,
              expectedIcon: null,
              label: 'Connecting...',
            ),
            (
              state: GlassStepProgressState.success,
              expectedTone: GlassStatusTone.positive,
              expectedIcon: Icons.check_circle_rounded,
              label: 'Connected',
            ),
            (
              state: GlassStepProgressState.warning,
              expectedTone: GlassStatusTone.warning,
              expectedIcon: Icons.info_rounded,
              label: 'URL Saved',
            ),
            (
              state: GlassStepProgressState.error,
              expectedTone: GlassStatusTone.danger,
              expectedIcon: Icons.error_rounded,
              label: 'Failed',
            ),
            (
              state: GlassStepProgressState.skipped,
              expectedTone: GlassStatusTone.warning,
              expectedIcon: Icons.skip_next_rounded,
              label: 'Skipped',
            ),
          ];

      for (final testCase in cases) {
        await tester.pumpWidget(
          MaterialApp(
            theme: darkTheme,
            home: Scaffold(
              body: GlassStepProgressRowWidget(
                title: 'Step ${testCase.state.name}',
                statusLabel: testCase.label,
                state: testCase.state,
                detail: 'Detail for ${testCase.state.name}',
              ),
            ),
          ),
        );

        expect(find.byType(BackdropFilter), findsNothing);
        expect(find.text('Step ${testCase.state.name}'), findsOneWidget);
        expect(find.text('Detail for ${testCase.state.name}'), findsOneWidget);
        expect(find.text(testCase.label), findsOneWidget);

        final GlassStatusBadgeWidget badge = tester
            .widget<GlassStatusBadgeWidget>(
              find.byType(GlassStatusBadgeWidget),
            );
        expect(badge.tone, testCase.expectedTone);

        if (testCase.state == GlassStepProgressState.inProgress) {
          expect(find.byType(CircularProgressIndicator), findsOneWidget);
        } else {
          expect(find.byType(CircularProgressIndicator), findsNothing);
          expect(find.byIcon(testCase.expectedIcon!), findsOneWidget);
        }
      }
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('GlassPairingCodeDisplayWidgetTest', () {
    // Context: GlassPairingCodeDisplayWidget renders a formatted 6-digit code with header label, countdown badge, and live status message.
    // Expected result: Displays all labels with tabular figures, renders GlassStatusBadgeWidget for the countdown, and consumes zero BackdropFilter layers.
    testWidgets('build_displaysFormattedCodeCountdownAndStatus', (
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
            body: Center(
              child: GlassPairingCodeDisplayWidget(
                formattedCode: '482 915',
                headerLabel: 'Server: Living Room Jellyfin',
                countdownLabel: 'Expires in 04:32',
                countdownTone: GlassStatusTone.warning,
                statusMessage: 'Waiting for approval...',
              ),
            ),
          ),
        ),
      );

      expect(find.byType(BackdropFilter), findsNothing);
      expect(find.text('Server: Living Room Jellyfin'), findsOneWidget);
      expect(find.text('482 915'), findsOneWidget);
      expect(find.text('Expires in 04:32'), findsOneWidget);
      expect(find.text('Waiting for approval...'), findsOneWidget);

      final GlassStatusBadgeWidget countdownBadge = tester
          .widget<GlassStatusBadgeWidget>(find.byType(GlassStatusBadgeWidget));
      expect(countdownBadge.tone, GlassStatusTone.warning);
      expect(countdownBadge.label, 'Expires in 04:32');

      final SelectableText codeText = tester.widget<SelectableText>(
        find.byType(SelectableText),
      );
      expect(
        codeText.style?.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
    });

    // Context: GlassPairingCodeDisplayWidget renders inside a TV layout scope vs a touch layout scope.
    // Expected result: TV form factor renders non-focusable Text (zero SelectableText) with tabular figures to prevent D-Pad focus traps, whereas touch form factor renders SelectableText.
    testWidgets(
      'build_tvFormFactor_rendersNonFocusableTextInsteadOfSelectableText',
      (WidgetTester tester) async {
        final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
          configuration: const OpenfinThemeConfiguration(),
          brightness: Brightness.dark,
        );

        await tester.pumpWidget(
          OpenfinLayoutScope(
            formFactor: OpenfinFormFactor.tv,
            child: MaterialApp(
              theme: darkTheme,
              home: const Scaffold(
                body: Center(
                  child: GlassPairingCodeDisplayWidget(
                    formattedCode: '482 915',
                    countdownLabel: 'Expires in 04:32',
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.byType(SelectableText), findsNothing);
        final Text tvCodeText = tester.widget<Text>(find.text('482 915'));
        expect(
          tvCodeText.style?.fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );

        await tester.pumpWidget(
          OpenfinLayoutScope(
            formFactor: OpenfinFormFactor.touch,
            child: MaterialApp(
              theme: darkTheme,
              home: const Scaffold(
                body: Center(
                  child: GlassPairingCodeDisplayWidget(
                    formattedCode: '482 915',
                    countdownLabel: 'Expires in 04:32',
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.byType(SelectableText), findsOneWidget);
        final SelectableText touchCodeText = tester.widget<SelectableText>(
          find.byType(SelectableText),
        );
        expect(touchCodeText.data, '482 915');
      },
    );
  });
}

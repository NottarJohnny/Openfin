import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('GlassIntegrationStatusPanelWidgetTest', () {
    // Context: GlassIntegrationStatusPanelWidget is rendered with a status badge, metadata rows, and both primary and secondary actions.
    // Expected result: Renders badge, heading, message, metadata rows, zero BackdropFilter layers, and invokes both action callbacks when tapped.
    testWidgets(
      'build_withBadgeMetadataAndActions_rendersAllElementsAndInvokesCallbacks',
      (WidgetTester tester) async {
        int primaryTapCount = 0;
        int secondaryTapCount = 0;

        final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
          configuration: const OpenfinThemeConfiguration(),
          brightness: Brightness.dark,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: darkTheme,
            home: Scaffold(
              body: GlassIntegrationStatusPanelWidget(
                icon: Icons.cloud_off_rounded,
                statusTone: GlassStatusTone.warning,
                badgeLabel: 'Offline',
                badgeIcon: Icons.cloud_off_rounded,
                title: 'Seerr Server Unreachable',
                message: 'Could not reach https://seerr.example.com.',
                metadataRows: const <Widget>[
                  GlassKeyValueRowWidget(
                    icon: Icons.language_rounded,
                    label: 'Server',
                    value: 'https://seerr.example.com',
                  ),
                ],
                primaryActionLabel: 'Retry',
                primaryActionIcon: Icons.refresh_rounded,
                onPrimaryActionPressed: () => primaryTapCount++,
                secondaryActionLabel: 'Open Settings',
                secondaryActionIcon: Icons.settings_outlined,
                onSecondaryActionPressed: () => secondaryTapCount++,
              ),
            ),
          ),
        );

        expect(find.byType(BackdropFilter), findsNothing);
        expect(find.text('Offline'), findsOneWidget);
        expect(find.text('Seerr Server Unreachable'), findsOneWidget);
        expect(
          find.text('Could not reach https://seerr.example.com.'),
          findsOneWidget,
        );
        expect(find.text('Server'), findsOneWidget);
        expect(find.text('https://seerr.example.com'), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);
        expect(find.text('Open Settings'), findsOneWidget);

        await tester.tap(find.text('Retry'));
        await tester.pump();
        expect(primaryTapCount, 1);

        await tester.tap(find.text('Open Settings'));
        await tester.pump();
        expect(secondaryTapCount, 1);
      },
    );
  });
}

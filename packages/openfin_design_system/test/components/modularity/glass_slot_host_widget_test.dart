import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('GlassSlotHostWidgetTest', () {
    ThemeData buildDarkTheme() {
      return OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );
    }

    // Context: GlassSlotHostWidget receives an empty entries list with and without an emptyState widget.
    // Expected result: Renders emptyState when provided, or SizedBox.shrink when omitted.
    testWidgets('build_emptyEntries_rendersEmptyStateOrShrink', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildDarkTheme(),
          home: const Scaffold(
            body: Column(
              children: <Widget>[
                GlassSlotHostWidget(
                  slotId: 'settings.integrations',
                  entries: <GlassSlotEntry>[],
                  emptyState: Text('No Integrations Connected'),
                  errorFallbackTitle: 'Error',
                  errorFallbackMessage: 'Failed',
                  errorRetryLabel: 'Retry',
                ),
                GlassSlotHostWidget(
                  slotId: 'settings.appearance',
                  entries: <GlassSlotEntry>[],
                  errorFallbackTitle: 'Error',
                  errorFallbackMessage: 'Failed',
                  errorRetryLabel: 'Retry',
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('No Integrations Connected'), findsOneWidget);
      expect(
        find.byKey(
          const ValueKey<String>('glass_slot_host_settings.appearance'),
        ),
        findsNothing,
      );
    });

    // Context: GlassSlotHostWidget receives multiple entries out of priority order, including a priority tie.
    // Expected result: Renders entries in ascending priority order with deterministic ID tie-breaking and hides emptyState.
    testWidgets('build_unsortedEntries_rendersInAscendingPriorityOrder', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildDarkTheme(),
          home: Scaffold(
            body: GlassSlotHostWidget(
              slotId: 'settings.integrations',
              emptyState: const Text('Empty Placeholder'),
              errorFallbackTitle: 'Error',
              errorFallbackMessage: 'Failed',
              errorRetryLabel: 'Retry',
              entries: <GlassSlotEntry>[
                GlassSlotEntry(
                  id: 'seerr',
                  title: 'Seerr',
                  priority: 20,
                  builder: (BuildContext context) => const Text('Seerr Card'),
                ),
                GlassSlotEntry(
                  id: 'jellyfin',
                  title: 'Jellyfin',
                  priority: 10,
                  builder: (BuildContext context) =>
                      const Text('Jellyfin Card'),
                ),
                GlassSlotEntry(
                  id: 'alpha',
                  title: 'Alpha',
                  priority: 20,
                  builder: (BuildContext context) => const Text('Alpha Card'),
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Empty Placeholder'), findsNothing);
      final double jellyfinY = tester.getTopLeft(find.text('Jellyfin Card')).dy;
      final double alphaY = tester.getTopLeft(find.text('Alpha Card')).dy;
      final double seerrY = tester.getTopLeft(find.text('Seerr Card')).dy;
      expect(jellyfinY, lessThan(alphaY));
      expect(alphaY, lessThan(seerrY));
    });

    // Context: One slot entry throws a runtime exception during build while a sibling entry in the same slot builds normally.
    // Expected result: Only the failing entry renders the localized error boundary fallback while the healthy sibling remains visible.
    testWidgets(
      'build_oneEntryThrows_isolatesFailureAndRendersHealthySibling',
      (WidgetTester tester) async {
        final List<String> failedEntryIds = <String>[];

        await tester.pumpWidget(
          MaterialApp(
            theme: buildDarkTheme(),
            home: Scaffold(
              body: GlassSlotHostWidget(
                slotId: 'settings.diagnostics',
                errorFallbackTitle: 'Section unavailable',
                errorFallbackMessage: 'This section crashed safely.',
                errorRetryLabel: 'Retry',
                onEntryError:
                    (String moduleId, Object error, StackTrace stackTrace) {
                      failedEntryIds.add(moduleId);
                    },
                entries: <GlassSlotEntry>[
                  GlassSlotEntry(
                    id: 'broken_section',
                    title: 'Broken Section',
                    priority: 10,
                    builder: (BuildContext context) {
                      throw StateError('Simulated slot section crash');
                    },
                  ),
                  GlassSlotEntry(
                    id: 'healthy_section',
                    title: 'Healthy Section',
                    priority: 20,
                    builder: (BuildContext context) =>
                        const Text('Healthy Slot Content'),
                  ),
                ],
              ),
            ),
          ),
        );

        expect(find.text('Section unavailable'), findsOneWidget);
        expect(find.text('Broken Section'), findsOneWidget);
        expect(find.text('Healthy Slot Content'), findsOneWidget);
        expect(failedEntryIds, <String>['broken_section']);
      },
    );
  });
}

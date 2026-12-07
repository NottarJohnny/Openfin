import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('ModuleErrorBoundaryWidgetTest', () {
    ThemeData buildDarkTheme() {
      return OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );
    }

    // Context: A guarded module builder throws a StateError while a sibling widget sits beside it.
    // Expected result: ModuleErrorBoundaryWidget catches the exception, invokes onError once, renders a zero-blur Glass fallback card naming the module, and leaves the sibling unaffected.
    testWidgets(
      'build_builderThrows_isolatesCrashWithZeroBlurFallbackAndPreservesSibling',
      (WidgetTester tester) async {
        final List<String> reportedModuleIds = <String>[];

        await tester.pumpWidget(
          MaterialApp(
            theme: buildDarkTheme(),
            home: Scaffold(
              body: Column(
                children: <Widget>[
                  ModuleErrorBoundaryWidget(
                    moduleId: 'movies',
                    moduleName: 'Movies',
                    fallbackTitle: 'Module unavailable',
                    fallbackMessage: 'Isolated from the rest of Openfin.',
                    retryLabel: 'Retry',
                    onError:
                        (String moduleId, Object error, StackTrace stackTrace) {
                          reportedModuleIds.add(moduleId);
                        },
                    builder: (BuildContext context) {
                      throw StateError('Simulated Movies module build crash');
                    },
                  ),
                  const Text('Healthy Sibling Widget'),
                ],
              ),
            ),
          ),
        );

        expect(find.text('Module unavailable'), findsOneWidget);
        expect(find.text('Movies'), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);
        expect(find.text('Healthy Sibling Widget'), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);
        expect(reportedModuleIds, <String>['movies']);
      },
    );

    // Context: A guarded module builder fails on the first build attempt and succeeds after the user taps Retry.
    // Expected result: Tapping Retry rebuilds the guarded subtree and replaces the fallback card with the recovered widget.
    testWidgets('onRetryPressed_transientError_recoversChildWidget', (
      WidgetTester tester,
    ) async {
      bool shouldFail = true;

      await tester.pumpWidget(
        MaterialApp(
          theme: buildDarkTheme(),
          home: Scaffold(
            body: ModuleErrorBoundaryWidget(
              moduleId: 'diagnostics',
              moduleName: 'Runtime Diagnostics',
              fallbackTitle: 'Section unavailable',
              fallbackMessage: 'Tap Retry to reload.',
              retryLabel: 'Retry',
              onError: (_, _, _) {},
              builder: (BuildContext context) {
                if (shouldFail) {
                  throw StateError('Transient build failure');
                }
                return const Text('Recovered Diagnostics Content');
              },
            ),
          ),
        ),
      );

      expect(find.text('Section unavailable'), findsOneWidget);
      expect(find.text('Recovered Diagnostics Content'), findsNothing);

      shouldFail = false;
      await tester.tap(
        find.byKey(const ValueKey<String>('module_error_retry_diagnostics')),
      );
      await tester.pump();

      expect(find.text('Recovered Diagnostics Content'), findsOneWidget);
      expect(find.text('Section unavailable'), findsNothing);
    });
  });
}

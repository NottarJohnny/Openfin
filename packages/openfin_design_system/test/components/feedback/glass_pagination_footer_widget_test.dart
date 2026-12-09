import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('GlassPaginationFooterWidgetTest', () {
    ThemeData buildDarkTheme() {
      return OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );
    }

    // Context: Infinite-scroll pagination is actively fetching the next page (isLoadingMore is true).
    // Expected result: Renders a CircularProgressIndicator alongside the localized loadingLabel with zero BackdropFilter layers.
    testWidgets('build_loadingMore_rendersSpinnerAndLabel', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildDarkTheme(),
          home: Scaffold(
            body: GlassPaginationFooterWidget(
              isLoadingMore: true,
              loadingLabel: 'Loading more movies...',
              retryActionLabel: 'Retry',
              onRetry: () {},
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Loading more movies...'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
      expect(find.byType(BackdropFilter), findsNothing);
    });

    // Context: Page N > 1 fetch fails and passes an errorMessage while isLoadingMore is false.
    // Expected result: Renders the error message and Retry button with zero BackdropFilter layers, and invokes onRetry when tapped.
    testWidgets('build_errorMessage_rendersRetryActionAndInvokesCallback', (
      WidgetTester tester,
    ) async {
      int retryCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: buildDarkTheme(),
          home: Scaffold(
            body: GlassPaginationFooterWidget(
              isLoadingMore: false,
              loadingLabel: 'Loading more movies...',
              errorMessage: "Couldn't load more movies.",
              retryActionLabel: 'Retry',
              onRetry: () {
                retryCount += 1;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text("Couldn't load more movies."), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.byType(BackdropFilter), findsNothing);

      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(retryCount, 1);
    });
  });
}

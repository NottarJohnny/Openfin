import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('ComponentVariantHostWidgetTest', () {
    ThemeData buildDarkTheme() {
      return OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );
    }

    // Context: ComponentVariantHostWidget wraps a healthy variant builder.
    // Expected result: Renders the active variant subtree directly without displaying any error fallback.
    testWidgets('build_healthyVariantBuilder_rendersVariantWidget', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildDarkTheme(),
          home: Scaffold(
            body: ComponentVariantHostWidget(
              slotId: 'media.carousel',
              variantId: 'carousel.classic_poster_rail',
              componentDisplayName: 'Classic Poster Rail',
              isDefaultVariant: true,
              fallbackTitle: 'Component unavailable',
              fallbackMessage: 'Isolated fallback message.',
              retryLabel: 'Retry',
              resetToDefaultLabel: 'Reset to Default Variant',
              onResetToDefaultPressed: () {},
              builder: (BuildContext _) =>
                  const Text('Healthy Carousel Variant'),
            ),
          ),
        ),
      );

      expect(find.text('Healthy Carousel Variant'), findsOneWidget);
      expect(find.text('Component unavailable'), findsNothing);
      expect(find.text('Reset to Default Variant'), findsNothing);
    });

    // Context: A non-default variant builder throws during build inside ComponentVariantHostWidget.
    // Expected result: Displays the zero-blur fallback card with both Retry and Reset to Default Variant actions.
    testWidgets(
      'build_nonDefaultVariantThrows_displaysRetryAndResetToDefault',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildDarkTheme(),
            home: Scaffold(
              body: ComponentVariantHostWidget(
                slotId: 'media.carousel',
                variantId: 'carousel.spotlight_backdrop',
                componentDisplayName: 'Spotlight Backdrop',
                isDefaultVariant: false,
                fallbackTitle: 'Component unavailable',
                fallbackMessage: 'Isolated fallback message.',
                retryLabel: 'Retry',
                resetToDefaultLabel: 'Reset to Default Variant',
                onResetToDefaultPressed: () {},
                onError: (_, _, _) {},
                builder: (BuildContext _) {
                  throw StateError('Simulated Spotlight build crash');
                },
              ),
            ),
          ),
        );

        expect(find.text('Component unavailable'), findsOneWidget);
        expect(find.text('Spotlight Backdrop'), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);
        expect(find.text('Reset to Default Variant'), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);
      },
    );

    // Context: The slot's default variant throws during build inside ComponentVariantHostWidget.
    // Expected result: Displays Retry while hiding the redundant Reset to Default Variant button.
    testWidgets('build_defaultVariantThrows_hidesResetToDefault', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildDarkTheme(),
          home: Scaffold(
            body: ComponentVariantHostWidget(
              slotId: 'media.carousel',
              variantId: 'carousel.classic_poster_rail',
              componentDisplayName: 'Classic Poster Rail',
              isDefaultVariant: true,
              fallbackTitle: 'Component unavailable',
              fallbackMessage: 'Isolated fallback message.',
              retryLabel: 'Retry',
              resetToDefaultLabel: 'Reset to Default Variant',
              onResetToDefaultPressed: () {},
              onError: (_, _, _) {},
              builder: (BuildContext _) {
                throw StateError('Simulated Default build crash');
              },
            ),
          ),
        ),
      );

      expect(find.text('Component unavailable'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.text('Reset to Default Variant'), findsNothing);
    });

    // Context: A crashing non-default variant displays Reset to Default Variant and the user taps it.
    // Expected result: Invokes onResetToDefaultPressed once to allow immediate fallback recovery.
    testWidgets(
      'onResetToDefaultPressed_nonDefaultCrash_invokesResetCallback',
      (WidgetTester tester) async {
        int resetCallCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: buildDarkTheme(),
            home: Scaffold(
              body: ComponentVariantHostWidget(
                slotId: 'media.carousel',
                variantId: 'carousel.spotlight_backdrop',
                componentDisplayName: 'Spotlight Backdrop',
                isDefaultVariant: false,
                fallbackTitle: 'Component unavailable',
                fallbackMessage: 'Isolated fallback message.',
                retryLabel: 'Retry',
                resetToDefaultLabel: 'Reset to Default Variant',
                onResetToDefaultPressed: () {
                  resetCallCount++;
                },
                onError: (_, _, _) {},
                builder: (BuildContext _) {
                  throw StateError('Simulated Spotlight build crash');
                },
              ),
            ),
          ),
        );

        await tester.tap(find.text('Reset to Default Variant'));
        await tester.pump();

        expect(resetCallCount, 1);
      },
    );
  });
}

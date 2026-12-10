import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('GlassRangeInputRowWidgetTest', () {
    ThemeData buildDarkTheme() {
      return OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );
    }

    // Context: GlassRangeInputRowWidget renders with min/max labels, hints, and controllers without validation error.
    // Expected result: Displays section title, both min and max GlassTextFieldWidgets with numeric input type, and accepts user text entry.
    testWidgets(
      'build_noError_rendersSideBySideNumericInputsAndUpdatesControllers',
      (WidgetTester tester) async {
        final TextEditingController minController = TextEditingController();
        final TextEditingController maxController = TextEditingController();
        addTearDown(() {
          minController.dispose();
          maxController.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: buildDarkTheme(),
            home: Scaffold(
              body: GlassRangeInputRowWidget(
                sectionTitle: 'Release year',
                minLabel: 'From',
                maxLabel: 'To',
                minHintText: '1990',
                maxHintText: '2025',
                minController: minController,
                maxController: maxController,
                minFieldKey: const ValueKey<String>('range_min'),
                maxFieldKey: const ValueKey<String>('range_max'),
              ),
            ),
          ),
        );

        expect(find.text('Release year'), findsOneWidget);
        expect(find.text('From'), findsOneWidget);
        expect(find.text('To'), findsOneWidget);

        await tester.enterText(
          find.byKey(const ValueKey<String>('range_min')),
          '2000',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('range_max')),
          '2024',
        );
        await tester.pump();

        expect(minController.text, '2000');
        expect(maxController.text, '2024');
      },
    );

    // Context: GlassRangeInputRowWidget receives a non-empty inline errorText and allowDecimal: true.
    // Expected result: Displays the localized validation error message beneath the pair and enables decimal keyboard input.
    testWidgets(
      'build_withErrorAndAllowDecimal_displaysErrorAndDecimalKeyboard',
      (WidgetTester tester) async {
        final TextEditingController minController = TextEditingController();
        final TextEditingController maxController = TextEditingController();
        addTearDown(() {
          minController.dispose();
          maxController.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: buildDarkTheme(),
            home: Scaffold(
              body: GlassRangeInputRowWidget(
                sectionTitle: 'Rating',
                minLabel: 'Min',
                maxLabel: 'Max',
                minController: minController,
                maxController: maxController,
                allowDecimal: true,
                errorText: 'Minimum cannot exceed maximum.',
                minFieldKey: const ValueKey<String>('range_min'),
                maxFieldKey: const ValueKey<String>('range_max'),
              ),
            ),
          ),
        );

        expect(find.text('Minimum cannot exceed maximum.'), findsOneWidget);
        final GlassTextFieldWidget minField = tester
            .widget<GlassTextFieldWidget>(
              find.byKey(const ValueKey<String>('range_min')),
            );
        expect(
          minField.keyboardType,
          const TextInputType.numberWithOptions(decimal: true),
        );
      },
    );
  });
}

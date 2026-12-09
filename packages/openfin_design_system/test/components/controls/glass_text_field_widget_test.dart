import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('GlassTextFieldWidgetTest', () {
    // Context: GlassTextFieldWidget is configured with obscureText=true and rendered in both normal and Reduced Transparency modes.
    // Expected result: Tapping the suffix icon toggles TextField.obscureText between hidden and visible, renders zero BackdropFilter layers, and switches to opaque fill color under Reduced Transparency.
    testWidgets(
      'build_obscureToggle_togglesPasswordVisibilityAndSupportsReducedTransparency',
      (WidgetTester tester) async {
        final ThemeData normalTheme = OpenfinThemeBuilder.buildThemeData(
          configuration: const OpenfinThemeConfiguration(),
          brightness: Brightness.dark,
        );
        final ThemeData reducedTheme = OpenfinThemeBuilder.buildThemeData(
          configuration: const OpenfinThemeConfiguration(
            reducedTransparency: true,
          ),
          brightness: Brightness.dark,
        );
        final OpenfinGlassThemeExtension reducedGlassExtension = reducedTheme
            .extension<OpenfinGlassThemeExtension>()!;

        final TextEditingController passwordController = TextEditingController(
          text: 'secret-pass',
        );
        addTearDown(passwordController.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: normalTheme,
            home: Scaffold(
              body: GlassTextFieldWidget(
                label: 'Password',
                controller: passwordController,
                obscureText: true,
                showPasswordTooltip: 'Show password',
                hidePasswordTooltip: 'Hide password',
              ),
            ),
          ),
        );

        expect(find.byType(BackdropFilter), findsNothing);
        expect(
          tester.widget<TextField>(find.byType(TextField)).obscureText,
          isTrue,
        );
        expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);

        await tester.tap(find.byType(IconButton));
        await tester.pump();

        expect(
          tester.widget<TextField>(find.byType(TextField)).obscureText,
          isFalse,
        );
        expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);

        await tester.tap(find.byType(IconButton));
        await tester.pump();

        expect(
          tester.widget<TextField>(find.byType(TextField)).obscureText,
          isTrue,
        );

        // Re-render under Reduced Transparency and verify opaque fill token and zero blur.
        await tester.pumpWidget(
          MaterialApp(
            theme: reducedTheme,
            home: Scaffold(
              body: GlassTextFieldWidget(
                label: 'Password',
                controller: passwordController,
                obscureText: true,
                showPasswordTooltip: 'Show password',
                hidePasswordTooltip: 'Hide password',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(BackdropFilter), findsNothing);
        final TextField reducedTextField = tester.widget<TextField>(
          find.byType(TextField),
        );
        expect(
          reducedTextField.decoration?.fillColor,
          reducedGlassExtension.subtleSurface.opaqueFillColor,
        );
      },
    );
  });
}

import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('OpenfinThemePreferencesTest', () {
    // Context: OpenfinThemePreferences.defaultPreferences is inspected on initial launch.
    // Expected result: Uses system themeMode, defaultPalette, reducedTransparency false, and isDefault true.
    test('defaultPreferences_initialValues_usesExpectedDefaults', () {
      const OpenfinThemePreferences defaults =
          OpenfinThemePreferences.defaultPreferences;

      expect(defaults.themeMode, OpenfinThemeMode.system);
      expect(defaults.accentPalette, OpenfinAccentPalette.defaultPalette);
      expect(defaults.reducedTransparency, isFalse);
      expect(defaults.isDefault, isTrue);
    });

    // Context: copyWith toggles only reducedTransparency to true on defaultPreferences.
    // Expected result: Returns a new instance with reducedTransparency true, preserved mode/palette, and isDefault false.
    test('copyWith_reducedTransparencyEnabled_marksPreferencesNonDefault', () {
      final OpenfinThemePreferences reducedPreferences = OpenfinThemePreferences
          .defaultPreferences
          .copyWith(reducedTransparency: true);

      expect(reducedPreferences.themeMode, OpenfinThemeMode.system);
      expect(
        reducedPreferences.accentPalette,
        OpenfinAccentPalette.defaultPalette,
      );
      expect(reducedPreferences.reducedTransparency, isTrue);
      expect(reducedPreferences.isDefault, isFalse);
    });

    // Context: Two OpenfinThemePreferences instances differ only in reducedTransparency, while a third matches the first.
    // Expected result: Matching instances have equal values and hashCodes; differing reducedTransparency breaks equality.
    test('equality_differentReducedTransparency_returnsFalse', () {
      const OpenfinThemePreferences firstPreferences = OpenfinThemePreferences(
        themeMode: OpenfinThemeMode.dark,
        accentPalette: OpenfinAccentPalette.defaultPalette,
      );
      const OpenfinThemePreferences matchingPreferences =
          OpenfinThemePreferences(
            themeMode: OpenfinThemeMode.dark,
            accentPalette: OpenfinAccentPalette.defaultPalette,
          );
      const OpenfinThemePreferences reducedPreferences =
          OpenfinThemePreferences(
            themeMode: OpenfinThemeMode.dark,
            accentPalette: OpenfinAccentPalette.defaultPalette,
            reducedTransparency: true,
          );

      expect(firstPreferences, equals(matchingPreferences));
      expect(firstPreferences.hashCode, equals(matchingPreferences.hashCode));
      expect(firstPreferences, isNot(equals(reducedPreferences)));
      expect(
        reducedPreferences.toString(),
        contains('reducedTransparency: true'),
      );
    });
  });
}

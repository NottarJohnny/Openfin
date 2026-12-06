import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playfin_core/playfin_core.dart';
import 'package:playfin_mobile/src/theme/playfin_mobile_theme_builder.dart';

void main() {
  group('PlayfinMobileThemeBuilderTest', () {
    // Context: Light and Dark Material 3 themes are generated for both default and extreme high/low luminance 3-role accent palettes.
    // Expected result: All three accent roles map accurately into ColorScheme and every role foreground satisfies WCAG AA (>= 4.5:1) contrast.
    test(
      'buildThemeData_lightAndDark_appliesThreeAccentRolesWithAccessibleContrast',
      () {
        const List<PlayfinAccentPalette> testPalettes = <PlayfinAccentPalette>[
          PlayfinAccentPalette.defaultPalette,
          PlayfinAccentPalette(
            primaryColorValue: 0xFFFFF59D,
            secondaryColorValue: 0xFF000000,
            tertiaryColorValue: 0xFF00E5FF,
          ),
          PlayfinAccentPalette(
            primaryColorValue: 0xFFFFFFFF,
            secondaryColorValue: 0xFFE11D48,
            tertiaryColorValue: 0xFF059669,
          ),
        ];

        const double minimumWcagAaContrastRatio = 4.5;

        for (final PlayfinAccentPalette accentPalette in testPalettes) {
          for (final Brightness brightness in Brightness.values) {
            final PlayfinThemePreferences themePreferences =
                PlayfinThemePreferences(
                  themeMode: brightness == Brightness.dark
                      ? PlayfinThemeMode.dark
                      : PlayfinThemeMode.light,
                  accentPalette: accentPalette,
                );

            final ThemeData themeData =
                PlayfinMobileThemeBuilder.buildThemeData(
                  preferences: themePreferences,
                  brightness: brightness,
                );
            final ColorScheme colorScheme = themeData.colorScheme;

            expect(themeData.brightness, brightness);
            expect(colorScheme.primary, Color(accentPalette.primaryColorValue));
            expect(
              colorScheme.secondary,
              Color(accentPalette.secondaryColorValue),
            );
            expect(
              colorScheme.tertiary,
              Color(accentPalette.tertiaryColorValue),
            );

            expect(
              PlayfinMobileThemeBuilder.calculateContrastRatio(
                colorScheme.primary,
                colorScheme.onPrimary,
              ),
              greaterThanOrEqualTo(minimumWcagAaContrastRatio),
            );
            expect(
              PlayfinMobileThemeBuilder.calculateContrastRatio(
                colorScheme.primaryContainer,
                colorScheme.onPrimaryContainer,
              ),
              greaterThanOrEqualTo(minimumWcagAaContrastRatio),
            );
            expect(
              PlayfinMobileThemeBuilder.calculateContrastRatio(
                colorScheme.secondary,
                colorScheme.onSecondary,
              ),
              greaterThanOrEqualTo(minimumWcagAaContrastRatio),
            );
            expect(
              PlayfinMobileThemeBuilder.calculateContrastRatio(
                colorScheme.secondaryContainer,
                colorScheme.onSecondaryContainer,
              ),
              greaterThanOrEqualTo(minimumWcagAaContrastRatio),
            );
            expect(
              PlayfinMobileThemeBuilder.calculateContrastRatio(
                colorScheme.tertiary,
                colorScheme.onTertiary,
              ),
              greaterThanOrEqualTo(minimumWcagAaContrastRatio),
            );
            expect(
              PlayfinMobileThemeBuilder.calculateContrastRatio(
                colorScheme.tertiaryContainer,
                colorScheme.onTertiaryContainer,
              ),
              greaterThanOrEqualTo(minimumWcagAaContrastRatio),
            );
          }
        }
      },
    );

    // Context: Every pure-Dart PlayfinThemeMode enum value is converted to Flutter's ThemeMode.
    // Expected result: System, Light, and Dark map one-to-one to their corresponding ThemeMode values.
    test('resolveThemeMode_mapsAllPlayfinThemeModes', () {
      expect(
        PlayfinMobileThemeBuilder.resolveThemeMode(PlayfinThemeMode.system),
        ThemeMode.system,
      );
      expect(
        PlayfinMobileThemeBuilder.resolveThemeMode(PlayfinThemeMode.light),
        ThemeMode.light,
      );
      expect(
        PlayfinMobileThemeBuilder.resolveThemeMode(PlayfinThemeMode.dark),
        ThemeMode.dark,
      );
    });
  });
}

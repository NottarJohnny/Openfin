import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_mobile/src/theme/openfin_mobile_theme_builder.dart';

void main() {
  group('OpenfinMobileThemeBuilderTest', () {
    // Context: Light and Dark Material 3 themes are generated for both default and extreme high/low luminance 3-role accent palettes.
    // Expected result: All three accent roles map accurately into ColorScheme and every role foreground satisfies WCAG AA (>= 4.5:1) contrast.
    test(
      'buildThemeData_lightAndDark_appliesThreeAccentRolesWithAccessibleContrast',
      () {
        const List<OpenfinAccentPalette> testPalettes = <OpenfinAccentPalette>[
          OpenfinAccentPalette.defaultPalette,
          OpenfinAccentPalette(
            primaryColorValue: 0xFFFFF59D,
            secondaryColorValue: 0xFF000000,
            tertiaryColorValue: 0xFF00E5FF,
          ),
          OpenfinAccentPalette(
            primaryColorValue: 0xFFFFFFFF,
            secondaryColorValue: 0xFFE11D48,
            tertiaryColorValue: 0xFF059669,
          ),
          OpenfinAccentPalette(
            primaryColorValue: 0xFF7A7A7A,
            secondaryColorValue: 0xFF767676,
            tertiaryColorValue: 0xFF808080,
          ),
        ];

        const double minimumWcagAaContrastRatio = 4.5;

        for (final OpenfinAccentPalette accentPalette in testPalettes) {
          for (final Brightness brightness in Brightness.values) {
            final OpenfinThemePreferences themePreferences =
                OpenfinThemePreferences(
                  themeMode: brightness == Brightness.dark
                      ? OpenfinThemeMode.dark
                      : OpenfinThemeMode.light,
                  accentPalette: accentPalette,
                );

            final ThemeData themeData =
                OpenfinMobileThemeBuilder.buildThemeData(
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
              OpenfinMobileThemeBuilder.calculateContrastRatio(
                colorScheme.primary,
                colorScheme.onPrimary,
              ),
              greaterThanOrEqualTo(minimumWcagAaContrastRatio),
            );
            expect(
              OpenfinMobileThemeBuilder.calculateContrastRatio(
                colorScheme.primaryContainer,
                colorScheme.onPrimaryContainer,
              ),
              greaterThanOrEqualTo(minimumWcagAaContrastRatio),
            );
            expect(
              OpenfinMobileThemeBuilder.calculateContrastRatio(
                colorScheme.secondary,
                colorScheme.onSecondary,
              ),
              greaterThanOrEqualTo(minimumWcagAaContrastRatio),
            );
            expect(
              OpenfinMobileThemeBuilder.calculateContrastRatio(
                colorScheme.secondaryContainer,
                colorScheme.onSecondaryContainer,
              ),
              greaterThanOrEqualTo(minimumWcagAaContrastRatio),
            );
            expect(
              OpenfinMobileThemeBuilder.calculateContrastRatio(
                colorScheme.tertiary,
                colorScheme.onTertiary,
              ),
              greaterThanOrEqualTo(minimumWcagAaContrastRatio),
            );
            expect(
              OpenfinMobileThemeBuilder.calculateContrastRatio(
                colorScheme.tertiaryContainer,
                colorScheme.onTertiaryContainer,
              ),
              greaterThanOrEqualTo(minimumWcagAaContrastRatio),
            );
          }
        }
      },
    );

    // Context: Mid-luminance gray (#7A7A7A), bright yellow (#FFF59D), Openfin Ruby Crimson (#C81D25), and a mid-luminance grayscale sweep are evaluated.
    // Expected result: Falls back to pure black (#000000) on #7A7A7A, keeps midnight-slate (#0B1220) on bright fills, picks white (#FFFFFF) on Openfin Ruby Crimson, and guarantees >= 4.5:1 WCAG AA contrast across every step.
    test(
      'selectAccessibleForegroundColor_midLuminanceAndLightColors_satisfiesWcagAa',
      () {
        const double minimumWcagAaContrastRatio = 4.5;
        const Color midLuminanceGray = Color(0xFF7A7A7A);
        const Color brightYellowFill = Color(0xFFFFF59D);
        const Color openfinCrimsonFill = Color(
          OpenfinAccentPalette.defaultPrimaryColorValue,
        );

        final Color midLuminanceForeground =
            OpenfinMobileThemeBuilder.selectAccessibleForegroundColor(
              midLuminanceGray,
            );
        expect(midLuminanceForeground, const Color(0xFF000000));
        expect(
          OpenfinMobileThemeBuilder.calculateContrastRatio(
            midLuminanceGray,
            midLuminanceForeground,
          ),
          greaterThanOrEqualTo(minimumWcagAaContrastRatio),
        );

        final Color brightFillForeground =
            OpenfinMobileThemeBuilder.selectAccessibleForegroundColor(
              brightYellowFill,
            );
        expect(brightFillForeground, const Color(0xFF0B1220));
        expect(
          OpenfinMobileThemeBuilder.calculateContrastRatio(
            brightYellowFill,
            brightFillForeground,
          ),
          greaterThanOrEqualTo(minimumWcagAaContrastRatio),
        );

        final Color crimsonFillForeground =
            OpenfinMobileThemeBuilder.selectAccessibleForegroundColor(
              openfinCrimsonFill,
            );
        expect(crimsonFillForeground, const Color(0xFFFFFFFF));
        expect(
          OpenfinMobileThemeBuilder.calculateContrastRatio(
            openfinCrimsonFill,
            crimsonFillForeground,
          ),
          greaterThanOrEqualTo(minimumWcagAaContrastRatio),
        );

        for (int channelLevel = 0; channelLevel <= 255; channelLevel++) {
          final Color grayscaleColor = Color.fromARGB(
            255,
            channelLevel,
            channelLevel,
            channelLevel,
          );
          final Color selectedForeground =
              OpenfinMobileThemeBuilder.selectAccessibleForegroundColor(
                grayscaleColor,
              );
          expect(
            OpenfinMobileThemeBuilder.calculateContrastRatio(
              grayscaleColor,
              selectedForeground,
            ),
            greaterThanOrEqualTo(minimumWcagAaContrastRatio),
          );
        }
      },
    );

    // Context: Every pure-Dart OpenfinThemeMode enum value is converted to Flutter's ThemeMode.
    // Expected result: System, Light, and Dark map one-to-one to their corresponding ThemeMode values.
    test('resolveThemeMode_mapsAllOpenfinThemeModes', () {
      expect(
        OpenfinMobileThemeBuilder.resolveThemeMode(OpenfinThemeMode.system),
        ThemeMode.system,
      );
      expect(
        OpenfinMobileThemeBuilder.resolveThemeMode(OpenfinThemeMode.light),
        ThemeMode.light,
      );
      expect(
        OpenfinMobileThemeBuilder.resolveThemeMode(OpenfinThemeMode.dark),
        ThemeMode.dark,
      );
    });
  });
}

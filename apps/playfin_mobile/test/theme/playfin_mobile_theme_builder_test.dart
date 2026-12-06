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
          PlayfinAccentPalette(
            primaryColorValue: 0xFF7A7A7A,
            secondaryColorValue: 0xFF767676,
            tertiaryColorValue: 0xFF808080,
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

    // Context: Mid-luminance gray (#7A7A7A), bright yellow (#FFF59D), Playfin Ruby Crimson (#C81D25), and a mid-luminance grayscale sweep are evaluated.
    // Expected result: Falls back to pure black (#000000) on #7A7A7A, keeps midnight-slate (#0B1220) on bright fills, picks white (#FFFFFF) on Playfin Ruby Crimson, and guarantees >= 4.5:1 WCAG AA contrast across every step.
    test(
      'selectAccessibleForegroundColor_midLuminanceAndLightColors_satisfiesWcagAa',
      () {
        const double minimumWcagAaContrastRatio = 4.5;
        const Color midLuminanceGray = Color(0xFF7A7A7A);
        const Color brightYellowFill = Color(0xFFFFF59D);
        const Color playfinCrimsonFill = Color(
          PlayfinAccentPalette.defaultPrimaryColorValue,
        );

        final Color midLuminanceForeground =
            PlayfinMobileThemeBuilder.selectAccessibleForegroundColor(
              midLuminanceGray,
            );
        expect(midLuminanceForeground, const Color(0xFF000000));
        expect(
          PlayfinMobileThemeBuilder.calculateContrastRatio(
            midLuminanceGray,
            midLuminanceForeground,
          ),
          greaterThanOrEqualTo(minimumWcagAaContrastRatio),
        );

        final Color brightFillForeground =
            PlayfinMobileThemeBuilder.selectAccessibleForegroundColor(
              brightYellowFill,
            );
        expect(brightFillForeground, const Color(0xFF0B1220));
        expect(
          PlayfinMobileThemeBuilder.calculateContrastRatio(
            brightYellowFill,
            brightFillForeground,
          ),
          greaterThanOrEqualTo(minimumWcagAaContrastRatio),
        );

        final Color crimsonFillForeground =
            PlayfinMobileThemeBuilder.selectAccessibleForegroundColor(
              playfinCrimsonFill,
            );
        expect(crimsonFillForeground, const Color(0xFFFFFFFF));
        expect(
          PlayfinMobileThemeBuilder.calculateContrastRatio(
            playfinCrimsonFill,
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
              PlayfinMobileThemeBuilder.selectAccessibleForegroundColor(
                grayscaleColor,
              );
          expect(
            PlayfinMobileThemeBuilder.calculateContrastRatio(
              grayscaleColor,
              selectedForeground,
            ),
            greaterThanOrEqualTo(minimumWcagAaContrastRatio),
          );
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

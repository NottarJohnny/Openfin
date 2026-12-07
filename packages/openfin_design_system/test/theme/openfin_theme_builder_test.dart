import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('OpenfinThemeBuilderTest', () {
    // Context: OpenfinThemeBuilder generates Light and Dark ThemeData for both default Openfin Crimson and challenging mid/bright custom 3-role accents.
    // Expected result: Every primary, secondary, tertiary, and container foreground pair satisfies WCAG 2.1 AA (>= 4.5:1) contrast.
    test(
      'buildThemeData_lightAndDarkAccents_enforcesWcagAaAcrossAllThreeRoles',
      () {
        const List<OpenfinAccentColors> testedPalettes = <OpenfinAccentColors>[
          OpenfinAccentColors.defaultColors,
          OpenfinAccentColors(
            primary: Color(0xFF7A7A7A),
            secondary: Color(0xFFFFD60A),
            tertiary: Color(0xFF00E5FF),
          ),
        ];

        for (final OpenfinAccentColors accentPalette in testedPalettes) {
          for (final Brightness brightness in Brightness.values) {
            final ThemeData themeData = OpenfinThemeBuilder.buildThemeData(
              configuration: OpenfinThemeConfiguration(
                accentColors: accentPalette,
              ),
              brightness: brightness,
            );
            final ColorScheme colorScheme = themeData.colorScheme;

            expect(colorScheme.primary, accentPalette.primary);
            expect(colorScheme.secondary, accentPalette.secondary);
            expect(colorScheme.tertiary, accentPalette.tertiary);

            final List<(Color, Color, String)> contrastPairs =
                <(Color, Color, String)>[
                  (colorScheme.primary, colorScheme.onPrimary, 'primary'),
                  (
                    colorScheme.primaryContainer,
                    colorScheme.onPrimaryContainer,
                    'primaryContainer',
                  ),
                  (colorScheme.secondary, colorScheme.onSecondary, 'secondary'),
                  (
                    colorScheme.secondaryContainer,
                    colorScheme.onSecondaryContainer,
                    'secondaryContainer',
                  ),
                  (colorScheme.tertiary, colorScheme.onTertiary, 'tertiary'),
                  (
                    colorScheme.tertiaryContainer,
                    colorScheme.onTertiaryContainer,
                    'tertiaryContainer',
                  ),
                  (colorScheme.surface, colorScheme.onSurface, 'surface'),
                ];

            for (final (Color background, Color foreground, String roleName)
                in contrastPairs) {
              final double contrastRatio =
                  OpenfinContrastResolver.calculateContrastRatio(
                    background,
                    foreground,
                  );
              expect(
                contrastRatio,
                greaterThanOrEqualTo(
                  OpenfinContrastResolver.wcagAaMinimumContrastRatio,
                ),
                reason:
                    'Role $roleName in $brightness failed WCAG AA '
                    '(contrast: $contrastRatio).',
              );
            }
          }
        }
      },
    );

    // Context: OpenfinThemeBuilder builds themes with reducedTransparency disabled and enabled.
    // Expected result: Attaches OpenfinGlassThemeExtension, propagates isReducedTransparencyEnabled accurately, and keeps subtle blur at 0.0.
    test(
      'buildThemeData_reducedTransparencyFlag_propagatesToGlassExtension',
      () {
        final ThemeData standardDarkTheme = OpenfinThemeBuilder.buildThemeData(
          configuration: const OpenfinThemeConfiguration(),
          brightness: Brightness.dark,
        );
        final ThemeData reducedDarkTheme = OpenfinThemeBuilder.buildThemeData(
          configuration: const OpenfinThemeConfiguration(
            reducedTransparency: true,
          ),
          brightness: Brightness.dark,
        );

        final OpenfinGlassThemeExtension? standardExtension = standardDarkTheme
            .extension<OpenfinGlassThemeExtension>();
        final OpenfinGlassThemeExtension? reducedExtension = reducedDarkTheme
            .extension<OpenfinGlassThemeExtension>();

        expect(standardExtension, isNotNull);
        expect(reducedExtension, isNotNull);
        expect(standardExtension!.isReducedTransparencyEnabled, isFalse);
        expect(reducedExtension!.isReducedTransparencyEnabled, isTrue);
        expect(standardExtension.subtleSurface.blurSigma, 0.0);
        expect(standardExtension.regularSurface.blurSigma, greaterThan(0.0));
        expect(standardExtension.elevatedSurface.blurSigma, greaterThan(0.0));
        expect(standardExtension.dockSurface.blurSigma, greaterThan(0.0));
      },
    );

    // Context: OpenfinGlassThemeExtension.lerp interpolates between a Light extension (reducedTransparency false) and a Dark extension (reducedTransparency true).
    // Expected result: Smoothly interpolates canvas and surface tokens and flips isReducedTransparencyEnabled at factor 0.5.
    test(
      'lerp_betweenLightAndDarkExtensions_interpolatesTokensAndBooleanThreshold',
      () {
        final OpenfinGlassThemeExtension lightExtension =
            OpenfinThemeBuilder.buildGlassExtension(
              configuration: const OpenfinThemeConfiguration(),
              brightness: Brightness.light,
            );
        final OpenfinGlassThemeExtension darkReducedExtension =
            OpenfinThemeBuilder.buildGlassExtension(
              configuration: const OpenfinThemeConfiguration(
                reducedTransparency: true,
              ),
              brightness: Brightness.dark,
            );

        final OpenfinGlassThemeExtension quarterStep = lightExtension.lerp(
          darkReducedExtension,
          0.25,
        );
        final OpenfinGlassThemeExtension midpointStep = lightExtension.lerp(
          darkReducedExtension,
          0.5,
        );
        final OpenfinGlassThemeExtension finalStep = lightExtension.lerp(
          darkReducedExtension,
          1.0,
        );

        expect(
          quarterStep.canvasColor,
          Color.lerp(
            lightExtension.canvasColor,
            darkReducedExtension.canvasColor,
            0.25,
          ),
        );
        expect(quarterStep.isReducedTransparencyEnabled, isFalse);
        expect(midpointStep.isReducedTransparencyEnabled, isTrue);
        expect(finalStep.canvasColor, darkReducedExtension.canvasColor);
        expect(
          finalStep.regularSurface.opaqueFillColor,
          darkReducedExtension.regularSurface.opaqueFillColor,
        );
      },
    );
  });
}

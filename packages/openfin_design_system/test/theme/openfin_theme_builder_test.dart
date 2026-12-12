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

    // Context: OpenfinThemeBuilder builds the Warm Alabaster Cinema Light theme (standard and Reduced Transparency) alongside Dark Cinema.
    // Expected result: Warm Alabaster Light uses #E4E0DA canvas, calibrated surface fills/borders, #181512/#4A433C text inks, calibrated semantic status tones, WCAG AA/AAA contrast, opaque Reduced Transparency borders, and leaves Dark Cinema (#09090D) untouched.
    test(
      'buildThemeData_warmAlabasterLightAndDarkCinema_matchesCalibratedTokensAndContrast',
      () {
        final ThemeData lightTheme = OpenfinThemeBuilder.buildThemeData(
          configuration: const OpenfinThemeConfiguration(),
          brightness: Brightness.light,
        );
        final OpenfinGlassThemeExtension lightGlass = lightTheme
            .extension<OpenfinGlassThemeExtension>()!;
        final ThemeData lightReducedTheme = OpenfinThemeBuilder.buildThemeData(
          configuration: const OpenfinThemeConfiguration(
            reducedTransparency: true,
          ),
          brightness: Brightness.light,
        );
        final OpenfinGlassThemeExtension lightReducedGlass = lightReducedTheme
            .extension<OpenfinGlassThemeExtension>()!;

        // Warm Alabaster Cinema canvas & text inks.
        expect(lightGlass.canvasColor, const Color(0xFFE4E0DA));
        expect(lightTheme.scaffoldBackgroundColor, const Color(0xFFE4E0DA));
        expect(lightTheme.colorScheme.onSurface, const Color(0xFF181512));
        expect(
          lightTheme.colorScheme.onSurfaceVariant,
          const Color(0xFF4A433C),
        );

        // Warm Alabaster surface fills & borders (Regular / Subtle / Elevated / Dock).
        expect(
          lightGlass.subtleSurface.translucentFillColor,
          const Color(0xE6FDFCFA),
        );
        expect(
          lightGlass.subtleSurface.opaqueFillColor,
          const Color(0xFFFDFCFA),
        );
        expect(lightGlass.subtleSurface.borderColor, const Color(0x29181512));
        expect(
          lightGlass.subtleSurface.opaqueBorderColor,
          const Color(0xFFB8B0A4),
        );

        expect(
          lightGlass.regularSurface.translucentFillColor,
          const Color(0xDBF6F4F0),
        );
        expect(
          lightGlass.regularSurface.opaqueFillColor,
          const Color(0xFFF6F4F0),
        );
        expect(lightGlass.regularSurface.borderColor, const Color(0x24181512));
        expect(
          lightGlass.regularSurface.opaqueBorderColor,
          const Color(0xFFC4BDB3),
        );

        expect(
          lightGlass.elevatedSurface.translucentFillColor,
          const Color(0xF0FFFFFF),
        );
        expect(
          lightGlass.elevatedSurface.opaqueFillColor,
          const Color(0xFFFFFFFF),
        );
        expect(lightGlass.elevatedSurface.borderColor, const Color(0x2E181512));
        expect(
          lightGlass.elevatedSurface.opaqueBorderColor,
          const Color(0xFFAAA194),
        );

        expect(
          lightGlass.dockSurface.translucentFillColor,
          const Color(0xF0FFFFFF),
        );
        expect(lightGlass.dockSurface.opaqueFillColor, const Color(0xFFFFFFFF));
        expect(lightGlass.dockSurface.borderColor, const Color(0x33181512));
        expect(
          lightGlass.dockSurface.opaqueBorderColor,
          const Color(0xFF9E9588),
        );

        // Reduced Transparency resolves opaque borders cleanly.
        expect(lightReducedGlass.isReducedTransparencyEnabled, isTrue);
        expect(
          lightReducedGlass.regularSurface.resolveBorderColor(
            isReducedTransparencyActive: true,
          ),
          const Color(0xFFC4BDB3),
        );
        expect(
          lightReducedGlass.subtleSurface.resolveBorderColor(
            isReducedTransparencyActive: true,
          ),
          const Color(0xFFB8B0A4),
        );

        // Calibrated semantic status tones for Light mode.
        expect(lightGlass.positiveColor, const Color(0xFF047857));
        expect(lightGlass.warningColor, const Color(0xFFB45309));
        expect(lightGlass.infoColor, const Color(0xFF0369A1));
        expect(lightGlass.dangerColor, const Color(0xFFB91C1C));

        // WCAG AAA (>= 7:1) for primary ink and AA (>= 4.5:1) for secondary ink across light surfaces.
        final List<Color> lightSurfaces = <Color>[
          lightGlass.canvasColor,
          lightGlass.regularSurface.opaqueFillColor,
          lightGlass.subtleSurface.opaqueFillColor,
          lightGlass.elevatedSurface.opaqueFillColor,
          lightGlass.dockSurface.opaqueFillColor,
        ];
        for (final Color surface in lightSurfaces) {
          expect(
            OpenfinContrastResolver.calculateContrastRatio(
              surface,
              lightTheme.colorScheme.onSurface,
            ),
            greaterThanOrEqualTo(7.0),
          );
          expect(
            OpenfinContrastResolver.calculateContrastRatio(
              surface,
              lightTheme.colorScheme.onSurfaceVariant,
            ),
            greaterThanOrEqualTo(
              OpenfinContrastResolver.wcagAaMinimumContrastRatio,
            ),
          );
        }

        // WCAG AA (>= 4.5:1) on all four semantic status tones with resolved badge foregrounds.
        for (final Color statusTone in <Color>[
          lightGlass.positiveColor,
          lightGlass.warningColor,
          lightGlass.infoColor,
          lightGlass.dangerColor,
        ]) {
          final Color badgeInk =
              OpenfinContrastResolver.selectAccessibleForegroundColor(
                statusTone,
              );
          expect(
            OpenfinContrastResolver.calculateContrastRatio(
              statusTone,
              badgeInk,
            ),
            greaterThanOrEqualTo(
              OpenfinContrastResolver.wcagAaMinimumContrastRatio,
            ),
          );
        }

        // Dark Cinema remains untouched (#09090D canvas).
        final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
          configuration: const OpenfinThemeConfiguration(),
          brightness: Brightness.dark,
        );
        final OpenfinGlassThemeExtension darkGlass = darkTheme
            .extension<OpenfinGlassThemeExtension>()!;
        expect(darkGlass.canvasColor, const Color(0xFF09090D));
        expect(darkTheme.scaffoldBackgroundColor, const Color(0xFF09090D));
      },
    );
  });
}

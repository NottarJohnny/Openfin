import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('OpenfinAccentPaletteTest', () {
    // Context: OpenfinAccentPalette.defaultPalette and curated presets are inspected at startup.
    // Expected result: Default palette matches Openfin Crimson (#C81D25, #8C1D40, #E07A5F) and leads the presets list.
    test('defaultPalette_matchesOpenfinCrimsonDefaults', () {
      expect(OpenfinAccentPalette.defaultPrimaryColorValue, 0xFFC81D25);
      expect(OpenfinAccentPalette.defaultSecondaryColorValue, 0xFF8C1D40);
      expect(OpenfinAccentPalette.defaultTertiaryColorValue, 0xFFE07A5F);
      expect(
        OpenfinAccentPalette.defaultPalette,
        OpenfinAccentPalettePresets.openfinCrimson.palette,
      );
      expect(
        OpenfinAccentPalettePresets.presets.first,
        OpenfinAccentPalettePresets.openfinCrimson,
      );
    });

    // Context: A 3-role OpenfinAccentPalette is queried for each OpenfinAccentRole.
    // Expected result: colorValueForRole returns the exact ARGB integer assigned to each role.
    test('colorValueForRole_returnsMatchingRoleColor', () {
      const OpenfinAccentPalette customPalette = OpenfinAccentPalette(
        primaryColorValue: OpenfinAccentPalettePresets.cobaltBlueSwatch,
        secondaryColorValue: OpenfinAccentPalettePresets.deepTealSwatch,
        tertiaryColorValue: OpenfinAccentPalettePresets.royalVioletSwatch,
      );

      expect(
        customPalette.colorValueForRole(OpenfinAccentRole.primary),
        OpenfinAccentPalettePresets.cobaltBlueSwatch,
      );
      expect(
        customPalette.colorValueForRole(OpenfinAccentRole.secondary),
        OpenfinAccentPalettePresets.deepTealSwatch,
      );
      expect(
        customPalette.colorValueForRole(OpenfinAccentRole.tertiary),
        OpenfinAccentPalettePresets.royalVioletSwatch,
      );
    });

    // Context: copyWithRole is invoked sequentially for primary, secondary, and tertiary roles.
    // Expected result: Only the targeted role changes while the other two roles remain intact.
    test('copyWithRole_updatesOnlyTargetRole', () {
      const OpenfinAccentPalette initialPalette =
          OpenfinAccentPalette.defaultPalette;

      final OpenfinAccentPalette updatedPrimaryPalette = initialPalette
          .copyWithRole(
            role: OpenfinAccentRole.primary,
            colorValue: OpenfinAccentPalettePresets.crimsonRoseSwatch,
          );
      expect(
        updatedPrimaryPalette.primaryColorValue,
        OpenfinAccentPalettePresets.crimsonRoseSwatch,
      );
      expect(
        updatedPrimaryPalette.secondaryColorValue,
        initialPalette.secondaryColorValue,
      );
      expect(
        updatedPrimaryPalette.tertiaryColorValue,
        initialPalette.tertiaryColorValue,
      );

      final OpenfinAccentPalette updatedSecondaryPalette = initialPalette
          .copyWithRole(
            role: OpenfinAccentRole.secondary,
            colorValue: OpenfinAccentPalettePresets.sunsetAmberSwatch,
          );
      expect(
        updatedSecondaryPalette.primaryColorValue,
        initialPalette.primaryColorValue,
      );
      expect(
        updatedSecondaryPalette.secondaryColorValue,
        OpenfinAccentPalettePresets.sunsetAmberSwatch,
      );
      expect(
        updatedSecondaryPalette.tertiaryColorValue,
        initialPalette.tertiaryColorValue,
      );

      final OpenfinAccentPalette updatedTertiaryPalette = initialPalette
          .copyWithRole(
            role: OpenfinAccentRole.tertiary,
            colorValue: OpenfinAccentPalettePresets.emeraldSwatch,
          );
      expect(
        updatedTertiaryPalette.primaryColorValue,
        initialPalette.primaryColorValue,
      );
      expect(
        updatedTertiaryPalette.secondaryColorValue,
        initialPalette.secondaryColorValue,
      );
      expect(
        updatedTertiaryPalette.tertiaryColorValue,
        OpenfinAccentPalettePresets.emeraldSwatch,
      );
    });
  });
}

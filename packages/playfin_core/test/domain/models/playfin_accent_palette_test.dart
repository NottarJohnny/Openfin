import 'package:playfin_core/playfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('PlayfinAccentPaletteTest', () {
    // Context: PlayfinAccentPalette.defaultPalette and curated presets are inspected at startup.
    // Expected result: Default palette matches Playfin Crimson (#C81D25, #8C1D40, #E07A5F) and leads the presets list.
    test('defaultPalette_matchesPlayfinCrimsonDefaults', () {
      expect(PlayfinAccentPalette.defaultPrimaryColorValue, 0xFFC81D25);
      expect(PlayfinAccentPalette.defaultSecondaryColorValue, 0xFF8C1D40);
      expect(PlayfinAccentPalette.defaultTertiaryColorValue, 0xFFE07A5F);
      expect(
        PlayfinAccentPalette.defaultPalette,
        PlayfinAccentPalettePresets.playfinCrimson.palette,
      );
      expect(
        PlayfinAccentPalettePresets.presets.first,
        PlayfinAccentPalettePresets.playfinCrimson,
      );
    });

    // Context: A 3-role PlayfinAccentPalette is queried for each PlayfinAccentRole.
    // Expected result: colorValueForRole returns the exact ARGB integer assigned to each role.
    test('colorValueForRole_returnsMatchingRoleColor', () {
      const PlayfinAccentPalette customPalette = PlayfinAccentPalette(
        primaryColorValue: PlayfinAccentPalettePresets.cobaltBlueSwatch,
        secondaryColorValue: PlayfinAccentPalettePresets.deepTealSwatch,
        tertiaryColorValue: PlayfinAccentPalettePresets.royalVioletSwatch,
      );

      expect(
        customPalette.colorValueForRole(PlayfinAccentRole.primary),
        PlayfinAccentPalettePresets.cobaltBlueSwatch,
      );
      expect(
        customPalette.colorValueForRole(PlayfinAccentRole.secondary),
        PlayfinAccentPalettePresets.deepTealSwatch,
      );
      expect(
        customPalette.colorValueForRole(PlayfinAccentRole.tertiary),
        PlayfinAccentPalettePresets.royalVioletSwatch,
      );
    });

    // Context: copyWithRole is invoked sequentially for primary, secondary, and tertiary roles.
    // Expected result: Only the targeted role changes while the other two roles remain intact.
    test('copyWithRole_updatesOnlyTargetRole', () {
      const PlayfinAccentPalette initialPalette =
          PlayfinAccentPalette.defaultPalette;

      final PlayfinAccentPalette updatedPrimaryPalette = initialPalette
          .copyWithRole(
            role: PlayfinAccentRole.primary,
            colorValue: PlayfinAccentPalettePresets.crimsonRoseSwatch,
          );
      expect(
        updatedPrimaryPalette.primaryColorValue,
        PlayfinAccentPalettePresets.crimsonRoseSwatch,
      );
      expect(
        updatedPrimaryPalette.secondaryColorValue,
        initialPalette.secondaryColorValue,
      );
      expect(
        updatedPrimaryPalette.tertiaryColorValue,
        initialPalette.tertiaryColorValue,
      );

      final PlayfinAccentPalette updatedSecondaryPalette = initialPalette
          .copyWithRole(
            role: PlayfinAccentRole.secondary,
            colorValue: PlayfinAccentPalettePresets.sunsetAmberSwatch,
          );
      expect(
        updatedSecondaryPalette.primaryColorValue,
        initialPalette.primaryColorValue,
      );
      expect(
        updatedSecondaryPalette.secondaryColorValue,
        PlayfinAccentPalettePresets.sunsetAmberSwatch,
      );
      expect(
        updatedSecondaryPalette.tertiaryColorValue,
        initialPalette.tertiaryColorValue,
      );

      final PlayfinAccentPalette updatedTertiaryPalette = initialPalette
          .copyWithRole(
            role: PlayfinAccentRole.tertiary,
            colorValue: PlayfinAccentPalettePresets.emeraldSwatch,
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
        PlayfinAccentPalettePresets.emeraldSwatch,
      );
    });
  });
}

import 'package:openfin_core/openfin_core.dart';

import 'generated/openfin_mobile_localizations.dart';

/// Resolves localized labels for [OpenfinAccentPalettePreset] items and
/// [OpenfinAccentRole] values so widgets never hardcode appearance strings.
abstract final class AccentPresetLabelResolver {
  /// Returns the localized display name for [preset].
  static String resolvePresetName({
    required OpenfinMobileLocalizations localizations,
    required OpenfinAccentPalettePreset preset,
  }) {
    return switch (preset.localizationKey) {
      OpenfinAccentPalettePresets.openfinCrimsonLocalizationKey =>
        localizations.accentPresetOpenfinCrimson,
      OpenfinAccentPalettePresets.openfinAuroraLocalizationKey =>
        localizations.accentPresetOpenfinAurora,
      OpenfinAccentPalettePresets.cinemaVioletLocalizationKey =>
        localizations.accentPresetCinemaViolet,
      OpenfinAccentPalettePresets.emeraldStudioLocalizationKey =>
        localizations.accentPresetEmeraldStudio,
      OpenfinAccentPalettePresets.sunsetAmberLocalizationKey =>
        localizations.accentPresetSunsetAmber,
      _ => localizations.accentPresetOpenfinCrimson,
    };
  }

  /// Returns the localized semantic role label for [role].
  static String resolveRoleLabel({
    required OpenfinMobileLocalizations localizations,
    required OpenfinAccentRole role,
  }) {
    return switch (role) {
      OpenfinAccentRole.primary => localizations.accentRolePrimary,
      OpenfinAccentRole.secondary => localizations.accentRoleSecondary,
      OpenfinAccentRole.tertiary => localizations.accentRoleTertiary,
    };
  }
}

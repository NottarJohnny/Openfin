import 'package:playfin_core/playfin_core.dart';

import 'generated/playfin_mobile_localizations.dart';

/// Resolves localized labels for [PlayfinAccentPalettePreset] items and
/// [PlayfinAccentRole] values so widgets never hardcode appearance strings.
abstract final class AccentPresetLabelResolver {
  /// Returns the localized display name for [preset].
  static String resolvePresetName({
    required PlayfinMobileLocalizations localizations,
    required PlayfinAccentPalettePreset preset,
  }) {
    return switch (preset.localizationKey) {
      PlayfinAccentPalettePresets.playfinCrimsonLocalizationKey =>
        localizations.accentPresetPlayfinCrimson,
      PlayfinAccentPalettePresets.playfinAuroraLocalizationKey =>
        localizations.accentPresetPlayfinAurora,
      PlayfinAccentPalettePresets.cinemaVioletLocalizationKey =>
        localizations.accentPresetCinemaViolet,
      PlayfinAccentPalettePresets.emeraldStudioLocalizationKey =>
        localizations.accentPresetEmeraldStudio,
      PlayfinAccentPalettePresets.sunsetAmberLocalizationKey =>
        localizations.accentPresetSunsetAmber,
      _ => localizations.accentPresetPlayfinCrimson,
    };
  }

  /// Returns the localized semantic role label for [role].
  static String resolveRoleLabel({
    required PlayfinMobileLocalizations localizations,
    required PlayfinAccentRole role,
  }) {
    return switch (role) {
      PlayfinAccentRole.primary => localizations.accentRolePrimary,
      PlayfinAccentRole.secondary => localizations.accentRoleSecondary,
      PlayfinAccentRole.tertiary => localizations.accentRoleTertiary,
    };
  }
}

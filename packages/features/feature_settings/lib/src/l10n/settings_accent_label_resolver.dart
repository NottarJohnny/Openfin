import 'package:openfin_core/openfin_core.dart';

import 'generated/feature_settings_localizations.dart';

/// Resolves localized labels for `openfin_core` curated accent palette presets
/// and semantic accent color roles inside `feature_settings`.
abstract final class SettingsAccentLabelResolver {
  /// Returns the localized display name for [preset].
  static String resolvePresetName({
    required FeatureSettingsLocalizations localizations,
    required OpenfinAccentPalettePreset preset,
  }) {
    return switch (preset.localizationKey) {
      'accentPresetOpenfinCrimson' => localizations.accentPresetOpenfinCrimson,
      'accentPresetOpenfinAurora' => localizations.accentPresetOpenfinAurora,
      'accentPresetCinemaViolet' => localizations.accentPresetCinemaViolet,
      'accentPresetEmeraldStudio' => localizations.accentPresetEmeraldStudio,
      'accentPresetSunsetAmber' => localizations.accentPresetSunsetAmber,
      _ => localizations.accentPresetOpenfinCrimson,
    };
  }

  /// Returns the localized label for the semantic accent [role].
  static String resolveRoleLabel({
    required FeatureSettingsLocalizations localizations,
    required OpenfinAccentRole role,
  }) {
    return switch (role) {
      OpenfinAccentRole.primary => localizations.accentRolePrimary,
      OpenfinAccentRole.secondary => localizations.accentRoleSecondary,
      OpenfinAccentRole.tertiary => localizations.accentRoleTertiary,
    };
  }
}

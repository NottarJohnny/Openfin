/// Typed localization key constants attached to `PlayfinError.localizationKey`.
///
/// UI packages resolve these keys against their localized ARB bundles so core
/// services never embed untranslated or hardcoded end-user copy.
abstract final class PlayfinErrorLocalizationKeys {
  /// Localization key for blank or malformed locale tags.
  static const String invalidLocaleCode = 'errorInvalidLocaleCode';

  /// Localization key for theme preference updates with no changes specified.
  static const String emptyThemePreferencesUpdate =
      'errorEmptyThemePreferencesUpdate';

  /// Localization key for invalid or non-opaque accent color values.
  static const String invalidAccentColor = 'errorInvalidAccentColor';

  /// Localization key for unexpected fallback errors.
  static const String unexpected = 'errorUnexpected';
}

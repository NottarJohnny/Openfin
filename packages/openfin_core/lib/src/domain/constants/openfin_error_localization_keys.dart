/// Typed localization key constants attached to `OpenfinError.localizationKey`.
///
/// UI packages resolve these keys against their localized ARB bundles so core
/// services never embed untranslated or hardcoded end-user copy.
abstract final class OpenfinErrorLocalizationKeys {
  /// Localization key for blank or malformed locale tags.
  static const String invalidLocaleCode = 'errorInvalidLocaleCode';

  /// Localization key for theme preference updates with no changes specified.
  static const String emptyThemePreferencesUpdate =
      'errorEmptyThemePreferencesUpdate';

  /// Localization key for invalid or non-opaque accent color values.
  static const String invalidAccentColor = 'errorInvalidAccentColor';

  /// Localization key for attempts to disable a core-required module flag.
  static const String coreModuleCannotBeDisabled =
      'errorCoreModuleCannotBeDisabled';

  /// Localization key for unknown or unregistered feature flag lookups.
  static const String featureFlagNotFound = 'errorFeatureFlagNotFound';

  /// Localization key for corrupted local preferences recovered with defaults.
  static const String preferencesStorageCorrupted =
      'errorPreferencesStorageCorrupted';

  /// Localization key for failed local preference writes.
  static const String preferencesStorageWriteFailed =
      'errorPreferencesStorageWriteFailed';

  /// Localization key for blank or non-HTTP(S) server base URLs.
  static const String invalidServerUrl = 'errorInvalidServerUrl';

  /// Localization key for incomplete server session identity or token fields.
  static const String invalidServerCredentials =
      'errorInvalidServerCredentials';

  /// Localization key for corrupted encrypted server session records.
  static const String secureCredentialsCorrupted =
      'errorSecureCredentialsCorrupted';

  /// Localization key for locked or unreadable OS encrypted keyring reads.
  static const String secureStorageReadFailed = 'errorSecureStorageReadFailed';

  /// Localization key for failed OS encrypted keyring writes or deletions.
  static const String secureStorageWriteFailed =
      'errorSecureStorageWriteFailed';

  /// Localization key for unexpected fallback errors.
  static const String unexpected = 'errorUnexpected';
}

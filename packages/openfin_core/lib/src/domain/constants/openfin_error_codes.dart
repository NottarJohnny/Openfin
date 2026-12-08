/// Typed, machine-readable error code constants attached to `OpenfinError.code`.
///
/// Centralizing error codes eliminates raw string literals across services,
/// tests, and telemetry layers.
abstract final class OpenfinErrorCodes {
  /// Supplied locale tag was empty or contained only whitespace.
  static const String invalidLocaleCode = 'OPENFIN_INVALID_LOCALE_CODE';

  /// `UpdateThemePreferencesRequest` contained no fields to change.
  static const String emptyThemePreferencesUpdate =
      'OPENFIN_EMPTY_THEME_PREFERENCES_UPDATE';

  /// One or more supplied ARGB color values failed opaque 32-bit validation.
  static const String invalidAccentColor = 'OPENFIN_INVALID_ACCENT_COLOR';

  /// Attempted to disable a feature flag belonging to a core-required module
  /// (such as `Settings`).
  static const String coreModuleCannotBeDisabled =
      'OPENFIN_CORE_MODULE_CANNOT_BE_DISABLED';

  /// Requested feature flag identifier is not registered in the active catalog.
  static const String featureFlagNotFound = 'OPENFIN_FEATURE_FLAG_NOT_FOUND';

  /// Persisted local preferences payload was corrupted or unreadable and had to
  /// be recovered using safe defaults.
  static const String preferencesStorageCorrupted =
      'OPENFIN_PREFERENCES_STORAGE_CORRUPTED';

  /// Persisting updated preferences to local storage failed.
  static const String preferencesStorageWriteFailed =
      'OPENFIN_PREFERENCES_STORAGE_WRITE_FAILED';

  /// Fallback code used when an unexpected internal failure occurs.
  static const String unexpected = 'OPENFIN_UNEXPECTED_ERROR';
}

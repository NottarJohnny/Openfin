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

  /// Supplied server base URL was blank, lacked an `http`/`https` scheme, or
  /// contained disallowed userInfo, query, or fragment components.
  static const String invalidServerUrl = 'OPENFIN_INVALID_SERVER_URL';

  /// Required server session identity or secret token fields were blank.
  static const String invalidServerCredentials =
      'OPENFIN_INVALID_SERVER_CREDENTIALS';

  /// Encrypted credential record could not be decoded or failed schema checks.
  static const String secureCredentialsCorrupted =
      'OPENFIN_SECURE_CREDENTIALS_CORRUPTED';

  /// Reading from the host OS encrypted keyring failed or was locked.
  static const String secureStorageReadFailed =
      'OPENFIN_SECURE_STORAGE_READ_FAILED';

  /// Writing to or deleting from the host OS encrypted keyring failed.
  static const String secureStorageWriteFailed =
      'OPENFIN_SECURE_STORAGE_WRITE_FAILED';

  /// Fallback code used when an unexpected internal failure occurs.
  static const String unexpected = 'OPENFIN_UNEXPECTED_ERROR';
}

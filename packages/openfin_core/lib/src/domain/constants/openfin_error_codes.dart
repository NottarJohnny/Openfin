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

  /// Fallback code used when an unexpected internal failure occurs.
  static const String unexpected = 'OPENFIN_UNEXPECTED_ERROR';
}

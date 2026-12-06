/// Typed, machine-readable error code constants attached to `PlayfinError.code`.
///
/// Centralizing error codes eliminates raw string literals across services,
/// tests, and telemetry layers.
abstract final class PlayfinErrorCodes {
  /// Supplied locale tag was empty or contained only whitespace.
  static const String invalidLocaleCode = 'PLAYFIN_INVALID_LOCALE_CODE';

  /// `UpdateThemePreferencesRequest` contained no fields to change.
  static const String emptyThemePreferencesUpdate =
      'PLAYFIN_EMPTY_THEME_PREFERENCES_UPDATE';

  /// One or more supplied ARGB color values failed opaque 32-bit validation.
  static const String invalidAccentColor = 'PLAYFIN_INVALID_ACCENT_COLOR';

  /// Fallback code used when an unexpected internal failure occurs.
  static const String unexpected = 'PLAYFIN_UNEXPECTED_ERROR';
}

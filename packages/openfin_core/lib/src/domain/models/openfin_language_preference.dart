/// User-selectable application language preference persisted across restarts.
///
/// Pure-Dart representation decoupled from Flutter's `Locale` so
/// `openfin_core` remains UI-independent.
enum OpenfinLanguagePreference {
  /// Follow the host operating system's language (falling back to English for
  /// unsupported OS locales).
  system('system', null),

  /// Force English (`en`) across the entire application.
  english('en', 'en'),

  /// Force French (`fr`) across the entire application.
  french('fr', 'fr');

  const OpenfinLanguagePreference(this.storageValue, this.languageCode);

  /// Stable serialized value persisted in `LocalKeyValueStore`.
  final String storageValue;

  /// ISO 639-1 language code (`en` or `fr`), or `null` when [system] is
  /// selected.
  final String? languageCode;

  /// Parses a persisted [rawValue] into an [OpenfinLanguagePreference],
  /// returning `null` if [rawValue] is unrecognized or corrupted.
  static OpenfinLanguagePreference? tryFromStorageValue(String? rawValue) {
    if (rawValue == null) {
      return null;
    }
    final String normalizedValue = rawValue.trim().toLowerCase();
    for (final OpenfinLanguagePreference candidate
        in OpenfinLanguagePreference.values) {
      if (candidate.storageValue == normalizedValue) {
        return candidate;
      }
    }
    return null;
  }
}

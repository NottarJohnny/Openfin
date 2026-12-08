/// Minimal pure-Dart key-value persistence abstraction for non-sensitive local
/// application preferences (feature flags, theme, language).
///
/// App shells provide platform-backed implementations (for example,
/// `SharedPreferencesKeyValueStore` in `apps/openfin_mobile`), while unit tests
/// and pure-Dart environments use `InMemoryKeyValueStore`.
abstract interface class LocalKeyValueStore {
  /// Reads the stored string value for [key], or returns `null` if absent.
  Future<String?> readString(String key);

  /// Persists [value] under [key].
  Future<void> writeString(String key, String value);

  /// Removes any stored entry for [key].
  Future<void> remove(String key);
}

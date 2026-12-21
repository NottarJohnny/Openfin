import 'package:openfin_core/openfin_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Platform-backed implementation of `openfin_core`'s [LocalKeyValueStore]
/// delegating to `shared_preferences` for persistent non-sensitive TV
/// preferences (feature flags, TV overscan, language, theme, and transparency).
final class TvSharedPreferencesKeyValueStore implements LocalKeyValueStore {
  /// Creates a [TvSharedPreferencesKeyValueStore] wrapping [sharedPreferences].
  const TvSharedPreferencesKeyValueStore({
    required SharedPreferences sharedPreferences,
  }) : _sharedPreferences = sharedPreferences;

  final SharedPreferences _sharedPreferences;

  @override
  Future<String?> readString(String key) async {
    return _sharedPreferences.getString(key);
  }

  @override
  Future<void> writeString(String key, String value) async {
    await _sharedPreferences.setString(key, value);
  }

  @override
  Future<void> remove(String key) async {
    await _sharedPreferences.remove(key);
  }
}

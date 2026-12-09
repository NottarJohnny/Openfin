import '../../../domain/services/storage/local_key_value_store.dart';

/// Deterministic in-memory implementation of [LocalKeyValueStore].
///
/// Used as a safe default in pure-Dart tests and offline environments where a
/// platform storage adapter is not mounted.
final class InMemoryKeyValueStore implements LocalKeyValueStore {
  /// Creates an [InMemoryKeyValueStore], optionally pre-seeded with
  /// [initialEntries].
  InMemoryKeyValueStore({Map<String, String>? initialEntries})
    : _entries = <String, String>{...?initialEntries};

  final Map<String, String> _entries;

  @override
  Future<String?> readString(String key) async {
    return _entries[key];
  }

  @override
  Future<void> writeString(String key, String value) async {
    _entries[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    _entries.remove(key);
  }
}

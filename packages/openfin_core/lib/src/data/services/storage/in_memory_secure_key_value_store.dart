import '../../../domain/services/storage/secure_key_value_store.dart';

/// Deterministic pure-Dart in-memory implementation of [SecureKeyValueStore].
///
/// Used as a safe, isolated default in unit tests, widget tests, and headless
/// environments where an OS keyring plugin is not mounted. Kept completely
/// separate from `InMemoryKeyValueStore` so tests can assert zero cross-store
/// secret leakage.
final class InMemorySecureKeyValueStore implements SecureKeyValueStore {
  /// Creates an [InMemorySecureKeyValueStore], optionally pre-seeded with
  /// [initialEntries].
  InMemorySecureKeyValueStore({Map<String, String>? initialEntries})
    : _entries = <String, String>{...?initialEntries};

  /// Mutable in-memory secret entries keyed by storage key.
  final Map<String, String> _entries;

  @override
  Future<String?> readSecret(String key) async {
    return _entries[key];
  }

  @override
  Future<void> writeSecret(String key, String value) async {
    _entries[key] = value;
  }

  @override
  Future<void> deleteSecret(String key) async {
    _entries.remove(key);
  }
}

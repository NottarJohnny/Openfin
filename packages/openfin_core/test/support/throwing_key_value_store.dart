import 'package:openfin_core/openfin_core.dart';

/// Deterministic [LocalKeyValueStore] test double that throws configurable
/// exceptions on read, write, or remove operations to verify corruption
/// recovery and write-failure handling.
final class ThrowingKeyValueStore implements LocalKeyValueStore {
  /// Creates a [ThrowingKeyValueStore].
  ThrowingKeyValueStore({
    this.throwOnRead = false,
    this.throwOnWrite = false,
    this.throwOnRemove = false,
    Map<String, String>? initialEntries,
  }) : _entries = <String, String>{...?initialEntries};

  /// Whether [readString] throws a [StateError].
  final bool throwOnRead;

  /// Whether [writeString] throws a [StateError].
  final bool throwOnWrite;

  /// Whether [remove] throws a [StateError].
  final bool throwOnRemove;

  final Map<String, String> _entries;

  @override
  Future<String?> readString(String key) async {
    if (throwOnRead) {
      throw StateError('Simulated storage read failure for "$key".');
    }
    return _entries[key];
  }

  @override
  Future<void> writeString(String key, String value) async {
    if (throwOnWrite) {
      throw StateError('Simulated storage write failure for "$key".');
    }
    _entries[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    if (throwOnRemove) {
      throw StateError('Simulated storage remove failure for "$key".');
    }
    _entries.remove(key);
  }
}

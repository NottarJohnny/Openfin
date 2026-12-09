import 'package:openfin_core/openfin_core.dart';

/// Deterministic [SecureKeyValueStore] test double simulating a locked or
/// failing OS keyring by throwing configurable exceptions on read, write, or
/// delete operations.
///
/// Successful operations are delegated to an internal [InMemorySecureKeyValueStore]
/// so tests can pre-seed secrets and still observe untouched state.
final class ThrowingSecureKeyValueStore implements SecureKeyValueStore {
  /// Creates a [ThrowingSecureKeyValueStore].
  ThrowingSecureKeyValueStore({
    this.throwOnRead = false,
    this.throwOnWrite = false,
    this.throwOnDelete = false,
    Map<String, String>? initialEntries,
  }) : _delegateStore = InMemorySecureKeyValueStore(
         initialEntries: initialEntries,
       );

  /// Whether [readSecret] throws a [StateError].
  final bool throwOnRead;

  /// Whether [writeSecret] throws a [StateError].
  final bool throwOnWrite;

  /// Whether [deleteSecret] throws a [StateError].
  final bool throwOnDelete;

  final InMemorySecureKeyValueStore _delegateStore;

  @override
  Future<String?> readSecret(String key) async {
    if (throwOnRead) {
      throw StateError('Simulated locked keyring read failure for "$key".');
    }
    return _delegateStore.readSecret(key);
  }

  @override
  Future<void> writeSecret(String key, String value) async {
    if (throwOnWrite) {
      throw StateError('Simulated locked keyring write failure for "$key".');
    }
    await _delegateStore.writeSecret(key, value);
  }

  @override
  Future<void> deleteSecret(String key) async {
    if (throwOnDelete) {
      throw StateError('Simulated locked keyring delete failure for "$key".');
    }
    await _delegateStore.deleteSecret(key);
  }
}

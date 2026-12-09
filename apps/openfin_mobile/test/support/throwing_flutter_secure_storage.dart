import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// [FlutterSecureStorage] test double simulating a locked or unavailable OS
/// keyring by throwing a [StateError] from `read`, `write`, and `delete`.
///
/// Used to verify that `FlutterSecureStorageKeyValueStore` propagates keyring
/// failures instead of swallowing them or falling back to cleartext storage.
final class ThrowingFlutterSecureStorage extends FlutterSecureStorage {
  /// Creates a [ThrowingFlutterSecureStorage].
  const ThrowingFlutterSecureStorage();

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) {
    throw StateError('Simulated locked keyring read failure for "$key".');
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) {
    throw StateError('Simulated locked keyring write failure for "$key".');
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) {
    throw StateError('Simulated locked keyring delete failure for "$key".');
  }
}

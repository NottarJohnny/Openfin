import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:openfin_core/openfin_core.dart';

/// Platform-backed implementation of `openfin_core`'s [SecureKeyValueStore]
/// delegating to [FlutterSecureStorage] (Android Keystore / Tink Crypto) for
/// device-bound encrypted Jellyfin, Seerr, and WireGuard credentials on TV.
final class TvFlutterSecureStorageKeyValueStore implements SecureKeyValueStore {
  /// Creates a [TvFlutterSecureStorageKeyValueStore] wrapping [secureStorage].
  const TvFlutterSecureStorageKeyValueStore({
    FlutterSecureStorage secureStorage = defaultSecureStorage,
  }) : _secureStorage = secureStorage;

  /// Isolated Android encrypted-preferences namespace separating Openfin TV's
  /// server and WireGuard vault from third-party plugin preferences.
  static const String androidStorageNamespace = 'openfin_tv_secure_vault_v1';

  /// Hardened default [FlutterSecureStorage] client for Android TV / Fire TV.
  static const FlutterSecureStorage defaultSecureStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      storageNamespace: androidStorageNamespace,
      migrateWithBackup: true,
    ),
  );

  final FlutterSecureStorage _secureStorage;

  @override
  Future<String?> readSecret(String key) {
    return _secureStorage.read(key: key);
  }

  @override
  Future<void> writeSecret(String key, String value) {
    return _secureStorage.write(key: key, value: value);
  }

  @override
  Future<void> deleteSecret(String key) {
    return _secureStorage.delete(key: key);
  }
}

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:openfin_core/openfin_core.dart';

/// Platform-backed implementation of `openfin_core`'s [SecureKeyValueStore]
/// delegating to [FlutterSecureStorage] for OS-encrypted secret persistence
/// (Android Keystore / Tink Crypto, iOS & macOS Keychain, Windows Credential
/// Locker, and Linux Secret Service).
///
/// Kept strictly isolated from `SharedPreferencesKeyValueStore` so server
/// bearer tokens and session credentials never enter cleartext storage.
final class FlutterSecureStorageKeyValueStore implements SecureKeyValueStore {
  /// Creates a [FlutterSecureStorageKeyValueStore] wrapping [secureStorage].
  const FlutterSecureStorageKeyValueStore({
    FlutterSecureStorage secureStorage = const FlutterSecureStorage(),
  }) : _secureStorage = secureStorage;

  /// Underlying OS-keyring plugin client. Exceptions it throws propagate to
  /// `EncryptedServerCredentialsVaultService`, which converts them into
  /// structured failures and never falls back to cleartext storage.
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

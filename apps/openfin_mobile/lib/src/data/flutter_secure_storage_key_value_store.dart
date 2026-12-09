import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:openfin_core/openfin_core.dart';

/// Platform-backed implementation of `openfin_core`'s [SecureKeyValueStore]
/// delegating to [FlutterSecureStorage] for device-bound, OS-encrypted secret
/// persistence (Android Keystore / Tink Crypto, iOS & macOS Keychain, Windows
/// Credential Locker, and Linux Secret Service).
///
/// ### Hardened Keyring Security Policy
/// - **Isolated Android Vault Namespace ([androidStorageNamespace])**:
///   Segregates Openfin's encrypted Tink/Keystore backing store inside a
///   dedicated `'openfin_secure_vault_v1'` namespace (`migrateWithBackup: true`
///   for safe plugin-level crash recovery during atomic key rotation) while
///   `AndroidManifest.xml` enforces `android:allowBackup="false"` and
///   `android:fullBackupContent="false"` so vault files are excluded from ADB
///   and Google cloud device backups.
/// - **Physical-Device-Bound Apple Keychain (`unlocked_this_device` +
///   `synchronizable: false`)**: Enforces
///   [KeychainAccessibility.unlocked_this_device] and disables iCloud Keychain
///   synchronization on iOS and macOS so Jellyfin bearer tokens and Seerr
///   session cookies are readable only while the physical device is actively
///   unlocked and never leave the device via cloud backups or cross-device sync.
/// - **Strict Cleartext Isolation**: Kept completely separate from
///   `SharedPreferencesKeyValueStore` so server secrets never enter cleartext
///   storage.
final class FlutterSecureStorageKeyValueStore implements SecureKeyValueStore {
  /// Creates a [FlutterSecureStorageKeyValueStore] wrapping [secureStorage]
  /// (defaulting to [defaultSecureStorage]).
  const FlutterSecureStorageKeyValueStore({
    FlutterSecureStorage secureStorage = defaultSecureStorage,
  }) : _secureStorage = secureStorage;

  /// Isolated Android encrypted-preferences namespace separating Openfin's
  /// server session vault from any third-party plugin preferences.
  static const String androidStorageNamespace = 'openfin_secure_vault_v1';

  /// Hardened default [FlutterSecureStorage] client binding encrypted session
  /// credentials strictly to the local physical device while unlocked.
  static const FlutterSecureStorage defaultSecureStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      storageNamespace: androidStorageNamespace,
      migrateWithBackup: true,
    ),
    // `IOSOptions` and `MacOsOptions` default `synchronizable` to `false`
    // (omitted per `avoid_redundant_argument_values`), keeping iCloud Keychain
    // synchronization disabled while `unlocked_this_device` binds secrets to
    // the unlocked physical hardware.
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
    ),
    mOptions: MacOsOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
    ),
  );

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

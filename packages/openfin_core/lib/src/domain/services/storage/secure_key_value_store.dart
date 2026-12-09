/// Pure-Dart encrypted key-value storage abstraction for sensitive server
/// authentication secrets (Jellyfin bearer tokens and Seerr session
/// credentials).
///
/// Distinct at the type and method level from cleartext `LocalKeyValueStore` so
/// secret payloads can never be routed into unencrypted preference storage.
/// Composition roots supply OS-encrypted adapters (such as
/// `FlutterSecureStorageKeyValueStore` in `apps/openfin_mobile`), while unit
/// and widget tests use `InMemorySecureKeyValueStore`.
abstract interface class SecureKeyValueStore {
  /// Reads the decrypted string secret stored under [key], or returns `null`
  /// when no entry has been saved for [key].
  Future<String?> readSecret(String key);

  /// Encrypts and persists [value] under [key] inside the host OS keyring.
  Future<void> writeSecret(String key, String value);

  /// Deletes any encrypted secret stored under [key].
  Future<void> deleteSecret(String key);
}

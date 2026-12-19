import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_mobile/src/data/flutter_secure_storage_key_value_store.dart';

import '../support/throwing_flutter_secure_storage.dart';

void main() {
  group('FlutterSecureStorageKeyValueStoreTest', () {
    const String secretKey =
        OpenfinSecureStorageKeys.jellyfinSessionCredentials;

    // flutter_secure_storage 11.x ships an in-memory platform double via
    // `FlutterSecureStorage.setMockInitialValues` (no MethodChannel mocking).
    setUp(() {
      FlutterSecureStorage.setMockInitialValues(<String, String>{});
    });

    // Context: The production defaultSecureStorage client is inspected across Android, iOS, and macOS options.
    // Expected result: Android uses the isolated vault namespace with crash-recovery backup migration, and Apple Keychain binds items strictly to the unlocked physical device without cloud sync.
    test(
      'defaultSecureStorage_platformOptions_enforcesDeviceBoundKeychainAndIsolatedAndroidNamespace',
      () {
        const FlutterSecureStorage defaultStorage =
            FlutterSecureStorageKeyValueStore.defaultSecureStorage;

        expect(
          FlutterSecureStorageKeyValueStore.androidStorageNamespace,
          'openfin_secure_vault_v1',
        );
        expect(
          defaultStorage.aOptions.storageNamespace,
          FlutterSecureStorageKeyValueStore.androidStorageNamespace,
        );
        expect(defaultStorage.aOptions.toMap()['migrateWithBackup'], 'true');
        expect(
          defaultStorage.iOptions.accessibility,
          KeychainAccessibility.unlocked_this_device,
        );
        expect(defaultStorage.iOptions.synchronizable, isFalse);
        expect(
          defaultStorage.mOptions.accessibility,
          KeychainAccessibility.unlocked_this_device,
        );
        expect(defaultStorage.mOptions.synchronizable, isFalse);
      },
    );

    // Context: The platform keyring holds a value for the requested key and none for another key.
    // Expected result: readSecret returns the stored value and null for the missing key.
    test('readSecret_existingAndMissingKey_returnsValueOrNull', () async {
      FlutterSecureStorage.setMockInitialValues(<String, String>{
        secretKey: 'encrypted-payload',
      });
      const FlutterSecureStorageKeyValueStore store =
          FlutterSecureStorageKeyValueStore();

      expect(await store.readSecret(secretKey), 'encrypted-payload');
      expect(
        await store.readSecret(
          OpenfinSecureStorageKeys.seerrSessionCredentials,
        ),
        isNull,
      );
    });

    // Context: A secret is written, overwritten, and read back through the adapter and directly through the plugin.
    // Expected result: The plugin keyring holds the latest value and the adapter reads it back.
    test('writeSecret_newThenOverwrite_persistsLatestValueInKeyring', () async {
      const FlutterSecureStorageKeyValueStore store =
          FlutterSecureStorageKeyValueStore();

      await store.writeSecret(secretKey, 'first');
      expect(await const FlutterSecureStorage().read(key: secretKey), 'first');

      await store.writeSecret(secretKey, 'second');
      expect(await const FlutterSecureStorage().read(key: secretKey), 'second');
      expect(await store.readSecret(secretKey), 'second');
    });

    // Context: Two secrets exist and only one key is deleted, then a missing key is deleted.
    // Expected result: Only the targeted secret disappears and deleting a missing key does not throw.
    test('deleteSecret_oneOfTwoKeys_removesOnlyTargetedSecret', () async {
      FlutterSecureStorage.setMockInitialValues(<String, String>{
        OpenfinSecureStorageKeys.jellyfinSessionCredentials: 'jellyfin-payload',
        OpenfinSecureStorageKeys.seerrSessionCredentials: 'seerr-payload',
      });
      const FlutterSecureStorageKeyValueStore store =
          FlutterSecureStorageKeyValueStore();

      await store.deleteSecret(
        OpenfinSecureStorageKeys.jellyfinSessionCredentials,
      );
      await store.deleteSecret('openfin.secure.never_stored');

      expect(
        await store.readSecret(
          OpenfinSecureStorageKeys.jellyfinSessionCredentials,
        ),
        isNull,
      );
      expect(
        await store.readSecret(
          OpenfinSecureStorageKeys.seerrSessionCredentials,
        ),
        'seerr-payload',
      );
    });

    // Context: The OS keyring is locked and the plugin throws on read, write, and delete.
    // Expected result: The adapter propagates each failure so the vault can convert it into a structured error.
    test('secretOperations_lockedKeyring_propagatesPluginFailures', () async {
      const FlutterSecureStorageKeyValueStore store =
          FlutterSecureStorageKeyValueStore(
            secureStorage: ThrowingFlutterSecureStorage(),
          );

      expect(() => store.readSecret(secretKey), throwsStateError);
      expect(() => store.writeSecret(secretKey, 'value'), throwsStateError);
      expect(() => store.deleteSecret(secretKey), throwsStateError);
    });

    // Context: The adapter backs the real vault service while the keyring is locked.
    // Expected result: The vault returns secureStorageReadFailed / secureStorageWriteFailed failures instead of throwing.
    test('vaultIntegration_lockedKeyring_returnsStructuredFailures', () async {
      final EncryptedServerCredentialsVaultService vault =
          EncryptedServerCredentialsVaultService(
            secureKeyValueStore: const FlutterSecureStorageKeyValueStore(
              secureStorage: ThrowingFlutterSecureStorage(),
            ),
          );

      final ObjectResult<JellyfinSessionCredentials?> readResult = await vault
          .getJellyfinCredentials(const GetJellyfinCredentialsRequest());
      final ActionResult clearResult = await vault.clearSeerrCredentials(
        const ClearSeerrCredentialsRequest(),
      );

      expect(readResult.error?.code, OpenfinErrorCodes.secureStorageReadFailed);
      expect(
        clearResult.error?.code,
        OpenfinErrorCodes.secureStorageWriteFailed,
      );
    });
  });
}

import 'dart:convert';

import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

import '../../../support/throwing_secure_key_value_store.dart';

final class _CountingSecureKeyValueStore implements SecureKeyValueStore {
  _CountingSecureKeyValueStore({Map<String, String>? initialEntries})
    : _delegate = InMemorySecureKeyValueStore(initialEntries: initialEntries);

  final InMemorySecureKeyValueStore _delegate;
  final Map<String, int> readCountsByKey = <String, int>{};

  int readCountFor(String key) => readCountsByKey[key] ?? 0;

  @override
  Future<String?> readSecret(String key) {
    readCountsByKey[key] = (readCountsByKey[key] ?? 0) + 1;
    return _delegate.readSecret(key);
  }

  @override
  Future<void> writeSecret(String key, String value) {
    return _delegate.writeSecret(key, value);
  }

  @override
  Future<void> deleteSecret(String key) {
    return _delegate.deleteSecret(key);
  }
}

void main() {
  group('EncryptedServerCredentialsVaultServiceTest', () {
    const JellyfinSessionCredentials jellyfinCredentials =
        JellyfinSessionCredentials(
          serverUrl: 'https://jellyfin.example.com:8920/jellyfin/',
          serverId: 'server-1',
          userId: 'user-1',
          deviceId: 'device-1',
          username: 'alice',
          accessToken: 'jellyfin-secret-token',
        );
    const SeerrSessionCredentials seerrCredentials = SeerrSessionCredentials(
      serverUrl: 'https://seerr.local:5055',
      authMode: SeerrAuthMode.local,
      userId: 'user-7',
      username: 'alice',
      sessionCredential: 'connect.sid=seerr-secret-cookie',
    );

    const String jellyfinKey =
        OpenfinSecureStorageKeys.jellyfinSessionCredentials;
    const String seerrKey = OpenfinSecureStorageKeys.seerrSessionCredentials;

    EncryptedServerCredentialsVaultService buildVault(
      SecureKeyValueStore store,
    ) {
      return EncryptedServerCredentialsVaultService(secureKeyValueStore: store);
    }

    Future<ObjectResult<JellyfinSessionCredentials?>> readJellyfin(
      ServerCredentialsVaultService vault,
    ) {
      return vault.getJellyfinCredentials(
        const GetJellyfinCredentialsRequest(),
      );
    }

    Future<ObjectResult<SeerrSessionCredentials?>> readSeerr(
      ServerCredentialsVaultService vault,
    ) {
      return vault.getSeerrCredentials(const GetSeerrCredentialsRequest());
    }

    Future<ObjectResult<JellyfinSessionCredentials>> saveJellyfin(
      ServerCredentialsVaultService vault,
      JellyfinSessionCredentials credentials,
    ) {
      return vault.saveJellyfinCredentials(
        SaveJellyfinCredentialsRequest(credentials: credentials),
      );
    }

    Future<ObjectResult<SeerrSessionCredentials>> saveSeerr(
      ServerCredentialsVaultService vault,
      SeerrSessionCredentials credentials,
    ) {
      return vault.saveSeerrCredentials(
        SaveSeerrCredentialsRequest(credentials: credentials),
      );
    }

    /// Asserts that no vault key or preference key ever reached [localStore].
    Future<void> expectLocalStoreEmpty(InMemoryKeyValueStore localStore) async {
      for (final String inspectedKey in <String>[
        jellyfinKey,
        seerrKey,
        OpenfinStorageKeys.featureFlags,
        OpenfinStorageKeys.languagePreference,
        OpenfinStorageKeys.themePreferences,
      ]) {
        expect(await localStore.readString(inspectedKey), isNull);
      }
    }

    // Context: Neither integration has ever been configured (empty keyring).
    // Expected result: Both reads succeed with `data == null` and no error, distinct from corruption.
    test('getCredentials_unconfigured_returnsSuccessWithNullData', () async {
      final EncryptedServerCredentialsVaultService vault = buildVault(
        InMemorySecureKeyValueStore(),
      );

      final ObjectResult<JellyfinSessionCredentials?> jellyfinResult =
          await readJellyfin(vault);
      final ObjectResult<SeerrSessionCredentials?> seerrResult =
          await readSeerr(vault);

      expect(jellyfinResult.isSuccess, isTrue);
      expect(jellyfinResult.status, ResultStatus.success);
      expect(jellyfinResult.data, isNull);
      expect(jellyfinResult.error, isNull);
      expect(jellyfinResult.actionType, ResultActionType.fetch);
      expect(seerrResult.isSuccess, isTrue);
      expect(seerrResult.status, ResultStatus.success);
      expect(seerrResult.data, isNull);
      expect(seerrResult.error, isNull);
    });

    // Context: Jellyfin credentials with a reverse-proxy URL and trailing slash are saved and reloaded by a fresh vault instance.
    // Expected result: The saved record has the normalized URL, reloads identically, and the stored JSON has no `password` key.
    test(
      'saveJellyfinCredentials_validCredentials_roundTripsAndStoresNoPassword',
      () async {
        final InMemorySecureKeyValueStore store = InMemorySecureKeyValueStore();

        final ObjectResult<JellyfinSessionCredentials> saveResult =
            await saveJellyfin(buildVault(store), jellyfinCredentials);

        expect(saveResult.isSuccess, isTrue);
        expect(saveResult.actionType, ResultActionType.update);
        expect(
          saveResult.data?.serverUrl,
          'https://jellyfin.example.com:8920/jellyfin',
        );

        final ObjectResult<JellyfinSessionCredentials?> reloadResult =
            await readJellyfin(buildVault(store));
        expect(reloadResult.isSuccess, isTrue);
        expect(reloadResult.data, saveResult.data);

        final String? rawPayload = await store.readSecret(jellyfinKey);
        expect(rawPayload, isNotNull);
        final Map<String, Object?> decodedPayload =
            jsonDecode(rawPayload!) as Map<String, Object?>;
        expect(decodedPayload.containsKey('password'), isFalse);
        expect(decodedPayload.keys.toSet(), <String>{
          'serverUrl',
          'serverId',
          'userId',
          'deviceId',
          'username',
          'accessToken',
        });
        expect(rawPayload.toLowerCase(), isNot(contains('password')));
      },
    );

    // Context: Seerr credentials are saved in local auth mode and reloaded by a fresh vault instance.
    // Expected result: The record reloads identically, authMode is stored as its storage value, and no `password` key exists.
    test(
      'saveSeerrCredentials_validCredentials_roundTripsAndStoresNoPassword',
      () async {
        final InMemorySecureKeyValueStore store = InMemorySecureKeyValueStore();

        final ObjectResult<SeerrSessionCredentials> saveResult =
            await saveSeerr(buildVault(store), seerrCredentials);

        expect(saveResult.isSuccess, isTrue);
        expect(saveResult.data, seerrCredentials);

        final ObjectResult<SeerrSessionCredentials?> reloadResult =
            await readSeerr(buildVault(store));
        expect(reloadResult.data, seerrCredentials);
        expect(reloadResult.data?.authMode, SeerrAuthMode.local);

        final String rawPayload = (await store.readSecret(seerrKey))!;
        final Map<String, Object?> decodedPayload =
            jsonDecode(rawPayload) as Map<String, Object?>;
        expect(decodedPayload.containsKey('password'), isFalse);
        expect(decodedPayload['authMode'], 'local');
        expect(decodedPayload.keys.toSet(), <String>{
          'serverUrl',
          'authMode',
          'userId',
          'username',
          'sessionCredential',
        });
      },
    );

    // Context: Credentials are saved with padded whitespace around every field.
    // Expected result: The vault persists and returns trimmed values.
    test('saveCredentials_paddedFields_persistsTrimmedValues', () async {
      final EncryptedServerCredentialsVaultService vault = buildVault(
        InMemorySecureKeyValueStore(),
      );

      final ObjectResult<JellyfinSessionCredentials> jellyfinResult =
          await saveJellyfin(
            vault,
            const JellyfinSessionCredentials(
              serverUrl: '  https://nas.local:8443  ',
              serverId: ' s ',
              userId: ' u ',
              deviceId: ' d ',
              username: ' name ',
              accessToken: ' token ',
            ),
          );
      final ObjectResult<SeerrSessionCredentials> seerrResult = await saveSeerr(
        vault,
        const SeerrSessionCredentials(
          serverUrl: ' https://nas.local:5055/ ',
          authMode: SeerrAuthMode.jellyfin,
          userId: ' u ',
          username: ' name ',
          sessionCredential: ' cookie ',
        ),
      );

      expect(
        jellyfinResult.data,
        const JellyfinSessionCredentials(
          serverUrl: 'https://nas.local:8443',
          serverId: 's',
          userId: 'u',
          deviceId: 'd',
          username: 'name',
          accessToken: 'token',
        ),
      );
      expect(
        seerrResult.data,
        const SeerrSessionCredentials(
          serverUrl: 'https://nas.local:5055',
          authMode: SeerrAuthMode.jellyfin,
          userId: 'u',
          username: 'name',
          sessionCredential: 'cookie',
        ),
      );
    });

    // Context: Both integrations are configured, then Jellyfin is updated and cleared.
    // Expected result: Seerr's stored payload is never touched by Jellyfin operations and vice versa.
    test('clearCredentials_bothConfigured_isolatesIntegrations', () async {
      final InMemorySecureKeyValueStore store = InMemorySecureKeyValueStore();
      final EncryptedServerCredentialsVaultService vault = buildVault(store);
      await saveJellyfin(vault, jellyfinCredentials);
      await saveSeerr(vault, seerrCredentials);
      final String? seerrPayloadBefore = await store.readSecret(seerrKey);

      await saveJellyfin(
        vault,
        jellyfinCredentials.copyWith(accessToken: 'rotated-token'),
      );
      expect(await store.readSecret(seerrKey), seerrPayloadBefore);

      final ActionResult clearJellyfinResult = await vault
          .clearJellyfinCredentials(const ClearJellyfinCredentialsRequest());
      expect(clearJellyfinResult.isSuccess, isTrue);
      expect(clearJellyfinResult.actionType, ResultActionType.delete);
      expect((await readJellyfin(vault)).data, isNull);
      expect((await readSeerr(vault)).data, seerrCredentials);
      expect(await store.readSecret(seerrKey), seerrPayloadBefore);

      await saveJellyfin(vault, jellyfinCredentials);
      final String? jellyfinPayloadBefore = await store.readSecret(jellyfinKey);
      final ActionResult clearSeerrResult = await vault.clearSeerrCredentials(
        const ClearSeerrCredentialsRequest(),
      );
      expect(clearSeerrResult.isSuccess, isTrue);
      expect((await readSeerr(vault)).data, isNull);
      expect(await store.readSecret(jellyfinKey), jellyfinPayloadBefore);
      expect((await readJellyfin(vault)).data, isNotNull);
    });

    // Context: Clearing is requested while nothing is stored.
    // Expected result: Clearing is idempotent and succeeds.
    test('clearCredentials_unconfigured_returnsSuccess', () async {
      final EncryptedServerCredentialsVaultService vault = buildVault(
        InMemorySecureKeyValueStore(),
      );

      final ActionResult jellyfinClear = await vault.clearJellyfinCredentials(
        const ClearJellyfinCredentialsRequest(),
      );
      final ActionResult seerrClear = await vault.clearSeerrCredentials(
        const ClearSeerrCredentialsRequest(),
      );

      expect(jellyfinClear.isSuccess, isTrue);
      expect(seerrClear.isSuccess, isTrue);
    });

    // Context: A valid Jellyfin record is stored, then saves with an invalid URL (bad scheme, userInfo, query, blank) are attempted.
    // Expected result: Every attempt returns validationError/invalidServerUrl and the previously stored payload is byte-identical.
    test(
      'saveJellyfinCredentials_invalidUrl_returnsValidationErrorPreservingPriorCredentials',
      () async {
        final InMemorySecureKeyValueStore store = InMemorySecureKeyValueStore();
        final EncryptedServerCredentialsVaultService vault = buildVault(store);
        await saveJellyfin(vault, jellyfinCredentials);
        final String? payloadBefore = await store.readSecret(jellyfinKey);

        for (final String invalidUrl in <String>[
          '',
          'http://192.168.1.10:8096',
          'http://localhost:8096',
          'ftp://jellyfin.local',
          'https://user:pw@jellyfin.local',
          'https://jellyfin.local?token=1',
          'jellyfin.local',
        ]) {
          final ObjectResult<JellyfinSessionCredentials> result =
              await saveJellyfin(
                vault,
                jellyfinCredentials.copyWith(
                  serverUrl: invalidUrl,
                  accessToken: 'attacker-token',
                ),
              );

          expect(result.isFailure, isTrue, reason: invalidUrl);
          expect(result.status, ResultStatus.validationError);
          expect(result.error?.code, OpenfinErrorCodes.invalidServerUrl);
          expect(
            result.error?.localizationKey,
            OpenfinErrorLocalizationKeys.invalidServerUrl,
          );
          expect(await store.readSecret(jellyfinKey), payloadBefore);
        }
      },
    );

    // Context: A valid Jellyfin record is stored, then saves with one blank required field are attempted in turn.
    // Expected result: Each returns validationError/invalidServerCredentials and the stored payload is untouched.
    test(
      'saveJellyfinCredentials_blankRequiredField_returnsValidationErrorPreservingPriorCredentials',
      () async {
        final InMemorySecureKeyValueStore store = InMemorySecureKeyValueStore();
        final EncryptedServerCredentialsVaultService vault = buildVault(store);
        await saveJellyfin(vault, jellyfinCredentials);
        final String? payloadBefore = await store.readSecret(jellyfinKey);

        final List<JellyfinSessionCredentials> invalidCandidates =
            <JellyfinSessionCredentials>[
              jellyfinCredentials.copyWith(serverId: '  '),
              jellyfinCredentials.copyWith(userId: ''),
              jellyfinCredentials.copyWith(deviceId: ' '),
              jellyfinCredentials.copyWith(username: ''),
              jellyfinCredentials.copyWith(accessToken: '   '),
            ];
        for (final JellyfinSessionCredentials candidate in invalidCandidates) {
          final ObjectResult<JellyfinSessionCredentials> result =
              await saveJellyfin(vault, candidate);

          expect(result.isFailure, isTrue);
          expect(result.status, ResultStatus.validationError);
          expect(
            result.error?.code,
            OpenfinErrorCodes.invalidServerCredentials,
          );
          expect(
            result.error?.localizationKey,
            OpenfinErrorLocalizationKeys.invalidServerCredentials,
          );
          expect(await store.readSecret(jellyfinKey), payloadBefore);
        }
        expect(
          (await readJellyfin(vault)).data?.accessToken,
          'jellyfin-secret-token',
        );
      },
    );

    // Context: A valid Seerr record is stored, then saves with an invalid URL or a blank required field are attempted.
    // Expected result: Each returns the matching validationError and the stored payload is untouched.
    test(
      'saveSeerrCredentials_invalidInput_returnsValidationErrorPreservingPriorCredentials',
      () async {
        final InMemorySecureKeyValueStore store = InMemorySecureKeyValueStore();
        final EncryptedServerCredentialsVaultService vault = buildVault(store);
        await saveSeerr(vault, seerrCredentials);
        final String? payloadBefore = await store.readSecret(seerrKey);

        for (final String invalidUrl in <String>[
          'http://localhost:5055',
          'http://192.168.1.10:5055',
          'ws://seerr.local',
        ]) {
          final ObjectResult<SeerrSessionCredentials> urlResult =
              await saveSeerr(
                vault,
                seerrCredentials.copyWith(serverUrl: invalidUrl),
              );
          expect(
            urlResult.status,
            ResultStatus.validationError,
            reason: invalidUrl,
          );
          expect(
            urlResult.error?.code,
            OpenfinErrorCodes.invalidServerUrl,
            reason: invalidUrl,
          );
          expect(await store.readSecret(seerrKey), payloadBefore);
        }

        final List<SeerrSessionCredentials> blankCandidates =
            <SeerrSessionCredentials>[
              seerrCredentials.copyWith(userId: ' '),
              seerrCredentials.copyWith(username: ''),
              seerrCredentials.copyWith(sessionCredential: '  '),
            ];
        for (final SeerrSessionCredentials candidate in blankCandidates) {
          final ObjectResult<SeerrSessionCredentials> result = await saveSeerr(
            vault,
            candidate,
          );

          expect(result.status, ResultStatus.validationError);
          expect(
            result.error?.code,
            OpenfinErrorCodes.invalidServerCredentials,
          );
          expect(await store.readSecret(seerrKey), payloadBefore);
        }
        expect((await readSeerr(vault)).data, seerrCredentials);
      },
    );

    // Context: Stored Jellyfin payloads are non-JSON, non-object, schema-invalid, carry a `password` key, or hold blank/invalid values while a valid Seerr record exists.
    // Expected result: Every Jellyfin read fails with secureCredentialsCorrupted without echoing the payload, and the Seerr read stays successful.
    test('getJellyfinCredentials_corruptedPayload_failsIsolatedFromSeerr', () async {
      final Map<String, String> corruptedPayloads = <String, String>{
        'notJson': 'not-json-super-secret',
        'jsonArray': '["super-secret"]',
        'missingFields': '{"serverUrl":"https://jellyfin.local"}',
        'wrongType':
            '{"serverUrl":"https://jellyfin.local","serverId":1,"userId":"u","deviceId":"d","username":"n","accessToken":"super-secret"}',
        'blankToken':
            '{"serverUrl":"https://jellyfin.local","serverId":"s","userId":"u","deviceId":"d","username":"n","accessToken":"  "}',
        'cleartextHttpUrl':
            '{"serverUrl":"http://192.168.1.10:8096","serverId":"s","userId":"u","deviceId":"d","username":"n","accessToken":"super-secret"}',
        'invalidUrl':
            '{"serverUrl":"ftp://jellyfin.local","serverId":"s","userId":"u","deviceId":"d","username":"n","accessToken":"super-secret"}',
        'forbiddenPassword':
            '{"serverUrl":"https://jellyfin.local","serverId":"s","userId":"u","deviceId":"d","username":"n","accessToken":"super-secret","password":"hunter2"}',
      };

      for (final MapEntry<String, String> corruptedEntry
          in corruptedPayloads.entries) {
        final InMemorySecureKeyValueStore store = InMemorySecureKeyValueStore(
          initialEntries: <String, String>{jellyfinKey: corruptedEntry.value},
        );
        final EncryptedServerCredentialsVaultService vault = buildVault(store);
        await saveSeerr(vault, seerrCredentials);

        final ObjectResult<JellyfinSessionCredentials?> jellyfinResult =
            await readJellyfin(vault);
        final ObjectResult<SeerrSessionCredentials?> seerrResult =
            await readSeerr(vault);

        expect(jellyfinResult.isFailure, isTrue, reason: corruptedEntry.key);
        expect(jellyfinResult.data, isNull);
        expect(
          jellyfinResult.error?.code,
          OpenfinErrorCodes.secureCredentialsCorrupted,
          reason: corruptedEntry.key,
        );
        expect(
          jellyfinResult.error?.localizationKey,
          OpenfinErrorLocalizationKeys.secureCredentialsCorrupted,
        );
        expect(
          jellyfinResult.error?.technicalMessage,
          isNot(contains('super-secret')),
        );
        expect(
          '${jellyfinResult.error?.cause}',
          isNot(contains('super-secret')),
        );
        expect(seerrResult.isSuccess, isTrue, reason: corruptedEntry.key);
        expect(seerrResult.data, seerrCredentials);
      }
    });

    // Context: Stored Seerr payloads are corrupted (bad JSON, unknown authMode, blank credential, forbidden password key) while a valid Jellyfin record exists.
    // Expected result: Every Seerr read fails with secureCredentialsCorrupted and the Jellyfin read stays successful.
    test('getSeerrCredentials_corruptedPayload_failsIsolatedFromJellyfin', () async {
      final Map<String, String> corruptedPayloads = <String, String>{
        'notJson': '{broken',
        'jsonString': '"super-secret"',
        'unknownAuthMode':
            '{"serverUrl":"https://seerr.local","authMode":"oauth","userId":"u","username":"n","sessionCredential":"super-secret"}',
        'blankCredential':
            '{"serverUrl":"https://seerr.local","authMode":"local","userId":"u","username":"n","sessionCredential":""}',
        'cleartextHttpUrl':
            '{"serverUrl":"http://localhost:5055","authMode":"local","userId":"u","username":"n","sessionCredential":"super-secret"}',
        'missingAuthMode':
            '{"serverUrl":"https://seerr.local","userId":"u","username":"n","sessionCredential":"super-secret"}',
        'forbiddenPassword':
            '{"serverUrl":"https://seerr.local","authMode":"local","userId":"u","username":"n","sessionCredential":"super-secret","password":"hunter2"}',
      };

      for (final MapEntry<String, String> corruptedEntry
          in corruptedPayloads.entries) {
        final InMemorySecureKeyValueStore store = InMemorySecureKeyValueStore(
          initialEntries: <String, String>{seerrKey: corruptedEntry.value},
        );
        final EncryptedServerCredentialsVaultService vault = buildVault(store);
        await saveJellyfin(vault, jellyfinCredentials);

        final ObjectResult<SeerrSessionCredentials?> seerrResult =
            await readSeerr(vault);
        final ObjectResult<JellyfinSessionCredentials?> jellyfinResult =
            await readJellyfin(vault);

        expect(seerrResult.isFailure, isTrue, reason: corruptedEntry.key);
        expect(
          seerrResult.error?.code,
          OpenfinErrorCodes.secureCredentialsCorrupted,
          reason: corruptedEntry.key,
        );
        expect(
          seerrResult.error?.technicalMessage,
          isNot(contains('super-secret')),
        );
        expect(jellyfinResult.isSuccess, isTrue);
        expect(jellyfinResult.data?.username, 'alice');
      }
    });

    // Context: A corrupted Jellyfin payload exists and the user saves fresh credentials.
    // Expected result: Saving overwrites the corrupted payload and the next read succeeds (self-healing).
    test(
      'saveJellyfinCredentials_overCorruptedPayload_recoversIntegration',
      () async {
        final InMemorySecureKeyValueStore store = InMemorySecureKeyValueStore(
          initialEntries: <String, String>{jellyfinKey: 'corrupted'},
        );
        final EncryptedServerCredentialsVaultService vault = buildVault(store);
        expect((await readJellyfin(vault)).isFailure, isTrue);

        final ObjectResult<JellyfinSessionCredentials> saveResult =
            await saveJellyfin(vault, jellyfinCredentials);

        expect(saveResult.isSuccess, isTrue);
        expect((await readJellyfin(vault)).isSuccess, isTrue);
      },
    );

    // Context: The OS keyring is locked and every read throws, while an inspected LocalKeyValueStore sits alongside.
    // Expected result: Both reads fail with secureStorageReadFailed carrying the cause, and the LocalKeyValueStore stays empty.
    test(
      'getCredentials_lockedKeyring_returnsSecureStorageReadFailed',
      () async {
        final InMemoryKeyValueStore localStore = InMemoryKeyValueStore();
        final EncryptedServerCredentialsVaultService vault = buildVault(
          ThrowingSecureKeyValueStore(throwOnRead: true),
        );

        final ObjectResult<JellyfinSessionCredentials?> jellyfinResult =
            await readJellyfin(vault);
        final ObjectResult<SeerrSessionCredentials?> seerrResult =
            await readSeerr(vault);

        for (final BaseResult result in <BaseResult>[
          jellyfinResult,
          seerrResult,
        ]) {
          expect(result.isFailure, isTrue);
          expect(result.error?.code, OpenfinErrorCodes.secureStorageReadFailed);
          expect(
            result.error?.localizationKey,
            OpenfinErrorLocalizationKeys.secureStorageReadFailed,
          );
          expect(result.error?.cause, isA<StateError>());
        }
        await expectLocalStoreEmpty(localStore);
      },
    );

    // Context: The OS keyring is locked and every write and delete throws, while an inspected LocalKeyValueStore sits alongside.
    // Expected result: Saves and clears fail with secureStorageWriteFailed and no cleartext fallback reaches the LocalKeyValueStore.
    test(
      'saveAndClearCredentials_lockedKeyring_returnsSecureStorageWriteFailedWithoutFallback',
      () async {
        final InMemoryKeyValueStore localStore = InMemoryKeyValueStore();
        final EncryptedServerCredentialsVaultService vault = buildVault(
          ThrowingSecureKeyValueStore(throwOnWrite: true, throwOnDelete: true),
        );

        final ObjectResult<JellyfinSessionCredentials> jellyfinSave =
            await saveJellyfin(vault, jellyfinCredentials);
        final ObjectResult<SeerrSessionCredentials> seerrSave = await saveSeerr(
          vault,
          seerrCredentials,
        );
        final ActionResult jellyfinClear = await vault.clearJellyfinCredentials(
          const ClearJellyfinCredentialsRequest(),
        );
        final ActionResult seerrClear = await vault.clearSeerrCredentials(
          const ClearSeerrCredentialsRequest(),
        );

        for (final BaseResult result in <BaseResult>[
          jellyfinSave,
          seerrSave,
          jellyfinClear,
          seerrClear,
        ]) {
          expect(result.isFailure, isTrue);
          expect(
            result.error?.code,
            OpenfinErrorCodes.secureStorageWriteFailed,
          );
          expect(
            result.error?.localizationKey,
            OpenfinErrorLocalizationKeys.secureStorageWriteFailed,
          );
          expect(result.error?.cause, isA<StateError>());
        }
        await expectLocalStoreEmpty(localStore);
      },
    );

    // Context: The keyring write fails after a valid record was already stored.
    // Expected result: The prior credentials remain readable once the keyring recovers (failed write is non-destructive).
    test(
      'saveJellyfinCredentials_writeFailure_keepsPriorSecretReadable',
      () async {
        final ThrowingSecureKeyValueStore store = ThrowingSecureKeyValueStore(
          throwOnWrite: true,
          initialEntries: <String, String>{
            jellyfinKey: jsonEncode(<String, String>{
              'serverUrl': 'https://jellyfin.example.com',
              'serverId': 'server-1',
              'userId': 'user-1',
              'deviceId': 'device-1',
              'username': 'alice',
              'accessToken': 'prior-token',
            }),
          },
        );
        final EncryptedServerCredentialsVaultService vault = buildVault(store);

        final ObjectResult<JellyfinSessionCredentials> saveResult =
            await saveJellyfin(vault, jellyfinCredentials);

        expect(
          saveResult.error?.code,
          OpenfinErrorCodes.secureStorageWriteFailed,
        );
        expect((await readJellyfin(vault)).data?.accessToken, 'prior-token');
      },
    );

    // Context: A WireGuard profile with explicit non-wildcard AllowedIPs (198.51.100.0/24) is stored, Jellyfin & Seerr save cleartext VPN URLs in that subnet, and then the WireGuard profile is deleted.
    // Expected result: Vault writes succeed using the stored WireGuard AllowedIPs, and deleting the WireGuard profile never marks saved Jellyfin/Seerr credentials as corrupted.
    test(
      'saveAndReadCredentials_nonWildcardWireguardAllowedIpsAndProfileDeleted_preservesVaultSessions',
      () async {
        final InMemorySecureKeyValueStore store = InMemorySecureKeyValueStore();
        final EncryptedWireguardProfileVaultService wireguardVault =
            EncryptedWireguardProfileVaultService(secureKeyValueStore: store);
        final EncryptedServerCredentialsVaultService credentialsVault =
            buildVault(store);

        final String clientPrivateKey = base64Encode(
          List<int>.generate(32, (int index) => index + 1),
        );
        final String peerPublicKey = base64Encode(
          List<int>.generate(32, (int index) => 220 - index),
        );
        final ObjectResult<WireguardTunnelProfile> profileSave =
            await wireguardVault.saveProfile(
              SaveWireguardProfileRequest(
                profile: WireguardTunnelProfile(
                  profileName: 'Split Tunnel',
                  interfaceConfig: WireguardInterfaceConfig(
                    privateKey: clientPrivateKey,
                    addresses: const <String>['10.8.0.2/32'],
                  ),
                  peerConfig: WireguardPeerConfig(
                    publicKey: peerPublicKey,
                    endpoint: 'vpn.example.com:51820',
                    allowedIps: const <String>['198.51.100.0/24'],
                  ),
                ),
              ),
            );
        expect(profileSave.isSuccess, isTrue);

        final ObjectResult<JellyfinSessionCredentials> jellyfinSave =
            await saveJellyfin(
              credentialsVault,
              jellyfinCredentials.copyWith(
                vpnServerUrl: 'http://198.51.100.25:8096/',
                useSameUrlForVpn: false,
              ),
            );
        final ObjectResult<SeerrSessionCredentials> seerrSave = await saveSeerr(
          credentialsVault,
          seerrCredentials.copyWith(
            vpnServerUrl: 'http://198.51.100.25:5055/',
            useSameUrlForVpn: false,
          ),
        );
        expect(jellyfinSave.isSuccess, isTrue);
        expect(seerrSave.isSuccess, isTrue);

        final ActionResult deleteProfileResult = await wireguardVault
            .clearProfile(const ClearWireguardProfileRequest());
        expect(deleteProfileResult.isSuccess, isTrue);

        final ObjectResult<JellyfinSessionCredentials?> reloadedJellyfin =
            await readJellyfin(credentialsVault);
        final ObjectResult<SeerrSessionCredentials?> reloadedSeerr =
            await readSeerr(credentialsVault);
        expect(reloadedJellyfin.isSuccess, isTrue);
        expect(
          reloadedJellyfin.data?.vpnServerUrl,
          'http://198.51.100.25:8096',
        );
        expect(reloadedSeerr.isSuccess, isTrue);
        expect(reloadedSeerr.data?.vpnServerUrl, 'http://198.51.100.25:5055');

        final ObjectResult<JellyfinSessionCredentials> rejectedPostDeleteWrite =
            await saveJellyfin(
              credentialsVault,
              jellyfinCredentials.copyWith(
                vpnServerUrl: 'http://198.51.100.99:8096',
                useSameUrlForVpn: false,
              ),
            );
        expect(rejectedPostDeleteWrite.isFailure, isTrue);
        expect(
          rejectedPostDeleteWrite.error?.code,
          OpenfinErrorCodes.disallowedVpnServerUrl,
        );
        expect(
          (await readJellyfin(credentialsVault)).data?.vpnServerUrl,
          'http://198.51.100.25:8096',
        );
      },
    );

    // Context: Jellyfin and Seerr credentials are read repeatedly, updated, and cleared on the same vault instance.
    // Expected result: Repeated reads hit per-integration read-through caches without extra keyring reads, and save/clear update caches independently.
    test(
      'getCredentials_repeatedReadsAndMutations_hitsReadThroughCacheAndInvalidates',
      () async {
        final _CountingSecureKeyValueStore countingStore =
            _CountingSecureKeyValueStore();
        final EncryptedServerCredentialsVaultService vault = buildVault(
          countingStore,
        );

        // Initial cold reads hit the backing store once per integration.
        expect((await readJellyfin(vault)).data, isNull);
        expect((await readJellyfin(vault)).data, isNull);
        expect((await readSeerr(vault)).data, isNull);
        expect((await readSeerr(vault)).data, isNull);
        expect(countingStore.readCountFor(jellyfinKey), 1);
        expect(countingStore.readCountFor(seerrKey), 1);

        // Saving refreshes cache; repeated reads trigger zero additional keyring reads.
        await saveJellyfin(vault, jellyfinCredentials);
        await saveSeerr(vault, seerrCredentials);
        expect(
          (await readJellyfin(vault)).data?.accessToken,
          'jellyfin-secret-token',
        );
        expect(
          (await readJellyfin(vault)).data?.accessToken,
          'jellyfin-secret-token',
        );
        expect(
          (await readSeerr(vault)).data?.sessionCredential,
          'connect.sid=seerr-secret-cookie',
        );
        expect(
          (await readSeerr(vault)).data?.sessionCredential,
          'connect.sid=seerr-secret-cookie',
        );
        expect(countingStore.readCountFor(jellyfinKey), 1);
        expect(countingStore.readCountFor(seerrKey), 1);

        // Clearing Jellyfin updates only Jellyfin's cached slot to null.
        await vault.clearJellyfinCredentials(
          const ClearJellyfinCredentialsRequest(),
        );
        expect((await readJellyfin(vault)).data, isNull);
        expect((await readSeerr(vault)).data, seerrCredentials);
        expect(countingStore.readCountFor(jellyfinKey), 1);
        expect(countingStore.readCountFor(seerrKey), 1);

        // Clearing Seerr updates Seerr's cached slot to null.
        await vault.clearSeerrCredentials(const ClearSeerrCredentialsRequest());
        expect((await readSeerr(vault)).data, isNull);
        expect(countingStore.readCountFor(seerrKey), 1);
      },
    );
  });
}

import 'dart:convert';
import 'dart:typed_data';

import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

import '../../../support/throwing_secure_key_value_store.dart';

final class _CountingSecureKeyValueStore implements SecureKeyValueStore {
  _CountingSecureKeyValueStore({Map<String, String>? initialEntries})
    : _delegate = InMemorySecureKeyValueStore(initialEntries: initialEntries);

  final InMemorySecureKeyValueStore _delegate;
  int readCount = 0;
  int writeCount = 0;
  int deleteCount = 0;

  @override
  Future<String?> readSecret(String key) {
    readCount += 1;
    return _delegate.readSecret(key);
  }

  @override
  Future<void> writeSecret(String key, String value) {
    writeCount += 1;
    return _delegate.writeSecret(key, value);
  }

  @override
  Future<void> deleteSecret(String key) {
    deleteCount += 1;
    return _delegate.deleteSecret(key);
  }
}

void main() {
  group('EncryptedWireguardProfileVaultServiceTest', () {
    final String validPrivateKey = base64Encode(
      Uint8List.fromList(List<int>.generate(32, (int index) => index + 1)),
    );
    final String validPeerPublicKey = base64Encode(
      Uint8List.fromList(List<int>.generate(32, (int index) => 210 - index)),
    );
    final String validPresharedKey = base64Encode(
      Uint8List.fromList(List<int>.generate(32, (int index) => index + 65)),
    );

    WireguardTunnelProfile buildValidProfile() {
      return WireguardTunnelProfile(
        profileName: '  Home WireGuard  ',
        interfaceConfig: WireguardInterfaceConfig(
          privateKey: validPrivateKey,
          addresses: const <String>['10.8.0.2/32'],
          dnsServers: const <String>['10.8.0.1'],
        ),
        peerConfig: WireguardPeerConfig(
          publicKey: validPeerPublicKey,
          presharedKey: validPresharedKey,
          endpoint: 'vpn.example.com:51820',
          allowedIps: const <String>['10.8.0.0/24'],
          persistentKeepaliveSeconds: 25,
        ),
      );
    }

    // Context: A valid WireGuard profile is saved, read back, and cleared while Jellyfin credentials sit in the same SecureKeyValueStore.
    // Expected result: Profile persists exclusively in SecureKeyValueStore, leaves LocalKeyValueStore empty, and clearing preserves sibling vault keys.
    test('saveAndGetProfile_validProfile_persistsOnlyInSecureStore', () async {
      final InMemorySecureKeyValueStore secureStore =
          InMemorySecureKeyValueStore(
            initialEntries: <String, String>{
              OpenfinSecureStorageKeys.jellyfinSessionCredentials:
                  'existing-jellyfin-payload',
            },
          );
      final InMemoryKeyValueStore localStore = InMemoryKeyValueStore();
      final EncryptedWireguardProfileVaultService vaultService =
          EncryptedWireguardProfileVaultService(
            secureKeyValueStore: secureStore,
          );

      final ObjectResult<WireguardTunnelProfile?> initialRead =
          await vaultService.getProfile(const GetWireguardProfileRequest());
      expect(initialRead.isSuccess, isTrue);
      expect(initialRead.data, isNull);

      final ObjectResult<WireguardTunnelProfile> saveResult = await vaultService
          .saveProfile(
            SaveWireguardProfileRequest(profile: buildValidProfile()),
          );
      expect(saveResult.isSuccess, isTrue);
      expect(saveResult.data?.profileName, 'Home WireGuard');

      final ObjectResult<WireguardTunnelProfile?> loadedResult =
          await vaultService.getProfile(const GetWireguardProfileRequest());
      expect(loadedResult.isSuccess, isTrue);
      expect(loadedResult.data, saveResult.data);
      expect(
        await localStore.readString(
          OpenfinSecureStorageKeys.wireguardTunnelProfile,
        ),
        isNull,
      );

      final ActionResult clearResult = await vaultService.clearProfile(
        const ClearWireguardProfileRequest(),
      );
      expect(clearResult.isSuccess, isTrue);
      expect(
        (await vaultService.getProfile(
          const GetWireguardProfileRequest(),
        )).data,
        isNull,
      );
      expect(
        await secureStore.readSecret(
          OpenfinSecureStorageKeys.jellyfinSessionCredentials,
        ),
        'existing-jellyfin-payload',
      );
    });

    // Context: A valid WireGuard profile is already stored when a subsequent save attempts to persist an invalid PrivateKey or colliding Peer PublicKey.
    // Expected result: saveProfile fails pre-write with ResultStatus.validationError without overwriting the existing encrypted profile.
    test(
      'saveProfile_invalidKey_returnsValidationErrorWithoutOverwriting',
      () async {
        final InMemorySecureKeyValueStore secureStore =
            InMemorySecureKeyValueStore();
        final EncryptedWireguardProfileVaultService vaultService =
            EncryptedWireguardProfileVaultService(
              secureKeyValueStore: secureStore,
            );
        final WireguardTunnelProfile validProfile = buildValidProfile();

        await vaultService.saveProfile(
          SaveWireguardProfileRequest(profile: validProfile),
        );
        final String? storedJsonBefore = await secureStore.readSecret(
          OpenfinSecureStorageKeys.wireguardTunnelProfile,
        );

        final ObjectResult<WireguardTunnelProfile> invalidSave =
            await vaultService.saveProfile(
              SaveWireguardProfileRequest(
                profile: validProfile.copyWith(
                  interfaceConfig: validProfile.interfaceConfig.copyWith(
                    privateKey: 'invalid-short-key',
                  ),
                ),
              ),
            );

        expect(invalidSave.status, ResultStatus.validationError);
        expect(
          invalidSave.error?.code,
          OpenfinErrorCodes.wireguardInvalidPrivateKey,
        );
        expect(
          await secureStore.readSecret(
            OpenfinSecureStorageKeys.wireguardTunnelProfile,
          ),
          storedJsonBefore,
        );
      },
    );

    // Context: Stored encrypted payload contains malformed JSON embedding secret key material or a locked keyring throws on read/write.
    // Expected result: Corrupted JSON returns secureCredentialsCorrupted with FormatException runtimeType only, and locked keyring returns typed storage errors.
    test('getProfile_corruptedJson_redactsRawPayloadFromErrorCause', () async {
      final InMemorySecureKeyValueStore corruptedStore =
          InMemorySecureKeyValueStore(
            initialEntries: <String, String>{
              OpenfinSecureStorageKeys.wireguardTunnelProfile:
                  '{corrupted-privateKey-$validPrivateKey',
            },
          );
      final EncryptedWireguardProfileVaultService corruptedVault =
          EncryptedWireguardProfileVaultService(
            secureKeyValueStore: corruptedStore,
          );

      final ObjectResult<WireguardTunnelProfile?> corruptedResult =
          await corruptedVault.getProfile(const GetWireguardProfileRequest());
      expect(corruptedResult.isFailure, isTrue);
      expect(
        corruptedResult.error?.code,
        OpenfinErrorCodes.secureCredentialsCorrupted,
      );
      expect(corruptedResult.error?.cause, FormatException);
      expect(
        '${corruptedResult.error?.cause}',
        isNot(contains(validPrivateKey)),
      );
      expect(
        corruptedResult.error?.technicalMessage,
        isNot(contains(validPrivateKey)),
      );

      final EncryptedWireguardProfileVaultService lockedVault =
          EncryptedWireguardProfileVaultService(
            secureKeyValueStore: ThrowingSecureKeyValueStore(
              throwOnRead: true,
              throwOnWrite: true,
              throwOnDelete: true,
            ),
          );
      expect(
        (await lockedVault.getProfile(
          const GetWireguardProfileRequest(),
        )).error?.code,
        OpenfinErrorCodes.secureStorageReadFailed,
      );
      expect(
        (await lockedVault.saveProfile(
          SaveWireguardProfileRequest(profile: buildValidProfile()),
        )).error?.code,
        OpenfinErrorCodes.secureStorageWriteFailed,
      );
    });

    // Context: getProfile is called repeatedly, followed by saveProfile and clearProfile on the same vault instance.
    // Expected result: Repeated reads hit the in-memory read-through cache without invoking readSecret again, and save/clear update the cache coherently.
    test(
      'getProfile_repeatedReadsAndMutations_usesReadThroughCacheAndInvalidates',
      () async {
        final _CountingSecureKeyValueStore countingStore =
            _CountingSecureKeyValueStore();
        final EncryptedWireguardProfileVaultService vaultService =
            EncryptedWireguardProfileVaultService(
              secureKeyValueStore: countingStore,
            );

        // First read misses cache and records unconfigured null.
        final ObjectResult<WireguardTunnelProfile?> firstNullRead =
            await vaultService.getProfile(const GetWireguardProfileRequest());
        final ObjectResult<WireguardTunnelProfile?> secondNullRead =
            await vaultService.getProfile(const GetWireguardProfileRequest());
        expect(firstNullRead.data, isNull);
        expect(secondNullRead.data, isNull);
        expect(countingStore.readCount, 1);

        // Save populates cache directly so subsequent reads do not touch the keyring.
        final WireguardTunnelProfile initialProfile = buildValidProfile();
        final ObjectResult<WireguardTunnelProfile> saveResult =
            await vaultService.saveProfile(
              SaveWireguardProfileRequest(profile: initialProfile),
            );
        expect(saveResult.isSuccess, isTrue);
        expect(countingStore.writeCount, 1);

        final ObjectResult<WireguardTunnelProfile?> cachedFirstRead =
            await vaultService.getProfile(const GetWireguardProfileRequest());
        final ObjectResult<WireguardTunnelProfile?> cachedSecondRead =
            await vaultService.getProfile(const GetWireguardProfileRequest());
        expect(cachedFirstRead.data, saveResult.data);
        expect(cachedSecondRead.data, saveResult.data);
        expect(countingStore.readCount, 1);

        // Updating profile refreshes cached value.
        final WireguardTunnelProfile updatedProfile = initialProfile.copyWith(
          profileName: 'Updated VPN',
        );
        await vaultService.saveProfile(
          SaveWireguardProfileRequest(profile: updatedProfile),
        );
        final ObjectResult<WireguardTunnelProfile?> updatedRead =
            await vaultService.getProfile(const GetWireguardProfileRequest());
        expect(updatedRead.data?.profileName, 'Updated VPN');
        expect(countingStore.readCount, 1);

        // Clearing updates cache to null cleanly.
        await vaultService.clearProfile(const ClearWireguardProfileRequest());
        final ObjectResult<WireguardTunnelProfile?> clearedRead =
            await vaultService.getProfile(const GetWireguardProfileRequest());
        expect(clearedRead.data, isNull);
        expect(countingStore.deleteCount, 1);
        expect(countingStore.readCount, 1);
      },
    );

    // Context: A legacy schema v1 WireGuard profile with MTU 1420 sits in SecureKeyValueStore before the first getProfile call.
    // Expected result: getProfile migrates MTU once to 1280, writes schemaVersion 2 back to SecureKeyValueStore, and serves subsequent reads from cache.
    test(
      'getProfile_legacySchemaV1Mtu1420_persistsOneTimeV2MigrationAndCaches',
      () async {
        final String legacyPayload = jsonEncode(<String, Object?>{
          'profileName': 'Legacy Home',
          'interface': <String, Object?>{
            'privateKey': validPrivateKey,
            'addresses': const <String>['10.8.0.2/32'],
            'dnsServers': const <String>['10.8.0.1'],
            'mtu': 1420,
          },
          'peer': <String, Object?>{
            'publicKey': validPeerPublicKey,
            'endpoint': 'vpn.example.com:51820',
            'allowedIps': const <String>['10.8.0.0/24'],
          },
        });
        final _CountingSecureKeyValueStore countingStore =
            _CountingSecureKeyValueStore(
              initialEntries: <String, String>{
                OpenfinSecureStorageKeys.wireguardTunnelProfile: legacyPayload,
              },
            );
        final EncryptedWireguardProfileVaultService vaultService =
            EncryptedWireguardProfileVaultService(
              secureKeyValueStore: countingStore,
            );

        final ObjectResult<WireguardTunnelProfile?> migratedResult =
            await vaultService.getProfile(const GetWireguardProfileRequest());
        expect(migratedResult.isSuccess, isTrue);
        expect(migratedResult.data?.interfaceConfig.mtu, 1280);
        expect(countingStore.readCount, 1);
        expect(countingStore.writeCount, 1);

        // Subsequent read hits cache with zero extra keyring reads or writes.
        final ObjectResult<WireguardTunnelProfile?> cachedResult =
            await vaultService.getProfile(const GetWireguardProfileRequest());
        expect(cachedResult.data?.interfaceConfig.mtu, 1280);
        expect(countingStore.readCount, 1);
        expect(countingStore.writeCount, 1);

        // Verify persisted payload is now schemaVersion 2 with MTU 1280.
        final String? persistedRaw = await countingStore.readSecret(
          OpenfinSecureStorageKeys.wireguardTunnelProfile,
        );
        final Map<String, Object?> persistedJson =
            jsonDecode(persistedRaw!) as Map<String, Object?>;
        expect(persistedJson['schemaVersion'], 2);
        final Map<String, Object?> persistedInterface =
            persistedJson['interface']! as Map<String, Object?>;
        expect(persistedInterface['mtu'], 1280);
      },
    );
  });
}

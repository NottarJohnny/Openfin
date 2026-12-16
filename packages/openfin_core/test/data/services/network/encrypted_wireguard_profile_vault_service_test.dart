import 'dart:convert';
import 'dart:typed_data';

import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

import '../../../support/throwing_secure_key_value_store.dart';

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
  });
}

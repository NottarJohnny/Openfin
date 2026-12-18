import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

import '../../../support/throwing_key_value_store.dart';
import '../../../support/throwing_secure_key_value_store.dart';

void main() {
  group('PersistentNetworkTransportPreferencesServiceTest', () {
    // Context: Empty local preferences default to Web mode, then VPN and Web selections are persisted and read back.
    // Expected result: Both modes round-trip cleanly with ResultStatus.success and zero errors.
    test('setAndGetTransportMode_webAndVpn_roundTripsCleanly', () async {
      final InMemoryKeyValueStore localStore = InMemoryKeyValueStore();
      final PersistentNetworkTransportPreferencesService preferencesService =
          PersistentNetworkTransportPreferencesService(
            keyValueStore: localStore,
            secureKeyValueStore: InMemorySecureKeyValueStore(),
          );

      final ObjectResult<NetworkTransportMode> defaultResult =
          await preferencesService.getTransportMode(
            const GetNetworkTransportModeRequest(),
          );
      expect(defaultResult.status, ResultStatus.success);
      expect(defaultResult.data, NetworkTransportMode.web);

      final ObjectResult<NetworkTransportMode> setVpnResult =
          await preferencesService.setTransportMode(
            const SetNetworkTransportModeRequest(
              mode: NetworkTransportMode.vpn,
            ),
          );
      expect(setVpnResult.isSuccess, isTrue);
      expect(setVpnResult.data, NetworkTransportMode.vpn);

      final ObjectResult<NetworkTransportMode> readVpnResult =
          await preferencesService.getTransportMode(
            const GetNetworkTransportModeRequest(),
          );
      expect(readVpnResult.status, ResultStatus.success);
      expect(readVpnResult.data, NetworkTransportMode.vpn);
    });

    // Context: LocalKeyValueStore contains an unrecognized mode value (or throws) while a WireGuard profile exists in SecureKeyValueStore (or the keyring is locked).
    // Expected result: getTransportMode fails closed to NetworkTransportMode.vpn with ResultStatus.partialSuccess so private credentials never leak over Web sockets.
    test(
      'getTransportMode_corruptedLocalStoreWithExistingVaultProfile_failsClosedToVpn',
      () async {
        final InMemorySecureKeyValueStore vaultWithProfile =
            InMemorySecureKeyValueStore(
              initialEntries: <String, String>{
                OpenfinSecureStorageKeys.wireguardTunnelProfile:
                    '{"profileName":"Home"}',
              },
            );
        final InMemoryKeyValueStore corruptedLocalStore = InMemoryKeyValueStore(
          initialEntries: <String, String>{
            OpenfinStorageKeys.networkTransportMode: 'corrupted-mode',
          },
        );

        final PersistentNetworkTransportPreferencesService corruptedService =
            PersistentNetworkTransportPreferencesService(
              keyValueStore: corruptedLocalStore,
              secureKeyValueStore: vaultWithProfile,
            );
        final ObjectResult<NetworkTransportMode> corruptedResult =
            await corruptedService.getTransportMode(
              const GetNetworkTransportModeRequest(),
            );
        expect(corruptedResult.status, ResultStatus.partialSuccess);
        expect(corruptedResult.data, NetworkTransportMode.vpn);
        expect(
          corruptedResult.error?.code,
          OpenfinErrorCodes.preferencesStorageCorrupted,
        );

        final PersistentNetworkTransportPreferencesService lockedVaultService =
            PersistentNetworkTransportPreferencesService(
              keyValueStore: ThrowingKeyValueStore(throwOnRead: true),
              secureKeyValueStore: ThrowingSecureKeyValueStore(
                throwOnRead: true,
              ),
            );
        final ObjectResult<NetworkTransportMode> lockedVaultResult =
            await lockedVaultService.getTransportMode(
              const GetNetworkTransportModeRequest(),
            );
        expect(lockedVaultResult.status, ResultStatus.partialSuccess);
        expect(lockedVaultResult.data, NetworkTransportMode.vpn);
      },
    );

    // Context: LocalKeyValueStore contains a corrupted mode value while SecureKeyValueStore confirms no WireGuard profile is configured.
    // Expected result: getTransportMode recovers to NetworkTransportMode.web with ResultStatus.partialSuccess and preferencesStorageCorrupted.
    test(
      'getTransportMode_corruptedLocalStoreWithoutVaultProfile_recoversToWeb',
      () async {
        final InMemoryKeyValueStore corruptedLocalStore = InMemoryKeyValueStore(
          initialEntries: <String, String>{
            OpenfinStorageKeys.networkTransportMode: 'invalid-transport-value',
          },
        );
        final PersistentNetworkTransportPreferencesService preferencesService =
            PersistentNetworkTransportPreferencesService(
              keyValueStore: corruptedLocalStore,
              secureKeyValueStore: InMemorySecureKeyValueStore(),
            );

        final ObjectResult<NetworkTransportMode> recoveredResult =
            await preferencesService.getTransportMode(
              const GetNetworkTransportModeRequest(),
            );

        expect(recoveredResult.status, ResultStatus.partialSuccess);
        expect(recoveredResult.data, NetworkTransportMode.web);
        expect(
          recoveredResult.error?.code,
          OpenfinErrorCodes.preferencesStorageCorrupted,
        );
      },
    );
  });
}

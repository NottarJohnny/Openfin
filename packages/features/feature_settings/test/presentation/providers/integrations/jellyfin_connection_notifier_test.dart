import 'dart:async';

import 'package:feature_settings/feature_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../../support/fake_jellyfin_connection_service.dart';

void main() {
  group('JellyfinConnectionNotifierTest', () {
    const JellyfinSessionCredentials sampleJellyfinCredentials =
        JellyfinSessionCredentials(
          serverUrl: 'https://jellyfin.example.com',
          serverId: 'jf-server-1',
          userId: 'jf-user-1',
          deviceId: 'stable-device-id-001',
          username: 'alice',
          accessToken: 'jf-stored-token-123',
        );

    const SeerrSessionCredentials sampleSeerrCredentials =
        SeerrSessionCredentials(
          serverUrl: 'https://seerr.example.com',
          authMode: SeerrAuthMode.jellyfin,
          userId: '42',
          username: 'alice-seerr',
          sessionCredential: 'connect.sid=s%3Astored-cookie',
        );

    ProviderContainer createContainer({
      required EncryptedServerCredentialsVaultService vaultService,
      required FakeJellyfinConnectionService connectionService,
      LocalKeyValueStore? localKeyValueStore,
      JellyfinDeviceIdService? deviceIdService,
    }) {
      final LocalKeyValueStore effectiveLocalStore =
          localKeyValueStore ?? InMemoryKeyValueStore();
      return ProviderContainer(
        overrides: [
          localKeyValueStoreProvider.overrideWithValue(effectiveLocalStore),
          serverCredentialsVaultServiceProvider.overrideWithValue(vaultService),
          jellyfinConnectionServiceProvider.overrideWithValue(
            connectionService,
          ),
          if (deviceIdService != null)
            jellyfinDeviceIdServiceProvider.overrideWithValue(deviceIdService),
        ],
      );
    }

    // Context: The encrypted credentials vault has no persisted Jellyfin session at startup.
    // Expected result: Remains unconfigured with hasHydrated=true while issuing zero Jellyfin network calls.
    test(
      'restoreSession_noStoredCredentials_remainsUnconfiguredWithoutNetworkCalls',
      () async {
        final EncryptedServerCredentialsVaultService vaultService =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: InMemorySecureKeyValueStore(),
            );
        final FakeJellyfinConnectionService connectionService =
            FakeJellyfinConnectionService();

        final ProviderContainer container = createContainer(
          vaultService: vaultService,
          connectionService: connectionService,
        );
        addTearDown(container.dispose);

        container.read(jellyfinConnectionProvider);
        await Future<void>.delayed(Duration.zero);

        final JellyfinConnectionViewState state = container.read(
          jellyfinConnectionProvider,
        );
        expect(state.status, JellyfinConnectionStatus.unconfigured);
        expect(state.hasHydrated, isTrue);
        expect(state.credentials, isNull);
        expect(connectionService.validateSessionCalls, isEmpty);
      },
    );

    // Context: A valid Jellyfin session is persisted in the vault and session validation succeeds.
    // Expected result: Transitions to connected and populates serverInfo and userProfile.
    test('restoreSession_validCredentials_transitionsToConnected', () async {
      final EncryptedServerCredentialsVaultService vaultService =
          EncryptedServerCredentialsVaultService(
            secureKeyValueStore: InMemorySecureKeyValueStore(),
          );
      await vaultService.saveJellyfinCredentials(
        const SaveJellyfinCredentialsRequest(
          credentials: sampleJellyfinCredentials,
        ),
      );
      final FakeJellyfinConnectionService connectionService =
          FakeJellyfinConnectionService();

      final ProviderContainer container = createContainer(
        vaultService: vaultService,
        connectionService: connectionService,
      );
      addTearDown(container.dispose);

      container.read(jellyfinConnectionProvider);
      await Future<void>.delayed(Duration.zero);

      final JellyfinConnectionViewState state = container.read(
        jellyfinConnectionProvider,
      );
      expect(state.status, JellyfinConnectionStatus.connected);
      expect(state.credentials, sampleJellyfinCredentials);
      expect(state.serverInfo?.serverName, 'Home Jellyfin');
      expect(state.serverInfo?.version, '10.10.3');
      expect(state.userProfile?.username, 'alice');
      expect(state.lastError, isNull);
    });

    // Context: Persisted Jellyfin session validation fails with HTTP 401 (jellyfinSessionExpired).
    // Expected result: Transitions to sessionExpired while preserving stored serverUrl, username, and deviceId metadata.
    test(
      'restoreSession_sessionExpired401_transitionsToSessionExpiredAndPreservesMetadata',
      () async {
        final EncryptedServerCredentialsVaultService vaultService =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: InMemorySecureKeyValueStore(),
            );
        await vaultService.saveJellyfinCredentials(
          const SaveJellyfinCredentialsRequest(
            credentials: sampleJellyfinCredentials,
          ),
        );
        final FakeJellyfinConnectionService
        connectionService = FakeJellyfinConnectionService(
          validateSessionHandler: (_) async {
            return const ObjectResult<JellyfinSessionValidationResult>.failure(
              actionType: ResultActionType.fetch,
              status: ResultStatus.unauthorized,
              error: OpenfinError(
                code: OpenfinErrorCodes.jellyfinSessionExpired,
                localizationKey:
                    OpenfinErrorLocalizationKeys.jellyfinSessionExpired,
                technicalMessage: 'HTTP 401',
              ),
            );
          },
        );

        final ProviderContainer container = createContainer(
          vaultService: vaultService,
          connectionService: connectionService,
        );
        addTearDown(container.dispose);

        container.read(jellyfinConnectionProvider);
        await Future<void>.delayed(Duration.zero);

        final JellyfinConnectionViewState state = container.read(
          jellyfinConnectionProvider,
        );
        expect(state.status, JellyfinConnectionStatus.sessionExpired);
        expect(
          state.credentials?.serverUrl,
          sampleJellyfinCredentials.serverUrl,
        );
        expect(state.credentials?.username, sampleJellyfinCredentials.username);
        expect(state.credentials?.deviceId, sampleJellyfinCredentials.deviceId);
        expect(state.lastError?.code, OpenfinErrorCodes.jellyfinSessionExpired);
      },
    );

    // Context: Persisted Jellyfin session validation fails with HTTP 403 (jellyfinInsufficientPermissions).
    // Expected result: Preserves connected status and vault credentials while surfacing the insufficient-permissions error.
    test(
      'restoreSession_forbidden403_preservesConnectedStateWithError',
      () async {
        final EncryptedServerCredentialsVaultService vaultService =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: InMemorySecureKeyValueStore(),
            );
        await vaultService.saveJellyfinCredentials(
          const SaveJellyfinCredentialsRequest(
            credentials: sampleJellyfinCredentials,
          ),
        );
        final FakeJellyfinConnectionService
        connectionService = FakeJellyfinConnectionService(
          validateSessionHandler: (_) async {
            return const ObjectResult<JellyfinSessionValidationResult>.failure(
              actionType: ResultActionType.fetch,
              status: ResultStatus.unauthorized,
              error: OpenfinError(
                code: OpenfinErrorCodes.jellyfinInsufficientPermissions,
                localizationKey: OpenfinErrorLocalizationKeys
                    .jellyfinInsufficientPermissions,
                technicalMessage: 'HTTP 403',
              ),
            );
          },
        );

        final ProviderContainer container = createContainer(
          vaultService: vaultService,
          connectionService: connectionService,
        );
        addTearDown(container.dispose);

        container.read(jellyfinConnectionProvider);
        await Future<void>.delayed(Duration.zero);

        final JellyfinConnectionViewState state = container.read(
          jellyfinConnectionProvider,
        );
        expect(state.status, JellyfinConnectionStatus.connected);
        expect(state.credentials, sampleJellyfinCredentials);
        expect(
          state.lastError?.code,
          OpenfinErrorCodes.jellyfinInsufficientPermissions,
        );

        final ObjectResult<JellyfinSessionCredentials?> persisted =
            await vaultService.getJellyfinCredentials(
              const GetJellyfinCredentialsRequest(),
            );
        expect(persisted.data, sampleJellyfinCredentials);
      },
    );

    // Context: Persisted Jellyfin session validation fails because the server is unreachable/offline.
    // Expected result: Transitions to offline while preserving stored credentials in the vault.
    test(
      'restoreSession_offlineServer_transitionsToOfflineWithoutClearingVault',
      () async {
        final EncryptedServerCredentialsVaultService vaultService =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: InMemorySecureKeyValueStore(),
            );
        await vaultService.saveJellyfinCredentials(
          const SaveJellyfinCredentialsRequest(
            credentials: sampleJellyfinCredentials,
          ),
        );
        final FakeJellyfinConnectionService
        connectionService = FakeJellyfinConnectionService(
          validateSessionHandler: (_) async {
            return const ObjectResult<JellyfinSessionValidationResult>.failure(
              actionType: ResultActionType.fetch,
              status: ResultStatus.offline,
              error: OpenfinError(
                code: OpenfinErrorCodes.jellyfinServerUnreachable,
                localizationKey:
                    OpenfinErrorLocalizationKeys.jellyfinServerUnreachable,
                technicalMessage: 'Unreachable',
              ),
            );
          },
        );

        final ProviderContainer container = createContainer(
          vaultService: vaultService,
          connectionService: connectionService,
        );
        addTearDown(container.dispose);

        container.read(jellyfinConnectionProvider);
        await Future<void>.delayed(Duration.zero);

        final JellyfinConnectionViewState state = container.read(
          jellyfinConnectionProvider,
        );
        expect(state.status, JellyfinConnectionStatus.offline);
        expect(state.credentials, sampleJellyfinCredentials);
        expect(
          state.lastError?.code,
          OpenfinErrorCodes.jellyfinServerUnreachable,
        );

        final ObjectResult<JellyfinSessionCredentials?> persisted =
            await vaultService.getJellyfinCredentials(
              const GetJellyfinCredentialsRequest(),
            );
        expect(persisted.data, sampleJellyfinCredentials);
      },
    );

    // Context: Encrypted vault contains a corrupted JSON record for Jellyfin credentials.
    // Expected result: Transitions to vaultError with secureCredentialsCorrupted and issues zero network calls.
    test('restoreSession_vaultReadError_transitionsToVaultError', () async {
      final InMemorySecureKeyValueStore secureStore =
          InMemorySecureKeyValueStore();
      await secureStore.writeSecret(
        OpenfinSecureStorageKeys.jellyfinSessionCredentials,
        '{corrupted-json',
      );
      final EncryptedServerCredentialsVaultService vaultService =
          EncryptedServerCredentialsVaultService(
            secureKeyValueStore: secureStore,
          );
      final FakeJellyfinConnectionService connectionService =
          FakeJellyfinConnectionService();

      final ProviderContainer container = createContainer(
        vaultService: vaultService,
        connectionService: connectionService,
      );
      addTearDown(container.dispose);

      container.read(jellyfinConnectionProvider);
      await Future<void>.delayed(Duration.zero);

      final JellyfinConnectionViewState state = container.read(
        jellyfinConnectionProvider,
      );
      expect(state.status, JellyfinConnectionStatus.vaultError);
      expect(state.credentials, isNull);
      expect(
        state.lastError?.code,
        OpenfinErrorCodes.secureCredentialsCorrupted,
      );
      expect(connectionService.validateSessionCalls, isEmpty);
    });

    // Context: User connects for the first time, disconnects, and connects again.
    // Expected result: Persists credentials to the encrypted vault and reuses the same stable installation DeviceId across disconnect/reconnect.
    test(
      'connect_validCredentials_persistsVaultAndReusesStableDeviceId',
      () async {
        final InMemoryKeyValueStore localStore = InMemoryKeyValueStore();
        int generatorCount = 0;
        final PersistentJellyfinDeviceIdService deviceIdService =
            PersistentJellyfinDeviceIdService(
              keyValueStore: localStore,
              deviceIdGenerator: () {
                generatorCount++;
                return 'stable-install-device-id-$generatorCount';
              },
            );
        final EncryptedServerCredentialsVaultService vaultService =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: InMemorySecureKeyValueStore(),
            );
        final FakeJellyfinConnectionService connectionService =
            FakeJellyfinConnectionService();

        final ProviderContainer container = createContainer(
          vaultService: vaultService,
          connectionService: connectionService,
          localKeyValueStore: localStore,
          deviceIdService: deviceIdService,
        );
        addTearDown(container.dispose);

        final JellyfinConnectionNotifier notifier = container.read(
          jellyfinConnectionProvider.notifier,
        );
        await Future<void>.delayed(Duration.zero);

        final bool firstConnected = await notifier.connect(
          rawServerUrl: 'jellyfin.example.com',
          username: 'alice',
          password: 'secret-password',
        );
        expect(firstConnected, isTrue);
        expect(
          container.read(jellyfinConnectionProvider).status,
          JellyfinConnectionStatus.connected,
        );

        final ObjectResult<JellyfinSessionCredentials?> saved =
            await vaultService.getJellyfinCredentials(
              const GetJellyfinCredentialsRequest(),
            );
        expect(saved.data?.deviceId, 'stable-install-device-id-1');
        expect(saved.data?.serverUrl, 'https://jellyfin.example.com');

        await notifier.disconnect();
        final bool secondConnected = await notifier.connect(
          rawServerUrl: 'jellyfin.example.com',
          username: 'alice',
          password: 'secret-password',
        );
        expect(secondConnected, isTrue);
        expect(connectionService.authenticateCalls.length, 2);
        expect(
          connectionService.authenticateCalls[0].deviceId,
          'stable-install-device-id-1',
        );
        expect(
          connectionService.authenticateCalls[1].deviceId,
          'stable-install-device-id-1',
        );
        expect(generatorCount, 1);
      },
    );

    // Context: Persisted session expires with 401 and user re-authenticates via connect().
    // Expected result: Reuses the existing session's persisted DeviceId instead of generating a new device entry.
    test('connect_afterSessionExpired_reusesExistingDeviceId', () async {
      final EncryptedServerCredentialsVaultService vaultService =
          EncryptedServerCredentialsVaultService(
            secureKeyValueStore: InMemorySecureKeyValueStore(),
          );
      await vaultService.saveJellyfinCredentials(
        const SaveJellyfinCredentialsRequest(
          credentials: sampleJellyfinCredentials,
        ),
      );
      final FakeJellyfinConnectionService
      connectionService = FakeJellyfinConnectionService(
        validateSessionHandler: (_) async {
          return const ObjectResult<JellyfinSessionValidationResult>.failure(
            actionType: ResultActionType.fetch,
            status: ResultStatus.unauthorized,
            error: OpenfinError(
              code: OpenfinErrorCodes.jellyfinSessionExpired,
              localizationKey:
                  OpenfinErrorLocalizationKeys.jellyfinSessionExpired,
              technicalMessage: 'HTTP 401',
            ),
          );
        },
      );

      final ProviderContainer container = createContainer(
        vaultService: vaultService,
        connectionService: connectionService,
      );
      addTearDown(container.dispose);

      final JellyfinConnectionNotifier notifier = container.read(
        jellyfinConnectionProvider.notifier,
      );
      await Future<void>.delayed(Duration.zero);
      expect(
        container.read(jellyfinConnectionProvider).status,
        JellyfinConnectionStatus.sessionExpired,
      );

      final bool reconnected = await notifier.connect(
        rawServerUrl: sampleJellyfinCredentials.serverUrl,
        username: sampleJellyfinCredentials.username,
        password: 'new-password',
      );

      expect(reconnected, isTrue);
      expect(connectionService.authenticateCalls.length, 1);
      expect(
        connectionService.authenticateCalls.single.deviceId,
        sampleJellyfinCredentials.deviceId,
      );
      expect(
        container.read(jellyfinConnectionProvider).status,
        JellyfinConnectionStatus.connected,
      );
    });

    // Context: User disconnects while a startup restoreSession call is still in flight, and Seerr credentials also exist in the vault.
    // Expected result: Session epoch discards the stale restore response, state remains unconfigured, only Jellyfin credentials are cleared, and Seerr credentials remain untouched.
    test(
      'disconnect_inFlightRestore_epochGuardDiscardsStaleResponseAndClearsOnlyJellyfinVault',
      () async {
        final EncryptedServerCredentialsVaultService vaultService =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: InMemorySecureKeyValueStore(),
            );
        await vaultService.saveJellyfinCredentials(
          const SaveJellyfinCredentialsRequest(
            credentials: sampleJellyfinCredentials,
          ),
        );
        await vaultService.saveSeerrCredentials(
          const SaveSeerrCredentialsRequest(
            credentials: sampleSeerrCredentials,
          ),
        );

        final Completer<ObjectResult<JellyfinSessionValidationResult>>
        inFlightCompleter =
            Completer<ObjectResult<JellyfinSessionValidationResult>>();
        final FakeJellyfinConnectionService connectionService =
            FakeJellyfinConnectionService(
              validateSessionHandler: (_) => inFlightCompleter.future,
            );

        final ProviderContainer container = createContainer(
          vaultService: vaultService,
          connectionService: connectionService,
        );
        addTearDown(container.dispose);

        final JellyfinConnectionNotifier notifier = container.read(
          jellyfinConnectionProvider.notifier,
        );
        final Future<void> restoreFuture = notifier.restoreSession();

        await Future<void>.delayed(Duration.zero);
        expect(
          container.read(jellyfinConnectionProvider).status,
          JellyfinConnectionStatus.connecting,
        );

        await notifier.disconnect();

        inFlightCompleter.complete(
          const ObjectResult<JellyfinSessionValidationResult>.success(
            actionType: ResultActionType.fetch,
            data: JellyfinSessionValidationResult(
              serverInfo: JellyfinPublicSystemInfo(
                serverId: 'jf-server-1',
                serverName: 'Home Jellyfin',
                version: '10.10.3',
                productName: 'Jellyfin Server',
                isStartupWizardCompleted: true,
              ),
              userProfile: JellyfinUserProfile(
                userId: 'jf-user-1',
                username: 'alice',
                isAdministrator: false,
                hasPassword: true,
              ),
            ),
          ),
        );
        await restoreFuture;

        final JellyfinConnectionViewState finalState = container.read(
          jellyfinConnectionProvider,
        );
        expect(finalState.status, JellyfinConnectionStatus.unconfigured);
        expect(finalState.credentials, isNull);
        expect(connectionService.logoutCalls.length, 1);

        final ObjectResult<JellyfinSessionCredentials?> jellyfinAfter =
            await vaultService.getJellyfinCredentials(
              const GetJellyfinCredentialsRequest(),
            );
        final ObjectResult<SeerrSessionCredentials?> seerrAfter =
            await vaultService.getSeerrCredentials(
              const GetSeerrCredentialsRequest(),
            );
        expect(jellyfinAfter.data, isNull);
        expect(seerrAfter.data, sampleSeerrCredentials);
      },
    );
  });
}

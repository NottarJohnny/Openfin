import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:feature_settings/feature_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../../support/fake_seerr_connection_service.dart';
import '../../../support/fake_wireguard_tunnel_service.dart';

void main() {
  group('SeerrConnectionNotifierTest', () {
    const SeerrSessionCredentials sampleSeerrCredentials =
        SeerrSessionCredentials(
          serverUrl: 'https://seerr.example.com',
          authMode: SeerrAuthMode.jellyfin,
          userId: '42',
          username: 'alice',
          sessionCredential: 'connect.sid=s%3Astored-cookie',
        );

    const JellyfinSessionCredentials sampleJellyfinCredentials =
        JellyfinSessionCredentials(
          serverUrl: 'https://jellyfin.example.com',
          serverId: 'jf-server-1',
          userId: 'jf-user-1',
          username: 'alice-jf',
          deviceId: 'device-123',
          accessToken: 'jf-token-xyz',
        );

    ProviderContainer createContainer({
      required EncryptedServerCredentialsVaultService vaultService,
      required FakeSeerrConnectionService connectionService,
    }) {
      return ProviderContainer(
        overrides: [
          serverCredentialsVaultServiceProvider.overrideWithValue(vaultService),
          seerrConnectionServiceProvider.overrideWithValue(connectionService),
        ],
      );
    }

    // Context: The encrypted credentials vault has no persisted Seerr session at startup.
    // Expected result: Settles to unconfigured with hasHydrated=true while issuing zero Seerr network calls.
    test(
      'restoreSession_emptyVault_settlesUnconfiguredWithZeroNetworkCalls',
      () async {
        final InMemorySecureKeyValueStore secureStore =
            InMemorySecureKeyValueStore();
        final EncryptedServerCredentialsVaultService vaultService =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: secureStore,
            );
        final FakeSeerrConnectionService connectionService =
            FakeSeerrConnectionService();

        final ProviderContainer container = createContainer(
          vaultService: vaultService,
          connectionService: connectionService,
        );
        addTearDown(container.dispose);

        container.read(seerrConnectionProvider);
        container.read(seerrConnectionProvider);
        await Future<void>.delayed(Duration.zero);

        final SeerrConnectionViewState state = container.read(
          seerrConnectionProvider,
        );
        expect(state.status, SeerrConnectionStatus.unconfigured);
        expect(state.hasHydrated, isTrue);
        expect(state.credentials, isNull);
        expect(connectionService.validateSessionCalls, isEmpty);
      },
    );

    // Context: A valid Seerr session is persisted in the vault and /api/v1/auth/me succeeds.
    // Expected result: Transitions to connected and populates serverStatus and userProfile.
    test('restoreSession_validVaultSession_transitionsToConnected', () async {
      final InMemorySecureKeyValueStore secureStore =
          InMemorySecureKeyValueStore();
      final EncryptedServerCredentialsVaultService vaultService =
          EncryptedServerCredentialsVaultService(
            secureKeyValueStore: secureStore,
          );
      await vaultService.saveSeerrCredentials(
        const SaveSeerrCredentialsRequest(credentials: sampleSeerrCredentials),
      );

      final FakeSeerrConnectionService connectionService =
          FakeSeerrConnectionService(
            validateSessionHandler: (_) async {
              return const ObjectResult<SeerrSessionValidationResult>.success(
                actionType: ResultActionType.fetch,
                data: SeerrSessionValidationResult(
                  serverStatus: SeerrServerStatus(version: '2.5.1'),
                  userProfile: SeerrUserProfile(
                    userId: '42',
                    username: 'Alice',
                    permissions: 32,
                  ),
                ),
              );
            },
          );

      final ProviderContainer container = createContainer(
        vaultService: vaultService,
        connectionService: connectionService,
      );
      addTearDown(container.dispose);

      container.read(seerrConnectionProvider);
      await Future<void>.delayed(Duration.zero);

      final SeerrConnectionViewState state = container.read(
        seerrConnectionProvider,
      );
      expect(state.status, SeerrConnectionStatus.connected);
      expect(state.credentials, sampleSeerrCredentials);
      expect(state.serverStatus?.version, '2.5.1');
      expect(state.userProfile?.username, 'Alice');
      expect(state.lastError, isNull);
    });

    // Context: Vault contains legacy Seerr credentials with a non-numeric/stale userId, and /api/v1/auth/me returns numeric userId "42".
    // Expected result: Updates credentials.userId to "42" in state and persists the hydrated record back to ServerCredentialsVaultService.
    test(
      'restoreSession_legacyCredentialsMissingNumericUserId_hydratesAndPersistsUserIdFromAuthMe',
      () async {
        const SeerrSessionCredentials legacyCredentials =
            SeerrSessionCredentials(
              serverUrl: 'https://seerr.example.com',
              authMode: SeerrAuthMode.jellyfin,
              userId: 'legacy-non-numeric-id',
              username: 'alice',
              sessionCredential: 'connect.sid=s%3Astored-cookie',
            );

        final InMemorySecureKeyValueStore secureStore =
            InMemorySecureKeyValueStore();
        final EncryptedServerCredentialsVaultService vaultService =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: secureStore,
            );
        await vaultService.saveSeerrCredentials(
          const SaveSeerrCredentialsRequest(credentials: legacyCredentials),
        );

        final FakeSeerrConnectionService connectionService =
            FakeSeerrConnectionService(
              validateSessionHandler: (_) async {
                return const ObjectResult<SeerrSessionValidationResult>.success(
                  actionType: ResultActionType.fetch,
                  data: SeerrSessionValidationResult(
                    serverStatus: SeerrServerStatus(version: '2.5.1'),
                    userProfile: SeerrUserProfile(
                      userId: '42',
                      username: 'Alice',
                      permissions: 32,
                    ),
                  ),
                );
              },
            );

        final ProviderContainer container = createContainer(
          vaultService: vaultService,
          connectionService: connectionService,
        );
        addTearDown(container.dispose);

        container.read(seerrConnectionProvider);
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);

        final SeerrConnectionViewState state = container.read(
          seerrConnectionProvider,
        );
        expect(state.status, SeerrConnectionStatus.connected);
        expect(state.credentials?.userId, '42');
        expect(state.credentials?.serverUrl, legacyCredentials.serverUrl);
        expect(state.credentials?.username, legacyCredentials.username);
        expect(
          state.credentials?.sessionCredential,
          legacyCredentials.sessionCredential,
        );

        final ObjectResult<SeerrSessionCredentials?> persistedResult =
            await vaultService.getSeerrCredentials(
              const GetSeerrCredentialsRequest(),
            );
        expect(persistedResult.isSuccess, isTrue);
        expect(persistedResult.data?.userId, '42');
      },
    );

    // Context: Stored Seerr session validation receives HTTP 401 (seerrSessionExpired).
    // Expected result: Transitions to sessionExpired while retaining credentials metadata for fast reconnection.
    test(
      'restoreSession_401Response_transitionsToSessionExpiredRetainingMetadata',
      () async {
        final InMemorySecureKeyValueStore secureStore =
            InMemorySecureKeyValueStore();
        final EncryptedServerCredentialsVaultService vaultService =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: secureStore,
            );
        await vaultService.saveSeerrCredentials(
          const SaveSeerrCredentialsRequest(
            credentials: sampleSeerrCredentials,
          ),
        );

        final FakeSeerrConnectionService connectionService =
            FakeSeerrConnectionService(
              validateSessionHandler: (_) async {
                return const ObjectResult<SeerrSessionValidationResult>.failure(
                  actionType: ResultActionType.fetch,
                  status: ResultStatus.unauthorized,
                  error: OpenfinError(
                    code: OpenfinErrorCodes.seerrSessionExpired,
                    localizationKey:
                        OpenfinErrorLocalizationKeys.seerrSessionExpired,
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

        container.read(seerrConnectionProvider);
        await Future<void>.delayed(Duration.zero);

        final SeerrConnectionViewState state = container.read(
          seerrConnectionProvider,
        );
        expect(state.status, SeerrConnectionStatus.sessionExpired);
        expect(state.credentials?.serverUrl, sampleSeerrCredentials.serverUrl);
        expect(state.credentials?.username, sampleSeerrCredentials.username);
        expect(state.credentials?.authMode, sampleSeerrCredentials.authMode);
        expect(state.lastError?.code, OpenfinErrorCodes.seerrSessionExpired);
      },
    );

    // Context: Stored Seerr session validation fails because the server is unreachable or offline.
    // Expected result: Transitions to offline while preserving the encrypted Seerr credentials in the vault.
    test(
      'restoreSession_offlineResponse_transitionsToOfflinePreservingVault',
      () async {
        final InMemorySecureKeyValueStore secureStore =
            InMemorySecureKeyValueStore();
        final EncryptedServerCredentialsVaultService vaultService =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: secureStore,
            );
        await vaultService.saveSeerrCredentials(
          const SaveSeerrCredentialsRequest(
            credentials: sampleSeerrCredentials,
          ),
        );

        final FakeSeerrConnectionService connectionService =
            FakeSeerrConnectionService(
              validateSessionHandler: (_) async {
                return const ObjectResult<SeerrSessionValidationResult>.failure(
                  actionType: ResultActionType.fetch,
                  status: ResultStatus.offline,
                  error: OpenfinError(
                    code: OpenfinErrorCodes.seerrServerUnreachable,
                    localizationKey:
                        OpenfinErrorLocalizationKeys.seerrServerUnreachable,
                    technicalMessage: 'Server unreachable',
                  ),
                );
              },
            );

        final ProviderContainer container = createContainer(
          vaultService: vaultService,
          connectionService: connectionService,
        );
        addTearDown(container.dispose);

        container.read(seerrConnectionProvider);
        await Future<void>.delayed(Duration.zero);

        final SeerrConnectionViewState state = container.read(
          seerrConnectionProvider,
        );
        expect(state.status, SeerrConnectionStatus.offline);
        expect(state.credentials, sampleSeerrCredentials);
        expect(state.lastError?.code, OpenfinErrorCodes.seerrServerUnreachable);

        final ObjectResult<SeerrSessionCredentials?> persistedResult =
            await vaultService.getSeerrCredentials(
              const GetSeerrCredentialsRequest(),
            );
        expect(persistedResult.data, sampleSeerrCredentials);
      },
    );

    // Context: Stored Seerr session validation receives HTTP 403 (seerrInsufficientPermissions).
    // Expected result: Preserves the vault credentials and connected status while surfacing the insufficient-permissions error.
    test(
      'restoreSession_403Response_preservesVaultAndSurfacesPermissionError',
      () async {
        final InMemorySecureKeyValueStore secureStore =
            InMemorySecureKeyValueStore();
        final EncryptedServerCredentialsVaultService vaultService =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: secureStore,
            );
        await vaultService.saveSeerrCredentials(
          const SaveSeerrCredentialsRequest(
            credentials: sampleSeerrCredentials,
          ),
        );

        final FakeSeerrConnectionService connectionService =
            FakeSeerrConnectionService(
              validateSessionHandler: (_) async {
                return const ObjectResult<SeerrSessionValidationResult>.failure(
                  actionType: ResultActionType.fetch,
                  status: ResultStatus.unauthorized,
                  error: OpenfinError(
                    code: OpenfinErrorCodes.seerrInsufficientPermissions,
                    localizationKey: OpenfinErrorLocalizationKeys
                        .seerrInsufficientPermissions,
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

        container.read(seerrConnectionProvider);
        await Future<void>.delayed(Duration.zero);

        final SeerrConnectionViewState state = container.read(
          seerrConnectionProvider,
        );
        expect(state.status, SeerrConnectionStatus.connected);
        expect(state.credentials, sampleSeerrCredentials);
        expect(
          state.lastError?.code,
          OpenfinErrorCodes.seerrInsufficientPermissions,
        );

        final ObjectResult<SeerrSessionCredentials?> persistedResult =
            await vaultService.getSeerrCredentials(
              const GetSeerrCredentialsRequest(),
            );
        expect(persistedResult.data, sampleSeerrCredentials);
      },
    );

    // Context: Encrypted vault contains a corrupted JSON record for Seerr credentials.
    // Expected result: Transitions to vaultError with secureCredentialsCorrupted and never falls back to cleartext.
    test('restoreSession_corruptedVault_transitionsToVaultError', () async {
      final InMemorySecureKeyValueStore secureStore =
          InMemorySecureKeyValueStore();
      await secureStore.writeSecret(
        OpenfinSecureStorageKeys.seerrSessionCredentials,
        '{corrupted-json',
      );
      final EncryptedServerCredentialsVaultService vaultService =
          EncryptedServerCredentialsVaultService(
            secureKeyValueStore: secureStore,
          );
      final FakeSeerrConnectionService connectionService =
          FakeSeerrConnectionService();

      final ProviderContainer container = createContainer(
        vaultService: vaultService,
        connectionService: connectionService,
      );
      addTearDown(container.dispose);

      container.read(seerrConnectionProvider);
      await Future<void>.delayed(Duration.zero);

      final SeerrConnectionViewState state = container.read(
        seerrConnectionProvider,
      );
      expect(state.status, SeerrConnectionStatus.vaultError);
      expect(state.credentials, isNull);
      expect(
        state.lastError?.code,
        OpenfinErrorCodes.secureCredentialsCorrupted,
      );
      expect(connectionService.validateSessionCalls, isEmpty);
    });

    // Context: User confirms Disconnect while an initial session restoration request is still in flight, and Jellyfin credentials also exist in the vault.
    // Expected result: Stale restore response is discarded via session epoch, state stays unconfigured, only Seerr credentials are cleared, and Jellyfin credentials remain untouched.
    test(
      'disconnect_duringInFlightRestore_discardsStaleResponseAndClearsOnlySeerrVault',
      () async {
        final InMemorySecureKeyValueStore secureStore =
            InMemorySecureKeyValueStore();
        final EncryptedServerCredentialsVaultService vaultService =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: secureStore,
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

        final Completer<ObjectResult<SeerrSessionValidationResult>>
        inFlightValidationCompleter =
            Completer<ObjectResult<SeerrSessionValidationResult>>();

        final FakeSeerrConnectionService connectionService =
            FakeSeerrConnectionService(
              validateSessionHandler: (_) => inFlightValidationCompleter.future,
            );

        final ProviderContainer container = createContainer(
          vaultService: vaultService,
          connectionService: connectionService,
        );
        addTearDown(container.dispose);

        final SeerrConnectionNotifier notifier = container.read(
          seerrConnectionProvider.notifier,
        );
        final Future<void> restoreFuture = notifier.restoreSession();

        // Allow restoreSession to read the vault and enter the in-flight HTTP call.
        await Future<void>.delayed(Duration.zero);
        expect(
          container.read(seerrConnectionProvider).status,
          SeerrConnectionStatus.connecting,
        );

        // User disconnects while restoreSession is still awaiting validateSession.
        await notifier.disconnect();

        // Now resolve the stale in-flight validation with a successful payload.
        inFlightValidationCompleter.complete(
          const ObjectResult<SeerrSessionValidationResult>.success(
            actionType: ResultActionType.fetch,
            data: SeerrSessionValidationResult(
              serverStatus: SeerrServerStatus(version: '2.5.1'),
              userProfile: SeerrUserProfile(
                userId: '42',
                username: 'Alice',
                permissions: 32,
              ),
            ),
          ),
        );
        await restoreFuture;

        final SeerrConnectionViewState finalState = container.read(
          seerrConnectionProvider,
        );
        expect(finalState.status, SeerrConnectionStatus.unconfigured);
        expect(finalState.credentials, isNull);
        expect(connectionService.logoutCalls.length, 1);

        final ObjectResult<SeerrSessionCredentials?> seerrAfter =
            await vaultService.getSeerrCredentials(
              const GetSeerrCredentialsRequest(),
            );
        final ObjectResult<JellyfinSessionCredentials?> jellyfinAfter =
            await vaultService.getJellyfinCredentials(
              const GetJellyfinCredentialsRequest(),
            );
        expect(seerrAfter.data, isNull);
        expect(jellyfinAfter.data, sampleJellyfinCredentials);
      },
    );

    // Context: VPN mode is pre-hydrated before Frame 1 while the WireGuard tunnel is unconfigured or disconnected.
    // Expected result: restoreSession dispatches zero Seerr network requests and keeps stored credentials intact in offline state.
    test(
      'restoreSession_vpnModeNotConnected_dispatchesZeroNetworkRequests',
      () async {
        final InMemorySecureKeyValueStore secureStore =
            InMemorySecureKeyValueStore();
        final EncryptedServerCredentialsVaultService vaultService =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: secureStore,
            );
        await vaultService.saveSeerrCredentials(
          const SaveSeerrCredentialsRequest(
            credentials: sampleSeerrCredentials,
          ),
        );
        final FakeSeerrConnectionService connectionService =
            FakeSeerrConnectionService();
        final FakeWireguardTunnelService tunnelService =
            FakeWireguardTunnelService();
        addTearDown(tunnelService.dispose);

        final ProviderContainer container = ProviderContainer(
          overrides: [
            localKeyValueStoreProvider.overrideWithValue(
              InMemoryKeyValueStore(),
            ),
            secureKeyValueStoreProvider.overrideWithValue(secureStore),
            serverCredentialsVaultServiceProvider.overrideWithValue(
              vaultService,
            ),
            seerrConnectionServiceProvider.overrideWithValue(connectionService),
            wireguardTunnelServiceProvider.overrideWithValue(tunnelService),
            startupPreferencesSnapshotProvider.overrideWithValue(
              StartupPreferencesSnapshot(
                themePreferences: OpenfinThemePreferences.defaultPreferences,
                languagePreference: OpenfinLanguagePreference.system,
                featureFlags: const <FeatureFlagState>[],
                networkTransportMode: NetworkTransportMode.vpn,
              ),
            ),
          ],
        );
        addTearDown(container.dispose);

        container.read(seerrConnectionProvider);
        await pumpEventQueue();

        final SeerrConnectionViewState state = container.read(
          seerrConnectionProvider,
        );
        expect(state.status, SeerrConnectionStatus.offline);
        expect(state.credentials, sampleSeerrCredentials);
        expect(connectionService.validateSessionCalls, isEmpty);
      },
    );

    // Context: Seerr has dual Web (https://...) and VPN (http://10.8.0.1:5055) URLs configured and the user switches Web -> VPN -> Web.
    // Expected result: Switches active wire endpoints automatically through the loopback capability bridge without erasing stored session cookies.
    test(
      'switchTransportMode_dualUrlsConfigured_switchesActiveEndpointWithoutErasingTokens',
      () async {
        final String validPrivateKey = base64Encode(
          Uint8List.fromList(List<int>.generate(32, (int index) => index + 1)),
        );
        final String validPeerPublicKey = base64Encode(
          Uint8List.fromList(
            List<int>.generate(32, (int index) => 220 - index),
          ),
        );

        final InMemoryKeyValueStore localStore = InMemoryKeyValueStore();
        final InMemorySecureKeyValueStore secureStore =
            InMemorySecureKeyValueStore();
        final EncryptedServerCredentialsVaultService vaultService =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: secureStore,
            );
        const SeerrSessionCredentials dualCredentials = SeerrSessionCredentials(
          serverUrl: 'https://seerr.example.com',
          vpnServerUrl: 'http://10.8.0.1:5055/seerr',
          useSameUrlForVpn: false,
          authMode: SeerrAuthMode.jellyfin,
          userId: '42',
          username: 'alice',
          sessionCredential: 'connect.sid=s%3Astored-cookie',
        );
        await vaultService.saveSeerrCredentials(
          const SaveSeerrCredentialsRequest(credentials: dualCredentials),
        );
        final EncryptedWireguardProfileVaultService wgVault =
            EncryptedWireguardProfileVaultService(
              secureKeyValueStore: secureStore,
            );
        await wgVault.saveProfile(
          SaveWireguardProfileRequest(
            profile: WireguardTunnelProfile(
              profileName: 'Home VPN',
              interfaceConfig: WireguardInterfaceConfig(
                privateKey: validPrivateKey,
                addresses: const <String>['10.8.0.2/32'],
              ),
              peerConfig: WireguardPeerConfig(
                publicKey: validPeerPublicKey,
                endpoint: 'vpn.example.com:51820',
                allowedIps: const <String>['10.8.0.0/24'],
              ),
            ),
          ),
        );

        final FakeSeerrConnectionService connectionService =
            FakeSeerrConnectionService();
        final FakeWireguardTunnelService tunnelService =
            FakeWireguardTunnelService();
        addTearDown(tunnelService.dispose);

        final ProviderContainer container = ProviderContainer(
          overrides: [
            localKeyValueStoreProvider.overrideWithValue(localStore),
            secureKeyValueStoreProvider.overrideWithValue(secureStore),
            serverCredentialsVaultServiceProvider.overrideWithValue(
              vaultService,
            ),
            seerrConnectionServiceProvider.overrideWithValue(connectionService),
            wireguardProfileVaultServiceProvider.overrideWithValue(wgVault),
            wireguardTunnelServiceProvider.overrideWithValue(tunnelService),
          ],
        );
        addTearDown(container.dispose);

        final ProviderSubscription<SeerrConnectionViewState> subscription =
            container.listen(seerrConnectionProvider, (_, _) {});
        addTearDown(subscription.close);

        await pumpEventQueue();
        expect(
          connectionService.validateSessionCalls.last.serverUrl,
          'https://seerr.example.com',
        );

        await container
            .read(networkTransportProvider.notifier)
            .selectTransportMode(NetworkTransportMode.vpn);
        await pumpEventQueue();

        expect(
          connectionService.validateSessionCalls.last.serverUrl,
          '${FakeWireguardTunnelService.sampleLoopbackBridgeBaseUrl}/seerr/seerr',
        );
        expect(
          container
              .read(seerrConnectionProvider)
              .credentials
              ?.sessionCredential,
          'connect.sid=s%3Astored-cookie',
        );

        await container
            .read(networkTransportProvider.notifier)
            .selectTransportMode(NetworkTransportMode.web);
        await pumpEventQueue();

        expect(
          connectionService.validateSessionCalls.last.serverUrl,
          'https://seerr.example.com',
        );
      },
    );

    // Context: Seerr was configured as a pure VPN-only server (useSameUrlForVpn: false, empty Web serverUrl) and transport switches to Web mode.
    // Expected result: Dispatches zero network calls in Web mode, flags missingWebModeServerUrl, and preserves stored credentials in the vault.
    test(
      'switchTransportMode_vpnOnlyServerSwitchedToWeb_preservesCredentialsAndFlagsMissingWebUrl',
      () async {
        final InMemorySecureKeyValueStore secureStore =
            InMemorySecureKeyValueStore();
        final EncryptedServerCredentialsVaultService vaultService =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: secureStore,
            );
        const SeerrSessionCredentials vpnOnlyCredentials =
            SeerrSessionCredentials(
              serverUrl: '',
              vpnServerUrl: 'http://10.8.0.1:5055',
              useSameUrlForVpn: false,
              authMode: SeerrAuthMode.local,
              userId: '42',
              username: 'alice',
              sessionCredential: 'connect.sid=s%3Astored-cookie',
            );
        await vaultService.saveSeerrCredentials(
          const SaveSeerrCredentialsRequest(credentials: vpnOnlyCredentials),
        );
        final FakeSeerrConnectionService connectionService =
            FakeSeerrConnectionService();

        final ProviderContainer container = createContainer(
          vaultService: vaultService,
          connectionService: connectionService,
        );
        addTearDown(container.dispose);

        container.read(seerrConnectionProvider);
        await pumpEventQueue();

        final SeerrConnectionViewState state = container.read(
          seerrConnectionProvider,
        );
        expect(state.status, SeerrConnectionStatus.offline);
        expect(
          state.lastError?.code,
          OpenfinErrorCodes.missingWebModeServerUrl,
        );
        expect(
          state.isMissingServerUrlForMode(NetworkTransportMode.web),
          isTrue,
        );
        expect(state.credentials, vpnOnlyCredentials);
        expect(connectionService.validateSessionCalls, isEmpty);
      },
    );
  });
}

import 'dart:async';

import 'package:feature_settings/feature_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../../support/fake_jellyfin_connection_service.dart';
import '../../../support/fake_wireguard_tunnel_service.dart';

void main() {
  group('JellyfinQuickConnectNotifierTest', () {
    ProviderContainer createContainer({
      required FakeJellyfinConnectionService connectionService,
      required EncryptedServerCredentialsVaultService vaultService,
      FakeWireguardTunnelService? tunnelService,
      StartupPreferencesSnapshot? startupSnapshot,
      JellyfinQuickConnectNotifier Function()? notifierBuilder,
    }) {
      final InMemoryKeyValueStore localStore = InMemoryKeyValueStore();
      final InMemorySecureKeyValueStore secureStore =
          InMemorySecureKeyValueStore();
      return ProviderContainer(
        overrides: [
          localKeyValueStoreProvider.overrideWithValue(localStore),
          secureKeyValueStoreProvider.overrideWithValue(secureStore),
          featureFlagDefinitionsProvider.overrideWithValue(
            SettingsModuleManifest.buildDescriptor().featureFlags,
          ),
          serverCredentialsVaultServiceProvider.overrideWithValue(vaultService),
          jellyfinConnectionServiceProvider.overrideWithValue(
            connectionService,
          ),
          wireguardTunnelServiceProvider.overrideWithValue(
            tunnelService ?? FakeWireguardTunnelService(),
          ),
          if (startupSnapshot != null)
            startupPreferencesSnapshotProvider.overrideWithValue(
              startupSnapshot,
            ),
          if (notifierBuilder != null)
            jellyfinQuickConnectProvider.overrideWith(notifierBuilder),
        ],
      );
    }

    Future<void> waitUntil(
      bool Function() predicate, {
      Duration timeout = const Duration(seconds: 2),
    }) async {
      final Stopwatch stopwatch = Stopwatch()..start();
      while (!predicate()) {
        if (stopwatch.elapsed >= timeout) {
          throw TimeoutException('Condition not met within $timeout');
        }
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    }

    // Context: Quick Connect initiates cleanly, encounters a transient offline timeout on Poll 1, sees pending on Poll 2, and receives approval on Poll 3.
    // Expected result: Tolerates the transient poll error, exchanges the secret for passwordless vault credentials, connects Jellyfin, and immediately wipes the ephemeral secret from memory.
    test(
      'startQuickConnect_approvedAfterTransientPollTimeout_persistsVaultCredentialsAndWipesSecret',
      () async {
        const String rawSecret = 'qc-transient-secret-001';
        int pollAttempt = 0;
        final FakeJellyfinConnectionService
        connectionService = FakeJellyfinConnectionService(
          initiateQuickConnectHandler: (_) async {
            return const ObjectResult<JellyfinQuickConnectInitiation>.success(
              actionType: ResultActionType.authenticate,
              data: JellyfinQuickConnectInitiation(
                code: '482915',
                secret: rawSecret,
                isAuthenticated: false,
                serverInfo: JellyfinPublicSystemInfo(
                  serverId: 'jf-server-1',
                  serverName: 'Living Room Jellyfin',
                  version: '10.10.3',
                  productName: 'Jellyfin Server',
                  isStartupWizardCompleted: true,
                ),
              ),
            );
          },
          pollQuickConnectHandler:
              (PollJellyfinQuickConnectRequest pollRequest) async {
                pollAttempt++;
                if (pollAttempt == 1) {
                  return const ObjectResult<
                    JellyfinQuickConnectPollState
                  >.failure(
                    actionType: ResultActionType.fetch,
                    status: ResultStatus.offline,
                    error: OpenfinError(
                      code: OpenfinErrorCodes.jellyfinServerUnreachable,
                      localizationKey: OpenfinErrorLocalizationKeys
                          .jellyfinServerUnreachable,
                      technicalMessage: 'Transient poll timeout',
                    ),
                  );
                }
                if (pollAttempt == 2) {
                  return ObjectResult<JellyfinQuickConnectPollState>.success(
                    actionType: pollRequest.actionType,
                    data: JellyfinQuickConnectPollState(
                      code: '482915',
                      secret: pollRequest.secret,
                      isAuthenticated: false,
                    ),
                  );
                }
                return ObjectResult<JellyfinQuickConnectPollState>.success(
                  actionType: pollRequest.actionType,
                  data: JellyfinQuickConnectPollState(
                    code: '482915',
                    secret: pollRequest.secret,
                    isAuthenticated: true,
                  ),
                );
              },
        );
        final EncryptedServerCredentialsVaultService vaultService =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: InMemorySecureKeyValueStore(),
            );
        final FakeWireguardTunnelService tunnelService =
            FakeWireguardTunnelService();
        addTearDown(tunnelService.dispose);

        final ProviderContainer container = createContainer(
          connectionService: connectionService,
          vaultService: vaultService,
          tunnelService: tunnelService,
          notifierBuilder: () => JellyfinQuickConnectNotifier(
            pollInterval: const Duration(milliseconds: 15),
            sessionTtl: const Duration(seconds: 30),
            countdownTickInterval: const Duration(seconds: 5),
          ),
        );
        addTearDown(container.dispose);

        bool sawRetryingState = false;
        final ProviderSubscription<JellyfinQuickConnectViewState>
        stateSubscription = container.listen(jellyfinQuickConnectProvider, (
          JellyfinQuickConnectViewState? previousState,
          JellyfinQuickConnectViewState nextState,
        ) {
          if (nextState.isTransientPollRetrying) {
            sawRetryingState = true;
          }
        });
        addTearDown(stateSubscription.close);

        final JellyfinQuickConnectNotifier notifier = container.read(
          jellyfinQuickConnectProvider.notifier,
        );
        await notifier.startQuickConnect(
          rawWebServerUrl: 'jellyfin.example.com',
        );

        expect(
          container.read(jellyfinQuickConnectProvider).formattedCode,
          '482 915',
        );
        expect(notifier.hasActiveSecretInMemory, isTrue);

        await waitUntil(
          () =>
              container.read(jellyfinQuickConnectProvider).phase ==
              JellyfinQuickConnectPhase.succeeded,
        );

        expect(sawRetryingState, isTrue);
        expect(pollAttempt, 3);
        expect(connectionService.authenticateWithQuickConnectCalls.length, 1);
        expect(notifier.hasActiveSecretInMemory, isFalse);

        final JellyfinConnectionViewState jellyfinState = container.read(
          jellyfinConnectionProvider,
        );
        expect(jellyfinState.status, JellyfinConnectionStatus.connected);
        expect(
          jellyfinState.credentials?.serverUrl,
          'https://jellyfin.example.com',
        );

        final JellyfinSessionCredentials? persisted =
            (await vaultService.getJellyfinCredentials(
              const GetJellyfinCredentialsRequest(),
            )).data;
        expect(persisted, isNotNull);
        expect(persisted?.serverUrl, 'https://jellyfin.example.com');
        expect(persisted?.accessToken, 'jf-qc-fake-access-token');
      },
    );

    // Context: Active transport mode is VPN while the WireGuard tunnel is disconnected / unconfigured.
    // Expected result: Fail-closed VPN gate blocks initiation with isVpnNotConnected=true, issues zero Jellyfin HTTP calls, and holds no secret in memory.
    test(
      'startQuickConnect_vpnDisconnected_blocksOutboundTrafficFailClosed',
      () async {
        final FakeJellyfinConnectionService connectionService =
            FakeJellyfinConnectionService();
        final EncryptedServerCredentialsVaultService vaultService =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: InMemorySecureKeyValueStore(),
            );
        final FakeWireguardTunnelService tunnelService =
            FakeWireguardTunnelService();
        addTearDown(tunnelService.dispose);

        final ProviderContainer container = createContainer(
          connectionService: connectionService,
          vaultService: vaultService,
          tunnelService: tunnelService,
          startupSnapshot: StartupPreferencesSnapshot(
            themePreferences: OpenfinThemePreferences.defaultPreferences,
            languagePreference: OpenfinLanguagePreference.system,
            featureFlags: const <FeatureFlagState>[],
            networkTransportMode: NetworkTransportMode.vpn,
          ),
        );
        addTearDown(container.dispose);

        final JellyfinQuickConnectNotifier notifier = container.read(
          jellyfinQuickConnectProvider.notifier,
        );
        await notifier.startQuickConnect(
          rawWebServerUrl: 'https://jellyfin.example.com',
        );

        final JellyfinQuickConnectViewState viewState = container.read(
          jellyfinQuickConnectProvider,
        );
        expect(viewState.phase, JellyfinQuickConnectPhase.error);
        expect(viewState.isVpnNotConnected, isTrue);
        expect(
          viewState.lastError?.code,
          OpenfinErrorCodes.wireguardProfileNotConfigured,
        );
        expect(connectionService.initiateQuickConnectCalls, isEmpty);
        expect(notifier.hasActiveSecretInMemory, isFalse);
      },
    );

    // Context: Jellyfin server reports QuickConnect/Enabled=false during initiation.
    // Expected result: Transitions cleanly to JellyfinQuickConnectPhase.disabledOnServer with jellyfinQuickConnectDisabled error and zero secret retained.
    test(
      'startQuickConnect_disabledOnServer_transitionsToDisabledOnServer',
      () async {
        final FakeJellyfinConnectionService
        connectionService = FakeJellyfinConnectionService(
          initiateQuickConnectHandler: (_) async {
            return const ObjectResult<JellyfinQuickConnectInitiation>.failure(
              actionType: ResultActionType.authenticate,
              error: OpenfinError(
                code: OpenfinErrorCodes.jellyfinQuickConnectDisabled,
                localizationKey:
                    OpenfinErrorLocalizationKeys.jellyfinQuickConnectDisabled,
                technicalMessage: 'Quick Connect disabled on server.',
              ),
            );
          },
        );
        final EncryptedServerCredentialsVaultService vaultService =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: InMemorySecureKeyValueStore(),
            );
        final FakeWireguardTunnelService tunnelService =
            FakeWireguardTunnelService();
        addTearDown(tunnelService.dispose);

        final ProviderContainer container = createContainer(
          connectionService: connectionService,
          vaultService: vaultService,
          tunnelService: tunnelService,
        );
        addTearDown(container.dispose);

        final JellyfinQuickConnectNotifier notifier = container.read(
          jellyfinQuickConnectProvider.notifier,
        );
        await notifier.startQuickConnect(
          rawWebServerUrl: 'https://jellyfin.example.com',
        );

        final JellyfinQuickConnectViewState viewState = container.read(
          jellyfinQuickConnectProvider,
        );
        expect(viewState.phase, JellyfinQuickConnectPhase.disabledOnServer);
        expect(
          viewState.lastError?.code,
          OpenfinErrorCodes.jellyfinQuickConnectDisabled,
        );
        expect(connectionService.pollQuickConnectCalls, isEmpty);
        expect(notifier.hasActiveSecretInMemory, isFalse);
      },
    );

    // Context: Active Quick Connect session is cancelled by the user, and a second session is terminated live when capability.jellyfin.quick_connect is toggled OFF.
    // Expected result: Both paths immediately stop polling timers, wipe the in-memory secret, and reset phase to idle.
    test(
      'cancelSession_orFlagDisabledLive_stopsPollingAndWipesSecret',
      () async {
        final FakeJellyfinConnectionService connectionService =
            FakeJellyfinConnectionService();
        final EncryptedServerCredentialsVaultService vaultService =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: InMemorySecureKeyValueStore(),
            );
        final FakeWireguardTunnelService tunnelService =
            FakeWireguardTunnelService();
        addTearDown(tunnelService.dispose);

        final ProviderContainer container = createContainer(
          connectionService: connectionService,
          vaultService: vaultService,
          tunnelService: tunnelService,
          notifierBuilder: () => JellyfinQuickConnectNotifier(
            pollInterval: const Duration(milliseconds: 25),
            sessionTtl: const Duration(seconds: 30),
            countdownTickInterval: const Duration(seconds: 5),
          ),
        );
        addTearDown(container.dispose);

        // Keep feature flags hydrated before starting.
        await container.read(featureFlagsProvider.notifier).loadFlags();

        final JellyfinQuickConnectNotifier notifier = container.read(
          jellyfinQuickConnectProvider.notifier,
        );
        await notifier.startQuickConnect(
          rawWebServerUrl: 'https://jellyfin.example.com',
        );
        expect(
          container.read(jellyfinQuickConnectProvider).phase,
          JellyfinQuickConnectPhase.waitingForApproval,
        );
        expect(notifier.hasActiveSecretInMemory, isTrue);

        // Manual cancellation wipes secret and stops polling.
        notifier.cancelSession();
        expect(
          container.read(jellyfinQuickConnectProvider).phase,
          JellyfinQuickConnectPhase.idle,
        );
        expect(notifier.hasActiveSecretInMemory, isFalse);

        // Start a second session, then toggle the capability flag OFF live.
        await notifier.startQuickConnect(
          rawWebServerUrl: 'https://jellyfin.example.com',
        );
        expect(
          container.read(jellyfinQuickConnectProvider).phase,
          JellyfinQuickConnectPhase.waitingForApproval,
        );
        expect(notifier.hasActiveSecretInMemory, isTrue);

        await container
            .read(featureFlagsProvider.notifier)
            .setFlag(
              flagId: FeatureFlagIds.capabilityJellyfinQuickConnect,
              isEnabled: false,
            );

        expect(
          container.read(jellyfinQuickConnectProvider).phase,
          JellyfinQuickConnectPhase.idle,
        );
        expect(notifier.hasActiveSecretInMemory, isFalse);

        final int pollsAtKill = connectionService.pollQuickConnectCalls.length;
        await Future<void>.delayed(const Duration(milliseconds: 70));
        expect(connectionService.pollQuickConnectCalls.length, pollsAtKill);
      },
    );

    // Context: Quick Connect session waits without approval until the countdown timer reaches zero.
    // Expected result: Transitions cleanly to JellyfinQuickConnectPhase.expired with remainingSeconds=0, jellyfinQuickConnectExpired error, and wiped memory secret.
    test(
      'countdownExpiry_reachesZero_transitionsToExpiredAndWipesSecret',
      () async {
        final FakeJellyfinConnectionService connectionService =
            FakeJellyfinConnectionService();
        final EncryptedServerCredentialsVaultService vaultService =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: InMemorySecureKeyValueStore(),
            );
        final FakeWireguardTunnelService tunnelService =
            FakeWireguardTunnelService();
        addTearDown(tunnelService.dispose);

        final ProviderContainer container = createContainer(
          connectionService: connectionService,
          vaultService: vaultService,
          tunnelService: tunnelService,
          notifierBuilder: () => JellyfinQuickConnectNotifier(
            pollInterval: const Duration(seconds: 10),
            sessionTtl: const Duration(seconds: 2),
            countdownTickInterval: const Duration(milliseconds: 15),
          ),
        );
        addTearDown(container.dispose);

        final JellyfinQuickConnectNotifier notifier = container.read(
          jellyfinQuickConnectProvider.notifier,
        );
        await notifier.startQuickConnect(
          rawWebServerUrl: 'https://jellyfin.example.com',
        );
        expect(notifier.hasActiveSecretInMemory, isTrue);

        await waitUntil(
          () =>
              container.read(jellyfinQuickConnectProvider).phase ==
              JellyfinQuickConnectPhase.expired,
        );

        final JellyfinQuickConnectViewState expiredState = container.read(
          jellyfinQuickConnectProvider,
        );
        expect(expiredState.remainingSeconds, 0);
        expect(
          expiredState.lastError?.code,
          OpenfinErrorCodes.jellyfinQuickConnectExpired,
        );
        expect(notifier.hasActiveSecretInMemory, isFalse);
      },
    );
  });
}

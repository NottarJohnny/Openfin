import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:feature_settings/feature_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../../support/fake_companion_onboarding_server_service.dart';
import '../../../support/fake_jellyfin_connection_service.dart';
import '../../../support/fake_network_connectivity_observer.dart';
import '../../../support/fake_seerr_connection_service.dart';
import '../../../support/fake_wireguard_tunnel_service.dart';

void main() {
  group('CompanionOnboardingNotifierTest', () {
    final String validPrivateKey = base64Encode(
      Uint8List.fromList(List<int>.generate(32, (int index) => index + 1)),
    );
    final String validPeerPublicKey = base64Encode(
      Uint8List.fromList(List<int>.generate(32, (int index) => 220 - index)),
    );

    String buildSampleWireguardConfig() {
      return '''
[Interface]
PrivateKey = $validPrivateKey
Address = 10.8.0.2/32
DNS = 10.8.0.1

[Peer]
PublicKey = $validPeerPublicKey
Endpoint = vpn.example.com:51820
AllowedIPs = 10.8.0.0/24
PersistentKeepalive = 25
''';
    }

    ProviderContainer createContainer({
      required FakeCompanionOnboardingServerService serverService,
      required FakeWireguardTunnelService tunnelService,
      required FakeJellyfinConnectionService jellyfinService,
      required FakeSeerrConnectionService seerrService,
      required EncryptedServerCredentialsVaultService credentialsVault,
      required EncryptedWireguardProfileVaultService wireguardVault,
      FakeNetworkConnectivityObserver? connectivityObserver,
      OpenfinAppPlatform activePlatform = OpenfinAppPlatform.tv,
    }) {
      final InMemoryKeyValueStore localStore = InMemoryKeyValueStore();
      final InMemorySecureKeyValueStore secureStore =
          InMemorySecureKeyValueStore();
      return ProviderContainer(
        overrides: [
          openfinAppPlatformProvider.overrideWithValue(activePlatform),
          localKeyValueStoreProvider.overrideWithValue(localStore),
          secureKeyValueStoreProvider.overrideWithValue(secureStore),
          featureFlagDefinitionsProvider.overrideWithValue(
            SettingsModuleManifest.buildDescriptor().featureFlags,
          ),
          networkTransportPreferencesServiceProvider.overrideWithValue(
            PersistentNetworkTransportPreferencesService(
              keyValueStore: localStore,
              secureKeyValueStore: secureStore,
            ),
          ),
          wireguardProfileVaultServiceProvider.overrideWithValue(
            wireguardVault,
          ),
          wireguardTunnelServiceProvider.overrideWithValue(tunnelService),
          serverCredentialsVaultServiceProvider.overrideWithValue(
            credentialsVault,
          ),
          jellyfinConnectionServiceProvider.overrideWithValue(jellyfinService),
          seerrConnectionServiceProvider.overrideWithValue(seerrService),
          companionOnboardingServerServiceProvider.overrideWithValue(
            serverService,
          ),
          networkConnectivityObserverProvider.overrideWithValue(
            connectivityObserver ?? FakeNetworkConnectivityObserver(),
          ),
          companionOnboardingProvider.overrideWith(
            () => CompanionOnboardingNotifier(
              countdownTickInterval: const Duration(seconds: 5),
            ),
          ),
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

    // Context: Phone submits WireGuard .conf + Jellyfin Web/VPN URLs & credentials + Seerr Web/VPN URLs & credentials.
    // Expected result: Encrypts WireGuard into vault, switches to VPN and connects handshake, authenticates Jellyfin & Seerr over the verified loopback bridge, persists canonical logical URLs, and publishes live + completed step snapshots.
    test(
      'applySubmission_wireguardJellyfinSeerr_savesConnectsAndReportsLiveSteps',
      () async {
        final InMemorySecureKeyValueStore sharedSecureStore =
            InMemorySecureKeyValueStore();
        final EncryptedServerCredentialsVaultService credentialsVault =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: sharedSecureStore,
            );
        final EncryptedWireguardProfileVaultService wireguardVault =
            EncryptedWireguardProfileVaultService(
              secureKeyValueStore: sharedSecureStore,
            );
        final FakeCompanionOnboardingServerService serverService =
            FakeCompanionOnboardingServerService();
        final FakeWireguardTunnelService tunnelService =
            FakeWireguardTunnelService();
        final FakeJellyfinConnectionService jellyfinService =
            FakeJellyfinConnectionService();
        final FakeSeerrConnectionService seerrService =
            FakeSeerrConnectionService();
        final FakeNetworkConnectivityObserver connectivityObserver =
            FakeNetworkConnectivityObserver();
        addTearDown(() async {
          await serverService.dispose();
          await tunnelService.dispose();
          await connectivityObserver.disposeObserver();
        });

        final ProviderContainer container = createContainer(
          serverService: serverService,
          tunnelService: tunnelService,
          jellyfinService: jellyfinService,
          seerrService: seerrService,
          credentialsVault: credentialsVault,
          wireguardVault: wireguardVault,
          connectivityObserver: connectivityObserver,
        );
        addTearDown(container.dispose);

        await container.read(featureFlagsProvider.notifier).loadFlags();
        final CompanionOnboardingNotifier notifier = container.read(
          companionOnboardingProvider.notifier,
        );
        await notifier.startSession();
        final String sessionId = container
            .read(companionOnboardingProvider)
            .session!
            .sessionId;

        serverService.emitEvent(
          CompanionPayloadSubmittedEvent(
            sessionId: sessionId,
            payload: CompanionSubmittedPayload(
              wireguard: CompanionWireguardSubmission(
                rawConfigText: buildSampleWireguardConfig(),
                profileName: 'Living Room VPN',
              ),
              jellyfin: const CompanionJellyfinSubmission(
                webServerUrl: 'https://jellyfin.example.com',
                vpnServerUrl: 'http://10.8.0.1:8096/jellyfin',
                username: 'alice',
                password: 'jf-password',
              ),
              seerr: const CompanionSeerrSubmission(
                webServerUrl: 'https://seerr.example.com',
                vpnServerUrl: 'http://10.8.0.1:5055',
                authMode: SeerrAuthMode.local,
                identifier: 'alice@example.com',
                password: 'sr-password',
              ),
            ),
          ),
        );

        await waitUntil(
          () =>
              container.read(companionOnboardingProvider).phase ==
              CompanionOnboardingPhase.completed,
        );

        final CompanionOnboardingViewState finalState = container.read(
          companionOnboardingProvider,
        );
        expect(finalState.hasPartialFailures, isFalse);
        expect(finalState.hasStagedJellyfinForQuickConnect, isFalse);
        expect(finalState.steps.length, 3);
        expect(
          finalState.steps.every(
            (CompanionApplyStepSnapshot step) =>
                step.status == CompanionApplyStepStatus.succeeded,
          ),
          isTrue,
        );

        // WireGuard persisted & connected in VPN mode.
        final NetworkTransportViewState transportState = container.read(
          networkTransportProvider,
        );
        expect(transportState.effectiveMode, NetworkTransportMode.vpn);
        expect(transportState.isTunnelConnected, isTrue);
        expect(
          (await wireguardVault.getProfile(
            const GetWireguardProfileRequest(),
          )).data?.profileName,
          'Living Room VPN',
        );

        // Jellyfin & Seerr authenticated over loopback bridge and saved logical URLs.
        expect(jellyfinService.authenticateCalls.length, 1);
        expect(
          jellyfinService.authenticateCalls.single.rawServerUrl,
          startsWith(FakeWireguardTunnelService.sampleLoopbackBridgeBaseUrl),
        );
        expect(seerrService.authenticateCalls.length, 1);
        expect(
          seerrService.authenticateCalls.single.rawServerUrl,
          startsWith(FakeWireguardTunnelService.sampleLoopbackBridgeBaseUrl),
        );
        final JellyfinSessionCredentials? savedJellyfin =
            (await credentialsVault.getJellyfinCredentials(
              const GetJellyfinCredentialsRequest(),
            )).data;
        expect(savedJellyfin?.serverUrl, 'https://jellyfin.example.com');
        expect(savedJellyfin?.vpnServerUrl, 'http://10.8.0.1:8096/jellyfin');

        // Live progress pushed to companion server ending in completed phase.
        expect(serverService.progressUpdates, isNotEmpty);
        expect(
          serverService.progressUpdates.last.progressSnapshot.phase,
          CompanionApplyPhase.completed,
        );
      },
    );

    // Context: Phone submits Jellyfin Web URL only without username/password while TV is unconfigured.
    // Expected result: Stages endpoints strictly in memory without writing any fake vault token, reports stagedAwaitingSignIn, and enables hasStagedJellyfinForQuickConnect handoff.
    test(
      'applySubmission_jellyfinUrlOnly_stagesUrlWithoutFakeTokenAndEnablesQuickConnectHandoff',
      () async {
        final InMemorySecureKeyValueStore sharedSecureStore =
            InMemorySecureKeyValueStore();
        final EncryptedServerCredentialsVaultService credentialsVault =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: sharedSecureStore,
            );
        final EncryptedWireguardProfileVaultService wireguardVault =
            EncryptedWireguardProfileVaultService(
              secureKeyValueStore: sharedSecureStore,
            );
        final FakeCompanionOnboardingServerService serverService =
            FakeCompanionOnboardingServerService();
        final FakeWireguardTunnelService tunnelService =
            FakeWireguardTunnelService();
        final FakeJellyfinConnectionService jellyfinService =
            FakeJellyfinConnectionService();
        final FakeSeerrConnectionService seerrService =
            FakeSeerrConnectionService();
        addTearDown(() async {
          await serverService.dispose();
          await tunnelService.dispose();
        });

        final ProviderContainer container = createContainer(
          serverService: serverService,
          tunnelService: tunnelService,
          jellyfinService: jellyfinService,
          seerrService: seerrService,
          credentialsVault: credentialsVault,
          wireguardVault: wireguardVault,
        );
        addTearDown(container.dispose);

        await container.read(featureFlagsProvider.notifier).loadFlags();
        final CompanionOnboardingNotifier notifier = container.read(
          companionOnboardingProvider.notifier,
        );
        await notifier.startSession();
        final String sessionId = container
            .read(companionOnboardingProvider)
            .session!
            .sessionId;

        serverService.emitEvent(
          CompanionPayloadSubmittedEvent(
            sessionId: sessionId,
            payload: const CompanionSubmittedPayload(
              jellyfin: CompanionJellyfinSubmission(
                webServerUrl: 'https://jellyfin.example.com/media',
                useSameUrlForVpn: true,
              ),
            ),
          ),
        );

        await waitUntil(
          () =>
              container.read(companionOnboardingProvider).phase ==
              CompanionOnboardingPhase.completed,
        );

        final CompanionOnboardingViewState onboardingState = container.read(
          companionOnboardingProvider,
        );
        expect(onboardingState.hasStagedJellyfinForQuickConnect, isTrue);
        expect(
          onboardingState.steps.single.stepId,
          CompanionApplyStepId.jellyfin,
        );
        expect(
          onboardingState.steps.single.status,
          CompanionApplyStepStatus.stagedAwaitingSignIn,
        );
        expect(
          onboardingState.steps.single.messageKey,
          'companionOnboardingStepStagedQuickConnect',
        );

        final JellyfinConnectionViewState jellyfinState = container.read(
          jellyfinConnectionProvider,
        );
        expect(jellyfinState.credentials, isNull);
        expect(
          jellyfinState.stagedEndpoints?.webServerUrl,
          'https://jellyfin.example.com/media',
        );
        expect(jellyfinService.authenticateCalls, isEmpty);
        expect(
          (await credentialsVault.getJellyfinCredentials(
            const GetJellyfinCredentialsRequest(),
          )).data,
          isNull,
        );
      },
    );

    // Context: Phone submits WireGuard .conf + Jellyfin + Seerr, but the WireGuard Noise_IKpsk2 handshake times out.
    // Expected result: Marks WireGuard failed, enforces fail-closed VPN gating skipping Jellyfin & Seerr with zero public-network auth calls, while staging both validated URLs cleanly in memory.
    test(
      'applySubmission_wireguardHandshakeFailed_skipsJellyfinSeerrFailClosedAndStagesUrls',
      () async {
        final InMemorySecureKeyValueStore sharedSecureStore =
            InMemorySecureKeyValueStore();
        final EncryptedServerCredentialsVaultService credentialsVault =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: sharedSecureStore,
            );
        final EncryptedWireguardProfileVaultService wireguardVault =
            EncryptedWireguardProfileVaultService(
              secureKeyValueStore: sharedSecureStore,
            );
        final FakeCompanionOnboardingServerService serverService =
            FakeCompanionOnboardingServerService();
        final FakeWireguardTunnelService tunnelService =
            FakeWireguardTunnelService(shouldFailHandshake: true);
        final FakeJellyfinConnectionService jellyfinService =
            FakeJellyfinConnectionService();
        final FakeSeerrConnectionService seerrService =
            FakeSeerrConnectionService();
        addTearDown(() async {
          await serverService.dispose();
          await tunnelService.dispose();
        });

        final ProviderContainer container = createContainer(
          serverService: serverService,
          tunnelService: tunnelService,
          jellyfinService: jellyfinService,
          seerrService: seerrService,
          credentialsVault: credentialsVault,
          wireguardVault: wireguardVault,
        );
        addTearDown(container.dispose);

        await container.read(featureFlagsProvider.notifier).loadFlags();
        final CompanionOnboardingNotifier notifier = container.read(
          companionOnboardingProvider.notifier,
        );
        await notifier.startSession();
        final String sessionId = container
            .read(companionOnboardingProvider)
            .session!
            .sessionId;

        serverService.emitEvent(
          CompanionPayloadSubmittedEvent(
            sessionId: sessionId,
            payload: CompanionSubmittedPayload(
              wireguard: CompanionWireguardSubmission(
                rawConfigText: buildSampleWireguardConfig(),
                profileName: 'Unreachable VPN',
              ),
              jellyfin: const CompanionJellyfinSubmission(
                webServerUrl: 'https://jellyfin.example.com',
                vpnServerUrl: 'http://10.8.0.1:8096',
                username: 'alice',
                password: 'jf-password',
              ),
              seerr: const CompanionSeerrSubmission(
                webServerUrl: 'https://seerr.example.com',
                vpnServerUrl: 'http://10.8.0.1:5055',
                authMode: SeerrAuthMode.local,
                identifier: 'alice@example.com',
                password: 'sr-password',
              ),
            ),
          ),
        );

        await waitUntil(
          () =>
              container.read(companionOnboardingProvider).phase ==
              CompanionOnboardingPhase.completed,
        );

        final CompanionOnboardingViewState onboardingState = container.read(
          companionOnboardingProvider,
        );
        expect(onboardingState.hasPartialFailures, isTrue);
        final CompanionApplyStepSnapshot wireguardStep = onboardingState.steps
            .firstWhere(
              (CompanionApplyStepSnapshot step) =>
                  step.stepId == CompanionApplyStepId.wireguard,
            );
        final CompanionApplyStepSnapshot jellyfinStep = onboardingState.steps
            .firstWhere(
              (CompanionApplyStepSnapshot step) =>
                  step.stepId == CompanionApplyStepId.jellyfin,
            );
        final CompanionApplyStepSnapshot seerrStep = onboardingState.steps
            .firstWhere(
              (CompanionApplyStepSnapshot step) =>
                  step.stepId == CompanionApplyStepId.seerr,
            );

        expect(wireguardStep.status, CompanionApplyStepStatus.failed);
        expect(
          wireguardStep.errorLocalizationKey,
          OpenfinErrorLocalizationKeys.wireguardHandshakeTimeout,
        );
        expect(jellyfinStep.status, CompanionApplyStepStatus.skipped);
        expect(jellyfinStep.messageKey, 'companionOnboardingStepSkippedVpn');
        expect(seerrStep.status, CompanionApplyStepStatus.skipped);
        expect(seerrStep.messageKey, 'companionOnboardingStepSkippedVpn');

        // Fail-closed: zero network auth traffic leaked over public network.
        expect(jellyfinService.authenticateCalls, isEmpty);
        expect(seerrService.authenticateCalls, isEmpty);

        // Both URLs staged in memory so user never re-types them on TV.
        expect(
          container
              .read(jellyfinConnectionProvider)
              .stagedEndpoints
              ?.vpnServerUrl,
          'http://10.8.0.1:8096',
        );
        expect(
          container.read(seerrConnectionProvider).stagedEndpoints?.vpnServerUrl,
          'http://10.8.0.1:5055',
        );
      },
    );

    // Context: Phone submits a VPN-only Jellyfin URL without a WireGuard .conf while no WireGuard profile is stored on TV.
    // Expected result: WireGuard step fails with wireguardProfileNotConfigured, Jellyfin auth is skipped fail-closed with zero network calls, and the VPN URL remains staged.
    test(
      'applySubmission_vpnOnlyUrlWithoutProfile_failsWireguardAndSkipsAuth',
      () async {
        final InMemorySecureKeyValueStore sharedSecureStore =
            InMemorySecureKeyValueStore();
        final EncryptedServerCredentialsVaultService credentialsVault =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: sharedSecureStore,
            );
        final EncryptedWireguardProfileVaultService wireguardVault =
            EncryptedWireguardProfileVaultService(
              secureKeyValueStore: sharedSecureStore,
            );
        final FakeCompanionOnboardingServerService serverService =
            FakeCompanionOnboardingServerService();
        final FakeWireguardTunnelService tunnelService =
            FakeWireguardTunnelService();
        final FakeJellyfinConnectionService jellyfinService =
            FakeJellyfinConnectionService();
        final FakeSeerrConnectionService seerrService =
            FakeSeerrConnectionService();
        addTearDown(() async {
          await serverService.dispose();
          await tunnelService.dispose();
        });

        final ProviderContainer container = createContainer(
          serverService: serverService,
          tunnelService: tunnelService,
          jellyfinService: jellyfinService,
          seerrService: seerrService,
          credentialsVault: credentialsVault,
          wireguardVault: wireguardVault,
        );
        addTearDown(container.dispose);

        await container.read(featureFlagsProvider.notifier).loadFlags();
        final CompanionOnboardingNotifier notifier = container.read(
          companionOnboardingProvider.notifier,
        );
        await notifier.startSession();
        final String sessionId = container
            .read(companionOnboardingProvider)
            .session!
            .sessionId;

        serverService.emitEvent(
          CompanionPayloadSubmittedEvent(
            sessionId: sessionId,
            payload: const CompanionSubmittedPayload(
              jellyfin: CompanionJellyfinSubmission(
                vpnServerUrl: 'http://10.8.0.1:8096',
                username: 'alice',
                password: 'jf-password',
              ),
            ),
          ),
        );

        await waitUntil(
          () =>
              container.read(companionOnboardingProvider).phase ==
              CompanionOnboardingPhase.completed,
        );

        final CompanionOnboardingViewState onboardingState = container.read(
          companionOnboardingProvider,
        );
        final CompanionApplyStepSnapshot wireguardStep = onboardingState.steps
            .firstWhere(
              (CompanionApplyStepSnapshot step) =>
                  step.stepId == CompanionApplyStepId.wireguard,
            );
        final CompanionApplyStepSnapshot jellyfinStep = onboardingState.steps
            .firstWhere(
              (CompanionApplyStepSnapshot step) =>
                  step.stepId == CompanionApplyStepId.jellyfin,
            );

        expect(wireguardStep.status, CompanionApplyStepStatus.failed);
        expect(
          wireguardStep.errorLocalizationKey,
          OpenfinErrorLocalizationKeys.wireguardProfileNotConfigured,
        );
        expect(jellyfinStep.status, CompanionApplyStepStatus.skipped);
        expect(jellyfinService.authenticateCalls, isEmpty);
        expect(
          container
              .read(jellyfinConnectionProvider)
              .stagedEndpoints
              ?.vpnServerUrl,
          'http://10.8.0.1:8096',
        );
      },
    );

    // Context: While pairing is actively waiting, first a LAN connectivity change occurs, and in a second session capability.onboarding.phone_companion is toggled OFF live.
    // Expected result: Network change immediately tears down the listener with reason network_changed and transitions to networkChanged; live flag toggle OFF immediately stops the listener with reason feature_flag_disabled and resets to idle.
    test(
      'featureFlagToggledOffLive_orNetworkChanged_immediatelyStopsServerAndRevokesToken',
      () async {
        final InMemorySecureKeyValueStore sharedSecureStore =
            InMemorySecureKeyValueStore();
        final EncryptedServerCredentialsVaultService credentialsVault =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: sharedSecureStore,
            );
        final EncryptedWireguardProfileVaultService wireguardVault =
            EncryptedWireguardProfileVaultService(
              secureKeyValueStore: sharedSecureStore,
            );
        final FakeCompanionOnboardingServerService serverService =
            FakeCompanionOnboardingServerService();
        final FakeWireguardTunnelService tunnelService =
            FakeWireguardTunnelService();
        final FakeJellyfinConnectionService jellyfinService =
            FakeJellyfinConnectionService();
        final FakeSeerrConnectionService seerrService =
            FakeSeerrConnectionService();
        final FakeNetworkConnectivityObserver connectivityObserver =
            FakeNetworkConnectivityObserver();
        addTearDown(() async {
          await serverService.dispose();
          await tunnelService.dispose();
          await connectivityObserver.disposeObserver();
        });

        final ProviderContainer container = createContainer(
          serverService: serverService,
          tunnelService: tunnelService,
          jellyfinService: jellyfinService,
          seerrService: seerrService,
          credentialsVault: credentialsVault,
          wireguardVault: wireguardVault,
          connectivityObserver: connectivityObserver,
        );
        addTearDown(container.dispose);

        await container.read(featureFlagsProvider.notifier).loadFlags();
        final CompanionOnboardingNotifier notifier = container.read(
          companionOnboardingProvider.notifier,
        );
        await notifier.startSession();
        expect(
          container.read(companionOnboardingProvider).phase,
          CompanionOnboardingPhase.waitingForPhone,
        );
        expect(serverService.activeSession, isNotNull);

        // 1. Mid-pairing LAN network change tears down stale socket immediately.
        connectivityObserver.emit(NetworkConnectivityEvent.networkChanged);
        await waitUntil(
          () =>
              container.read(companionOnboardingProvider).phase ==
              CompanionOnboardingPhase.networkChanged,
        );
        expect(serverService.activeSession, isNull);
        expect(serverService.stopRequests.last.reason, 'network_changed');

        // 2. Restart session, then toggle capability.onboarding.phone_companion OFF live.
        await notifier.startSession();
        expect(
          container.read(companionOnboardingProvider).phase,
          CompanionOnboardingPhase.waitingForPhone,
        );
        expect(serverService.activeSession, isNotNull);

        await container
            .read(featureFlagsProvider.notifier)
            .setFlag(
              flagId: FeatureFlagIds.capabilityOnboardingPhoneCompanion,
              isEnabled: false,
            );
        await waitUntil(() => serverService.activeSession == null);

        expect(
          container.read(companionOnboardingProvider).phase,
          CompanionOnboardingPhase.idle,
        );
        expect(serverService.stopRequests.last.reason, 'feature_flag_disabled');
      },
    );

    // Context: Phone submits Web-only Jellyfin and Seerr credentials with useSameUrlForVpn=false and blank/null vpnServerUrl (regression test for Issue #62 Blocking Issue #1).
    // Expected result: Both Jellyfin and Seerr sign in cleanly with zero OPENFIN_MISSING_VPN_MODE_SERVER_URL failures, normalizing useSameUrlForVpn to true.
    test(
      'applySubmission_webOnlyCredentialsWithUseSameUrlFalseAndBlankVpn_succeedsWithoutMissingVpnUrlError',
      () async {
        final InMemorySecureKeyValueStore sharedSecureStore =
            InMemorySecureKeyValueStore();
        final EncryptedServerCredentialsVaultService credentialsVault =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: sharedSecureStore,
            );
        final EncryptedWireguardProfileVaultService wireguardVault =
            EncryptedWireguardProfileVaultService(
              secureKeyValueStore: sharedSecureStore,
            );
        final FakeCompanionOnboardingServerService serverService =
            FakeCompanionOnboardingServerService();
        final FakeWireguardTunnelService tunnelService =
            FakeWireguardTunnelService();
        final FakeJellyfinConnectionService jellyfinService =
            FakeJellyfinConnectionService();
        final FakeSeerrConnectionService seerrService =
            FakeSeerrConnectionService();
        addTearDown(() async {
          await serverService.dispose();
          await tunnelService.dispose();
        });

        final ProviderContainer container = createContainer(
          serverService: serverService,
          tunnelService: tunnelService,
          jellyfinService: jellyfinService,
          seerrService: seerrService,
          credentialsVault: credentialsVault,
          wireguardVault: wireguardVault,
        );
        addTearDown(container.dispose);

        await container.read(featureFlagsProvider.notifier).loadFlags();
        final CompanionOnboardingNotifier notifier = container.read(
          companionOnboardingProvider.notifier,
        );
        await notifier.startSession();
        final String sessionId = container
            .read(companionOnboardingProvider)
            .session!
            .sessionId;

        const CompanionJellyfinSubmission jellyfinSubmission =
            CompanionJellyfinSubmission(
              webServerUrl: 'https://jellyfin.example.com',
              vpnServerUrl: '   ',
              username: 'alice',
              password: 'jellyfin-password',
            );
        const CompanionSeerrSubmission seerrSubmission =
            CompanionSeerrSubmission(
              webServerUrl: 'https://seerr.example.com',
              authMode: SeerrAuthMode.local,
              identifier: 'alice@example.com',
              password: 'seerr-password',
            );
        expect(jellyfinSubmission.useSameUrlForVpn, isFalse);
        expect(seerrSubmission.useSameUrlForVpn, isFalse);

        serverService.emitEvent(
          CompanionPayloadSubmittedEvent(
            sessionId: sessionId,
            payload: const CompanionSubmittedPayload(
              jellyfin: jellyfinSubmission,
              seerr: seerrSubmission,
            ),
          ),
        );

        await waitUntil(
          () =>
              container.read(companionOnboardingProvider).phase ==
              CompanionOnboardingPhase.completed,
        );

        final CompanionOnboardingViewState onboardingState = container.read(
          companionOnboardingProvider,
        );
        expect(onboardingState.hasPartialFailures, isFalse);
        expect(onboardingState.steps.length, 2);
        for (final CompanionApplyStepSnapshot step in onboardingState.steps) {
          expect(step.status, CompanionApplyStepStatus.succeeded);
          expect(
            step.errorLocalizationKey,
            isNot(OpenfinErrorLocalizationKeys.missingVpnModeServerUrl),
          );
        }

        final JellyfinConnectionViewState jellyfinState = container.read(
          jellyfinConnectionProvider,
        );
        expect(jellyfinState.status, JellyfinConnectionStatus.connected);
        expect(jellyfinState.lastError, isNull);
        expect(jellyfinState.credentials?.useSameUrlForVpn, isTrue);

        final SeerrConnectionViewState seerrState = container.read(
          seerrConnectionProvider,
        );
        expect(seerrState.status, SeerrConnectionStatus.connected);
        expect(seerrState.lastError, isNull);
        expect(seerrState.credentials?.useSameUrlForVpn, isTrue);
      },
    );

    // Context: Phone submits a Web-only Jellyfin URL without credentials while useSameUrlForVpn=false and vpnServerUrl is blank/null, then TV user triggers Quick Connect handoff.
    // Expected result: Stages endpoints with useSameUrlForVpn normalized to true and starts Jellyfin Quick Connect cleanly without failing with OPENFIN_MISSING_VPN_MODE_SERVER_URL.
    test(
      'applySubmission_webOnlyUrlStagingWithUseSameUrlFalseAndBlankVpn_handoffsToQuickConnectCleanly',
      () async {
        final InMemorySecureKeyValueStore sharedSecureStore =
            InMemorySecureKeyValueStore();
        final EncryptedServerCredentialsVaultService credentialsVault =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: sharedSecureStore,
            );
        final EncryptedWireguardProfileVaultService wireguardVault =
            EncryptedWireguardProfileVaultService(
              secureKeyValueStore: sharedSecureStore,
            );
        final FakeCompanionOnboardingServerService serverService =
            FakeCompanionOnboardingServerService();
        final FakeWireguardTunnelService tunnelService =
            FakeWireguardTunnelService();
        final FakeJellyfinConnectionService jellyfinService =
            FakeJellyfinConnectionService();
        final FakeSeerrConnectionService seerrService =
            FakeSeerrConnectionService();
        addTearDown(() async {
          await serverService.dispose();
          await tunnelService.dispose();
        });

        final ProviderContainer container = createContainer(
          serverService: serverService,
          tunnelService: tunnelService,
          jellyfinService: jellyfinService,
          seerrService: seerrService,
          credentialsVault: credentialsVault,
          wireguardVault: wireguardVault,
        );
        addTearDown(container.dispose);

        await container.read(featureFlagsProvider.notifier).loadFlags();
        final CompanionOnboardingNotifier notifier = container.read(
          companionOnboardingProvider.notifier,
        );
        await notifier.startSession();
        final String sessionId = container
            .read(companionOnboardingProvider)
            .session!
            .sessionId;

        const CompanionJellyfinSubmission jellyfinSubmission =
            CompanionJellyfinSubmission(
              webServerUrl: 'https://jellyfin.example.com/media',
              vpnServerUrl: '  ',
            );
        expect(jellyfinSubmission.useSameUrlForVpn, isFalse);

        serverService.emitEvent(
          CompanionPayloadSubmittedEvent(
            sessionId: sessionId,
            payload: const CompanionSubmittedPayload(
              jellyfin: jellyfinSubmission,
            ),
          ),
        );

        await waitUntil(
          () =>
              container.read(companionOnboardingProvider).phase ==
              CompanionOnboardingPhase.completed,
        );

        final CompanionOnboardingViewState onboardingState = container.read(
          companionOnboardingProvider,
        );
        expect(onboardingState.hasPartialFailures, isFalse);
        expect(onboardingState.hasStagedJellyfinForQuickConnect, isTrue);

        final StagedServerEndpoints? stagedEndpoints = container
            .read(jellyfinConnectionProvider)
            .stagedEndpoints;
        expect(stagedEndpoints, isNotNull);
        expect(
          stagedEndpoints?.webServerUrl,
          'https://jellyfin.example.com/media',
        );
        expect(stagedEndpoints?.useSameUrlForVpn, isTrue);

        final JellyfinQuickConnectNotifier quickConnectNotifier = container
            .read(jellyfinQuickConnectProvider.notifier);
        addTearDown(quickConnectNotifier.cancelSession);
        await quickConnectNotifier.startQuickConnect(
          rawWebServerUrl: stagedEndpoints!.webServerUrl,
          rawVpnServerUrl: stagedEndpoints.vpnServerUrl,
          useSameUrlForVpn: stagedEndpoints.useSameUrlForVpn,
        );

        final JellyfinQuickConnectViewState quickConnectState = container.read(
          jellyfinQuickConnectProvider,
        );
        expect(
          quickConnectState.phase,
          JellyfinQuickConnectPhase.waitingForApproval,
        );
        expect(quickConnectState.lastError, isNull);
        expect(
          quickConnectState.lastError?.code,
          isNot(OpenfinErrorCodes.missingVpnModeServerUrl),
        );
      },
    );
  });
}

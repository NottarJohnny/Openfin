import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:feature_settings/feature_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../../support/fake_wireguard_profile_import_service.dart';
import '../../../support/fake_wireguard_tunnel_service.dart';

void main() {
  group('NetworkTransportNotifierTest', () {
    final String validPrivateKey = base64Encode(
      Uint8List.fromList(List<int>.generate(32, (int index) => index + 1)),
    );
    final String validPeerPublicKey = base64Encode(
      Uint8List.fromList(List<int>.generate(32, (int index) => 225 - index)),
    );
    final String validPresharedKey = base64Encode(
      Uint8List.fromList(List<int>.generate(32, (int index) => index + 70)),
    );

    ProviderContainer createContainer({
      required InMemoryKeyValueStore localStore,
      required InMemorySecureKeyValueStore secureStore,
      required FakeWireguardTunnelService tunnelService,
      FakeWireguardProfileImportService? importService,
      StartupPreferencesSnapshot? startupSnapshot,
      NetworkConnectivityObserver? connectivityObserver,
    }) {
      return ProviderContainer(
        overrides: [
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
            EncryptedWireguardProfileVaultService(
              secureKeyValueStore: secureStore,
            ),
          ),
          wireguardTunnelServiceProvider.overrideWithValue(tunnelService),
          wireguardProfileImportServiceProvider.overrideWithValue(
            importService ?? FakeWireguardProfileImportService(),
          ),
          if (connectivityObserver != null)
            networkConnectivityObserverProvider.overrideWithValue(
              connectivityObserver,
            ),
          if (startupSnapshot != null)
            startupPreferencesSnapshotProvider.overrideWithValue(
              startupSnapshot,
            ),
        ],
      );
    }

    // Context: StartupPreferencesSnapshot pre-hydrates NetworkTransportMode.vpn prior to Frame 1 before tunnel handshake finishes.
    // Expected result: NetworkTransportNotifier synchronously sets effectiveMode to vpn, blocks outbound wire URLs (null), and auto-connects on hydration.
    test('build_preHydratedVpnMode_armsFailClosedGateSynchronously', () async {
      final InMemoryKeyValueStore localStore = InMemoryKeyValueStore();
      final InMemorySecureKeyValueStore secureStore =
          InMemorySecureKeyValueStore();
      final FakeWireguardTunnelService tunnelService =
          FakeWireguardTunnelService();
      addTearDown(tunnelService.dispose);

      final StartupPreferencesSnapshot vpnSnapshot = StartupPreferencesSnapshot(
        themePreferences: OpenfinThemePreferences.defaultPreferences,
        languagePreference: OpenfinLanguagePreference.system,
        featureFlags: const <FeatureFlagState>[],
        networkTransportMode: NetworkTransportMode.vpn,
      );

      final ProviderContainer container = createContainer(
        localStore: localStore,
        secureStore: secureStore,
        tunnelService: tunnelService,
        startupSnapshot: vpnSnapshot,
      );
      addTearDown(container.dispose);

      final NetworkTransportViewState frame1State = container.read(
        networkTransportProvider,
      );
      expect(frame1State.effectiveMode, NetworkTransportMode.vpn);
      expect(frame1State.isFailClosedGateBlocking, isTrue);
      expect(
        frame1State.resolveWireBaseUrl(
          slot: VpnOriginSlot.jellyfin,
          logicalServerUrl: 'https://jellyfin.example.com',
        ),
        isNull,
      );
    });

    // Context: A WireGuard profile is imported from a .conf file or pasted text, then edited with blank PrivateKey and PresharedKey fields.
    // Expected result: Imports encrypt the profile in SecureKeyValueStore, and partial edit updates Endpoint while preserving stored secrets verbatim.
    test(
      'saveProfileAndConnect_partialEditLeavingKeysBlank_preservesStoredVaultSecrets',
      () async {
        final InMemoryKeyValueStore localStore = InMemoryKeyValueStore();
        final InMemorySecureKeyValueStore secureStore =
            InMemorySecureKeyValueStore();
        final FakeWireguardTunnelService tunnelService =
            FakeWireguardTunnelService();
        addTearDown(tunnelService.dispose);

        final String sampleConfText =
            '''
[Interface]
PrivateKey = $validPrivateKey
Address = 10.8.0.2/32
DNS = 10.8.0.1

[Peer]
PublicKey = $validPeerPublicKey
PresharedKey = $validPresharedKey
Endpoint = vpn1.example.com:51820
AllowedIPs = 10.8.0.0/24
PersistentKeepalive = 25
''';
        final FakeWireguardProfileImportService importService =
            FakeWireguardProfileImportService(
              nextPickedFileResult:
                  ObjectResult<ImportedWireguardConfigPayload>.success(
                    actionType: ResultActionType.fetch,
                    data: ImportedWireguardConfigPayload(
                      rawConfigText: sampleConfText,
                      suggestedProfileName: 'Home-File',
                    ),
                  ),
            );

        final ProviderContainer container = createContainer(
          localStore: localStore,
          secureStore: secureStore,
          tunnelService: tunnelService,
          importService: importService,
        );
        addTearDown(container.dispose);

        final NetworkTransportNotifier notifier = container.read(
          networkTransportProvider.notifier,
        );
        await pumpEventQueue();

        await notifier.selectTransportMode(NetworkTransportMode.vpn);
        expect(await notifier.importFromConfigFile(), isTrue);
        expect(
          container.read(networkTransportProvider).storedProfile?.profileName,
          'Home-File',
        );
        expect(
          container.read(networkTransportProvider).isTunnelConnected,
          isTrue,
        );

        expect(
          await notifier.importFromPastedConfig(
            rawConfigText: sampleConfText,
            suggestedProfileName: 'Home-Pasted',
          ),
          isTrue,
        );
        expect(
          container.read(networkTransportProvider).storedProfile?.profileName,
          'Home-Pasted',
        );

        final bool partialEdited = await notifier.saveManualOrEditedProfile(
          profileName: 'Home-Edited',
          rawPrivateKey: '',
          rawAddresses: const <String>['10.8.0.2/32'],
          rawDnsServers: const <String>['10.8.0.53'],
          mtu: 1400,
          rawPeerPublicKey: validPeerPublicKey,
          rawPresharedKey: null,
          rawEndpoint: 'vpn2.example.com:51820',
          rawAllowedIps: const <String>['10.8.0.0/24'],
          persistentKeepaliveSeconds: 25,
        );
        expect(partialEdited, isTrue);

        final EncryptedWireguardProfileVaultService vaultInspector =
            EncryptedWireguardProfileVaultService(
              secureKeyValueStore: secureStore,
            );
        final WireguardTunnelProfile persisted =
            (await vaultInspector.getProfile(
              const GetWireguardProfileRequest(),
            )).data!;
        expect(persisted.profileName, 'Home-Edited');
        expect(persisted.peerConfig.endpoint, 'vpn2.example.com:51820');
        expect(persisted.interfaceConfig.privateKey, validPrivateKey);
        expect(persisted.peerConfig.presharedKey, validPresharedKey);
      },
    );

    // Context: WireGuard tunnel is connected in VPN mode when capability.vpn.wireguard.enabled is toggled ON -> OFF -> ON live.
    // Expected result: Disabling tears down the active tunnel and forces effectiveMode to Web without erasing vault keys; re-enabling reconnects VPN.
    test(
      'featureFlagToggled_wireguardCapabilityDisabledLive_disconnectsTunnelAndForcesWebModeNonDestructively',
      () async {
        final InMemoryKeyValueStore localStore = InMemoryKeyValueStore();
        final InMemorySecureKeyValueStore secureStore =
            InMemorySecureKeyValueStore();
        final FakeWireguardTunnelService tunnelService =
            FakeWireguardTunnelService();
        addTearDown(tunnelService.dispose);

        final ProviderContainer container = createContainer(
          localStore: localStore,
          secureStore: secureStore,
          tunnelService: tunnelService,
        );
        addTearDown(container.dispose);

        final ProviderSubscription<NetworkTransportViewState> subscription =
            container.listen(networkTransportProvider, (_, _) {});
        addTearDown(subscription.close);

        final NetworkTransportNotifier notifier = container.read(
          networkTransportProvider.notifier,
        );
        await pumpEventQueue();

        await notifier.selectTransportMode(NetworkTransportMode.vpn);
        await notifier.saveManualOrEditedProfile(
          profileName: 'Home VPN',
          rawPrivateKey: validPrivateKey,
          rawAddresses: const <String>['10.8.0.2/32'],
          rawDnsServers: const <String>['10.8.0.1'],
          mtu: 1420,
          rawPeerPublicKey: validPeerPublicKey,
          rawPresharedKey: null,
          rawEndpoint: 'vpn.example.com:51820',
          rawAllowedIps: const <String>['10.8.0.0/24'],
          persistentKeepaliveSeconds: 25,
        );
        expect(
          container.read(networkTransportProvider).isTunnelConnected,
          isTrue,
        );

        await container
            .read(featureFlagsProvider.notifier)
            .setFlag(
              flagId: FeatureFlagIds.capabilityVpnWireguardEnabled,
              isEnabled: false,
            );
        await pumpEventQueue();

        final NetworkTransportViewState disabledState = container.read(
          networkTransportProvider,
        );
        expect(disabledState.isWireguardCapabilityEnabled, isFalse);
        expect(disabledState.effectiveMode, NetworkTransportMode.web);
        expect(disabledState.persistedMode, NetworkTransportMode.vpn);
        expect(disabledState.storedProfile?.profileName, 'Home VPN');
        expect(tunnelService.disconnectCallCount, greaterThanOrEqualTo(1));

        final int connectsBeforeReEnable = tunnelService.connectCallCount;
        await container
            .read(featureFlagsProvider.notifier)
            .setFlag(
              flagId: FeatureFlagIds.capabilityVpnWireguardEnabled,
              isEnabled: true,
            );
        await pumpEventQueue();

        final NetworkTransportViewState resumedState = container.read(
          networkTransportProvider,
        );
        expect(resumedState.isWireguardCapabilityEnabled, isTrue);
        expect(resumedState.effectiveMode, NetworkTransportMode.vpn);
        expect(resumedState.isTunnelConnected, isTrue);
        expect(
          tunnelService.connectCallCount,
          greaterThan(connectsBeforeReEnable),
        );
      },
    );

    // Context: Connecting in VPN mode fails first with wireguardNativeEngineUnavailable and then with wireguardHandshakeTimeout.
    // Expected result: Non-handshake engine errors classify telemetry status as disconnected while handshake timeouts classify status as handshakeFailed, keeping fail-closed gating active in both cases.
    test(
      'connectOrReconnect_engineUnavailableVsHandshakeTimeout_classifiesStatusAccurately',
      () async {
        final InMemoryKeyValueStore localStore = InMemoryKeyValueStore();
        final InMemorySecureKeyValueStore secureStore =
            InMemorySecureKeyValueStore();
        final FakeWireguardTunnelService tunnelService =
            FakeWireguardTunnelService(
              nextConnectFailure: const OpenfinError(
                code: OpenfinErrorCodes.wireguardNativeEngineUnavailable,
                localizationKey: OpenfinErrorLocalizationKeys
                    .wireguardNativeEngineUnavailable,
                technicalMessage: 'Native library unavailable.',
              ),
            );
        addTearDown(tunnelService.dispose);

        final ProviderContainer container = createContainer(
          localStore: localStore,
          secureStore: secureStore,
          tunnelService: tunnelService,
        );
        addTearDown(container.dispose);

        final NetworkTransportNotifier notifier = container.read(
          networkTransportProvider.notifier,
        );
        await pumpEventQueue();

        await notifier.selectTransportMode(NetworkTransportMode.vpn);
        final bool firstConnect = await notifier.saveManualOrEditedProfile(
          profileName: 'Home VPN',
          rawPrivateKey: validPrivateKey,
          rawAddresses: const <String>['10.8.0.2/32'],
          rawDnsServers: const <String>['10.8.0.1'],
          mtu: 1420,
          rawPeerPublicKey: validPeerPublicKey,
          rawPresharedKey: null,
          rawEndpoint: 'vpn.example.com:51820',
          rawAllowedIps: const <String>['10.8.0.0/24'],
          persistentKeepaliveSeconds: 25,
        );
        expect(firstConnect, isFalse);
        expect(
          container.read(networkTransportProvider).telemetry.status,
          WireguardConnectionStatus.disconnected,
        );
        expect(
          container.read(networkTransportProvider).isFailClosedGateBlocking,
          isTrue,
        );

        tunnelService.nextConnectFailure = const OpenfinError(
          code: OpenfinErrorCodes.wireguardHandshakeTimeout,
          localizationKey:
              OpenfinErrorLocalizationKeys.wireguardHandshakeTimeout,
          technicalMessage: 'Peer handshake timed out.',
        );
        final bool secondConnect = await notifier.connectOrReconnect();
        expect(secondConnect, isFalse);
        expect(
          container.read(networkTransportProvider).telemetry.status,
          WireguardConnectionStatus.handshakeFailed,
        );
        expect(
          container.read(networkTransportProvider).isFailClosedGateBlocking,
          isTrue,
        );
      },
    );

    // Context: An active WireGuard tunnel receives handleAppResumed and handleNetworkChanged first while peer is alive, and then when the liveness probe fails.
    // Expected result: Invokes non-destructive notifyNetworkChanged first (preserving active session with 0 reconnect calls when alive), and escalates to reconnectTunnel only when the liveness probe fails.
    test(
      'handleAppResumedAndNetworkChanged_aliveVsFailedProbe_probesNonDestructivelyBeforeReconnecting',
      () async {
        final InMemoryKeyValueStore localStore = InMemoryKeyValueStore();
        final InMemorySecureKeyValueStore secureStore =
            InMemorySecureKeyValueStore();
        final FakeWireguardTunnelService tunnelService =
            FakeWireguardTunnelService();
        addTearDown(tunnelService.dispose);

        final ProviderContainer container = createContainer(
          localStore: localStore,
          secureStore: secureStore,
          tunnelService: tunnelService,
        );
        addTearDown(container.dispose);

        final NetworkTransportNotifier notifier = container.read(
          networkTransportProvider.notifier,
        );
        await pumpEventQueue();

        await notifier.selectTransportMode(NetworkTransportMode.vpn);
        await notifier.saveManualOrEditedProfile(
          profileName: 'Home VPN',
          rawPrivateKey: validPrivateKey,
          rawAddresses: const <String>['10.8.0.2/32'],
          rawDnsServers: const <String>['10.8.0.1'],
          mtu: 1280,
          rawPeerPublicKey: validPeerPublicKey,
          rawPresharedKey: null,
          rawEndpoint: 'vpn.example.com:51820',
          rawAllowedIps: const <String>['10.8.0.0/24'],
          persistentKeepaliveSeconds: 25,
        );
        expect(
          container.read(networkTransportProvider).isTunnelConnected,
          isTrue,
        );
        final int reconnectsBefore = tunnelService.reconnectCallCount;

        // Peer alive on resume & roaming -> non-destructive probe only, 0 reconnects.
        await notifier.handleAppResumed();
        await notifier.handleNetworkChanged();
        expect(tunnelService.notifyNetworkChangedCallCount, 2);
        expect(tunnelService.reconnectCallCount, reconnectsBefore);
        expect(
          container.read(networkTransportProvider).isTunnelConnected,
          isTrue,
        );

        // Peer unreachable on probe -> escalates to reconnectTunnel once.
        tunnelService.shouldFailNetworkChangedProbe = true;
        await notifier.handleNetworkChanged();
        expect(tunnelService.notifyNetworkChangedCallCount, 3);
        expect(tunnelService.reconnectCallCount, reconnectsBefore + 1);
      },
    );

    // Context: registerAllowedOrigin is invoked repeatedly with the same logical server URL for the same slot, and rapid roaming events arrive from NetworkConnectivityObserver.
    // Expected result: Duplicate origin registration short-circuits without calling updateAllowedOrigins again, and burst roaming events coalesce via debounce into a single notifyNetworkChanged call.
    test(
      'registerAllowedOriginAndRoamingBurst_deduplicatesOriginsAndDebouncesRoamingEvents',
      () async {
        final InMemoryKeyValueStore localStore = InMemoryKeyValueStore();
        final InMemorySecureKeyValueStore secureStore =
            InMemorySecureKeyValueStore();
        final FakeWireguardTunnelService tunnelService =
            FakeWireguardTunnelService();
        final _FakeNetworkConnectivityObserver connectivityObserver =
            _FakeNetworkConnectivityObserver();
        addTearDown(() async {
          await tunnelService.dispose();
          await connectivityObserver.disposeObserver();
        });

        final ProviderContainer container = createContainer(
          localStore: localStore,
          secureStore: secureStore,
          tunnelService: tunnelService,
          connectivityObserver: connectivityObserver,
        );
        addTearDown(container.dispose);

        final ProviderSubscription<NetworkTransportViewState> subscription =
            container.listen(networkTransportProvider, (_, _) {});
        addTearDown(subscription.close);

        final NetworkTransportNotifier notifier = container.read(
          networkTransportProvider.notifier,
        );
        await pumpEventQueue();

        await notifier.selectTransportMode(NetworkTransportMode.vpn);
        await notifier.saveManualOrEditedProfile(
          profileName: 'Home VPN',
          rawPrivateKey: validPrivateKey,
          rawAddresses: const <String>['10.8.0.2/32'],
          rawDnsServers: const <String>['10.8.0.1'],
          mtu: 1280,
          rawPeerPublicKey: validPeerPublicKey,
          rawPresharedKey: null,
          rawEndpoint: 'vpn.example.com:51820',
          rawAllowedIps: const <String>['10.8.0.0/24'],
          persistentKeepaliveSeconds: 25,
        );

        await notifier.registerAllowedOrigin(
          slot: VpnOriginSlot.jellyfin,
          logicalServerUrl: 'http://10.8.0.1:8096/jellyfin',
        );
        await notifier.registerAllowedOrigin(
          slot: VpnOriginSlot.jellyfin,
          logicalServerUrl: 'http://10.8.0.1:8096/jellyfin/',
        );
        expect(tunnelService.updateAllowedOriginsCallCount, 1);

        // Emit 3 rapid roaming events inside the 400ms debounce window.
        connectivityObserver.emit(NetworkConnectivityEvent.networkChanged);
        await Future<void>.delayed(const Duration(milliseconds: 80));
        connectivityObserver.emit(NetworkConnectivityEvent.networkChanged);
        await Future<void>.delayed(const Duration(milliseconds: 80));
        connectivityObserver.emit(
          NetworkConnectivityEvent.connectivityRestored,
        );

        // Wait past the 400ms debounce window.
        await Future<void>.delayed(const Duration(milliseconds: 520));
        expect(tunnelService.notifyNetworkChangedCallCount, 1);
      },
    );
  });
}

final class _FakeNetworkConnectivityObserver
    implements NetworkConnectivityObserver {
  final StreamController<NetworkConnectivityEvent> _controller =
      StreamController<NetworkConnectivityEvent>.broadcast();

  void emit(NetworkConnectivityEvent event) {
    if (!_controller.isClosed) {
      _controller.add(event);
    }
  }

  @override
  Stream<NetworkConnectivityEvent> get connectivityChanges =>
      _controller.stream;

  @override
  Future<ActionResult> disposeObserver() async {
    if (!_controller.isClosed) {
      await _controller.close();
    }
    return const ActionResult.success(actionType: ResultActionType.command);
  }
}

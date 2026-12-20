import 'dart:async';

import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_tunnel_wireguard/openfin_tunnel_wireguard.dart';
import 'package:test/test.dart';

import '../../support/fake_lan_ipv4_address_resolver.dart';
import '../../support/fake_network_connectivity_observer.dart';
import '../../support/fake_wireguard_native_engine.dart';
import '../../support/fake_wireguard_tunnel_service.dart';

void main() {
  group('UserspaceVpnCastRelayServiceTest', () {
    const String relayToken =
        '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
    const String bridgeToken =
        'abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789';

    WireguardTunnelTelemetry buildConnectedTelemetry() {
      return WireguardTunnelTelemetry(
        status: WireguardConnectionStatus.connected,
        profileName: 'Home VPN',
        peerEndpoint: 'vpn.example.com:51820',
        lastHandshakeAtUtc: DateTime.utc(2026, 12, 20, 10),
        loopbackBridgeBaseUrl: 'http://127.0.0.1:50000/t/$bridgeToken',
        registeredOriginsBySlot: const <VpnOriginSlot, String>{
          VpnOriginSlot.jellyfin: 'http://10.8.0.10:8096',
        },
      );
    }

    VpnCastRelayAllowlist buildAllowlist({String itemId = 'item1'}) {
      return VpnCastRelayAllowlist(
        exactPaths: <String>[
          '/Videos/$itemId/stream.mp4',
          '/Items/$itemId/Images/Backdrop',
        ],
        hlsDirectoryPrefixes: <String>['/Videos/$itemId/'],
      );
    }

    // Context: WireGuard tunnel is verified connected, host has an active RFC 1918 LAN IPv4, and native engine supports LAN Cast relay.
    // Expected result: startRelay invokes the native engine with the LAN IPv4 and pinned Chromecast IPv4, emits the active session, and authorizes matching relay URLs while rejecting unauthorized ones.
    test(
      'startRelay_connectedTunnelAndLanIp_startsNativeRelayAndAuthorizesUrls',
      () async {
        final FakeWireguardNativeEngine fakeEngine =
            FakeWireguardNativeEngine();
        final FakeWireguardTunnelService fakeTunnel =
            FakeWireguardTunnelService(telemetry: buildConnectedTelemetry());
        final FakeLanIpv4AddressResolver fakeLanResolver =
            FakeLanIpv4AddressResolver();
        final UserspaceVpnCastRelayService service =
            UserspaceVpnCastRelayService(
              nativeEngine: fakeEngine,
              tunnelService: fakeTunnel,
              lanIpv4AddressResolver: fakeLanResolver,
            );
        addTearDown(() async {
          await service.dispose();
          await fakeTunnel.dispose();
        });

        final List<VpnCastRelaySession?> emittedSessions =
            <VpnCastRelaySession?>[];
        final StreamSubscription<VpnCastRelaySession?> sub = service
            .sessionStream
            .listen(emittedSessions.add);
        addTearDown(sub.cancel);

        final ObjectResult<VpnCastRelaySession> result = await service
            .startRelay(
              StartVpnCastRelayRequest(
                upstreamOrigin: 'http://10.8.0.10:8096/jellyfin',
                allowlist: buildAllowlist(),
                pinnedReceiverIpv4: '192.168.1.88',
              ),
            );

        expect(result.isSuccess, isTrue);
        final VpnCastRelaySession session = result.data!;
        expect(session.bindIpv4, '192.168.1.42');
        expect(session.port, 54321);
        expect(session.upstreamOrigin, 'http://10.8.0.10:8096');
        expect(session.pinnedReceiverIpv4, '192.168.1.88');
        expect(fakeEngine.startCastRelayCallCount, 1);
        expect(fakeEngine.lastCastRelayBindIpv4, '192.168.1.42');
        expect(fakeEngine.lastCastRelayPinnedReceiverIpv4, '192.168.1.88');
        expect(service.currentSession, session);

        expect(
          service.isAuthorizedActiveRelayUrl(
            'http://192.168.1.42:54321/c/$relayToken/Videos/item1/stream.mp4?Static=true',
          ),
          isTrue,
        );
        expect(
          service.isAuthorizedActiveRelayUrl(
            'http://192.168.1.42:54321/c/${'f' * 64}/Videos/item1/stream.mp4',
          ),
          isFalse,
        );
        expect(
          service.isAuthorizedActiveRelayUrl(
            'http://192.168.1.99:8096/Videos/item1/stream.mp4',
          ),
          isFalse,
        );

        await Future<void>(() {});
        expect(emittedSessions, <VpnCastRelaySession?>[session]);
      },
    );

    // Context: Device is on cellular-only with no active RFC 1918 LAN IPv4 address.
    // Expected result: startRelay fails closed with playerCastVpnRelayNoLocalNetwork and never invokes the native engine.
    test('startRelay_noPrivateLanIp_returnsNoLocalNetworkFailure', () async {
      final FakeWireguardNativeEngine fakeEngine = FakeWireguardNativeEngine();
      final FakeWireguardTunnelService fakeTunnel = FakeWireguardTunnelService(
        telemetry: buildConnectedTelemetry(),
      );
      final FakeLanIpv4AddressResolver fakeLanResolver =
          FakeLanIpv4AddressResolver(activeLanIpv4: null);
      final UserspaceVpnCastRelayService service = UserspaceVpnCastRelayService(
        nativeEngine: fakeEngine,
        tunnelService: fakeTunnel,
        lanIpv4AddressResolver: fakeLanResolver,
      );
      addTearDown(() async {
        await service.dispose();
        await fakeTunnel.dispose();
      });

      final ObjectResult<VpnCastRelaySession> result = await service.startRelay(
        StartVpnCastRelayRequest(
          upstreamOrigin: 'http://10.8.0.10:8096',
          allowlist: buildAllowlist(),
        ),
      );

      expect(result.isFailure, isTrue);
      expect(result.status, ResultStatus.offline);
      expect(
        result.error?.code,
        OpenfinErrorCodes.playerCastVpnRelayNoLocalNetwork,
      );
      expect(fakeEngine.startCastRelayCallCount, 0);
      expect(service.currentSession, isNull);
    });

    // Context: Loaded native openfin_wg_netstack library is a legacy prebuilt binary lacking Cast relay C-ABI symbols.
    // Expected result: isRelaySupported returns false and startRelay fails closed with playerCastVpnRelayUnavailable.
    test(
      'startRelay_legacyNativeBinaryWithoutSymbols_returnsUnavailableFailure',
      () async {
        final FakeWireguardNativeEngine fakeEngine = FakeWireguardNativeEngine(
          supportsLanCastRelay: false,
        );
        final FakeWireguardTunnelService fakeTunnel =
            FakeWireguardTunnelService(telemetry: buildConnectedTelemetry());
        final UserspaceVpnCastRelayService service =
            UserspaceVpnCastRelayService(
              nativeEngine: fakeEngine,
              tunnelService: fakeTunnel,
              lanIpv4AddressResolver: FakeLanIpv4AddressResolver(),
            );
        addTearDown(() async {
          await service.dispose();
          await fakeTunnel.dispose();
        });

        final ObjectResult<bool> supportResult = await service.isRelaySupported(
          const CheckVpnCastRelaySupportRequest(),
        );
        expect(supportResult.isSuccess, isTrue);
        expect(supportResult.data, isFalse);

        final ObjectResult<VpnCastRelaySession> result = await service
            .startRelay(
              StartVpnCastRelayRequest(
                upstreamOrigin: 'http://10.8.0.10:8096',
                allowlist: buildAllowlist(),
              ),
            );

        expect(result.isFailure, isTrue);
        expect(
          result.error?.code,
          OpenfinErrorCodes.playerCastVpnRelayUnavailable,
        );
        expect(fakeEngine.startCastRelayCallCount, 0);
      },
    );

    // Context: WireGuard tunnel is disconnected when startRelay is invoked.
    // Expected result: startRelay fails closed with wireguardNotConnected without starting any LAN socket.
    test(
      'startRelay_tunnelNotConnected_returnsWireguardNotConnectedFailure',
      () async {
        final FakeWireguardNativeEngine fakeEngine =
            FakeWireguardNativeEngine();
        final FakeWireguardTunnelService fakeTunnel =
            FakeWireguardTunnelService(
              telemetry: WireguardTunnelTelemetry(
                status: WireguardConnectionStatus.disconnected,
              ),
            );
        final UserspaceVpnCastRelayService service =
            UserspaceVpnCastRelayService(
              nativeEngine: fakeEngine,
              tunnelService: fakeTunnel,
              lanIpv4AddressResolver: FakeLanIpv4AddressResolver(),
            );
        addTearDown(() async {
          await service.dispose();
          await fakeTunnel.dispose();
        });

        final ObjectResult<VpnCastRelaySession> result = await service
            .startRelay(
              StartVpnCastRelayRequest(
                upstreamOrigin: 'http://10.8.0.10:8096',
                allowlist: buildAllowlist(),
              ),
            );

        expect(result.isFailure, isTrue);
        expect(result.error?.code, OpenfinErrorCodes.wireguardNotConnected);
        expect(fakeEngine.startCastRelayCallCount, 0);
      },
    );

    // Context: An active LAN Cast relay session is running and the user switches to the next episode.
    // Expected result: updateAllowlist swaps the active-media allowlist atomically on the native engine and emits the updated session.
    test('updateAllowlist_activeRelay_swapsAllowlistAtomically', () async {
      final FakeWireguardNativeEngine fakeEngine = FakeWireguardNativeEngine();
      final FakeWireguardTunnelService fakeTunnel = FakeWireguardTunnelService(
        telemetry: buildConnectedTelemetry(),
      );
      final UserspaceVpnCastRelayService service = UserspaceVpnCastRelayService(
        nativeEngine: fakeEngine,
        tunnelService: fakeTunnel,
        lanIpv4AddressResolver: FakeLanIpv4AddressResolver(),
      );
      addTearDown(() async {
        await service.dispose();
        await fakeTunnel.dispose();
      });

      await service.startRelay(
        StartVpnCastRelayRequest(
          upstreamOrigin: 'http://10.8.0.10:8096',
          allowlist: buildAllowlist(itemId: 'ep1'),
        ),
      );

      final VpnCastRelayAllowlist nextEpisodeAllowlist = buildAllowlist(
        itemId: 'ep2',
      );
      final ObjectResult<VpnCastRelaySession> updateResult = await service
          .updateAllowlist(
            UpdateVpnCastRelayAllowlistRequest(allowlist: nextEpisodeAllowlist),
          );

      expect(updateResult.isSuccess, isTrue);
      expect(fakeEngine.updateCastRelayAllowlistCallCount, 1);
      expect(fakeEngine.lastCastRelayAllowlist, nextEpisodeAllowlist);
      expect(service.currentSession?.allowlist, nextEpisodeAllowlist);
    });

    // Context: An active LAN Cast relay session is stopped via stopRelay.
    // Expected result: isAuthorizedActiveRelayUrl immediately returns false, native stopCastRelay is invoked, and sessionStream emits null.
    test('stopRelay_activeRelay_revokesAuthorizationImmediately', () async {
      final FakeWireguardNativeEngine fakeEngine = FakeWireguardNativeEngine();
      final FakeWireguardTunnelService fakeTunnel = FakeWireguardTunnelService(
        telemetry: buildConnectedTelemetry(),
      );
      final UserspaceVpnCastRelayService service = UserspaceVpnCastRelayService(
        nativeEngine: fakeEngine,
        tunnelService: fakeTunnel,
        lanIpv4AddressResolver: FakeLanIpv4AddressResolver(),
      );
      addTearDown(() async {
        await service.dispose();
        await fakeTunnel.dispose();
      });

      await service.startRelay(
        StartVpnCastRelayRequest(
          upstreamOrigin: 'http://10.8.0.10:8096',
          allowlist: buildAllowlist(),
        ),
      );

      final List<VpnCastRelaySession?> emittedAfterStart =
          <VpnCastRelaySession?>[];
      final StreamSubscription<VpnCastRelaySession?> sub = service.sessionStream
          .listen(emittedAfterStart.add);
      addTearDown(sub.cancel);

      final ActionResult stopResult = await service.stopRelay(
        const StopVpnCastRelayRequest(reason: 'user_disconnected'),
      );

      expect(stopResult.isSuccess, isTrue);
      expect(fakeEngine.stopCastRelayCallCount, 1);
      expect(service.currentSession, isNull);
      expect(
        service.isAuthorizedActiveRelayUrl(
          'http://192.168.1.42:54321/c/$relayToken/Videos/item1/stream.mp4',
        ),
        isFalse,
      );

      await Future<void>(() {});
      expect(emittedAfterStart, <VpnCastRelaySession?>[null]);
    });

    // Context: WireGuard tunnel telemetry drops to disconnected while a LAN Cast relay session is active.
    // Expected result: Service automatically stops the native relay, clears currentSession, and emits null on sessionStream.
    test('telemetryStream_tunnelDropsMidCast_stopsRelayAndEmitsNull', () async {
      final FakeWireguardNativeEngine fakeEngine = FakeWireguardNativeEngine();
      final FakeWireguardTunnelService fakeTunnel = FakeWireguardTunnelService(
        telemetry: buildConnectedTelemetry(),
      );
      final UserspaceVpnCastRelayService service = UserspaceVpnCastRelayService(
        nativeEngine: fakeEngine,
        tunnelService: fakeTunnel,
        lanIpv4AddressResolver: FakeLanIpv4AddressResolver(),
      );
      addTearDown(() async {
        await service.dispose();
        await fakeTunnel.dispose();
      });

      await service.startRelay(
        StartVpnCastRelayRequest(
          upstreamOrigin: 'http://10.8.0.10:8096',
          allowlist: buildAllowlist(),
        ),
      );

      final Completer<VpnCastRelaySession?> droppedCompleter =
          Completer<VpnCastRelaySession?>();
      final StreamSubscription<VpnCastRelaySession?> sub = service.sessionStream
          .listen((VpnCastRelaySession? session) {
            if (session == null && !droppedCompleter.isCompleted) {
              droppedCompleter.complete(session);
            }
          });
      addTearDown(sub.cancel);

      fakeTunnel.emitTelemetry(
        WireguardTunnelTelemetry(
          status: WireguardConnectionStatus.disconnected,
        ),
      );

      await droppedCompleter.future.timeout(const Duration(seconds: 2));
      expect(service.currentSession, isNull);
      expect(fakeEngine.stopCastRelayCallCount, 1);
    });

    // Context: Host Wi-Fi changes SSID / DHCP IPv4 mid-cast (from 192.168.1.42 to 192.168.2.50) and connectivity observer fires.
    // Expected result: Service detects the stale bound IPv4, tears down the native relay, revokes authorization, and emits null.
    test('connectivityChanges_lanIpChangesMidCast_stopsStaleRelay', () async {
      final FakeWireguardNativeEngine fakeEngine = FakeWireguardNativeEngine();
      final FakeWireguardTunnelService fakeTunnel = FakeWireguardTunnelService(
        telemetry: buildConnectedTelemetry(),
      );
      final FakeLanIpv4AddressResolver fakeLanResolver =
          FakeLanIpv4AddressResolver();
      final FakeNetworkConnectivityObserver fakeConnectivity =
          FakeNetworkConnectivityObserver();
      final UserspaceVpnCastRelayService service = UserspaceVpnCastRelayService(
        nativeEngine: fakeEngine,
        tunnelService: fakeTunnel,
        lanIpv4AddressResolver: fakeLanResolver,
        connectivityObserver: fakeConnectivity,
      );
      addTearDown(() async {
        await service.dispose();
        await fakeTunnel.dispose();
        await fakeConnectivity.disposeObserver();
      });

      await service.startRelay(
        StartVpnCastRelayRequest(
          upstreamOrigin: 'http://10.8.0.10:8096',
          allowlist: buildAllowlist(),
        ),
      );

      final Completer<void> stoppedCompleter = Completer<void>();
      final StreamSubscription<VpnCastRelaySession?> sub = service.sessionStream
          .listen((VpnCastRelaySession? session) {
            if (session == null && !stoppedCompleter.isCompleted) {
              stoppedCompleter.complete();
            }
          });
      addTearDown(sub.cancel);

      fakeLanResolver.activeLanIpv4 = '192.168.2.50';
      fakeConnectivity.emit(NetworkConnectivityEvent.networkChanged);

      await stoppedCompleter.future.timeout(const Duration(seconds: 2));
      expect(service.currentSession, isNull);
      expect(fakeEngine.stopCastRelayCallCount, 1);
    });

    // Context: A connectivity keepalive event fires while the host's Wi-Fi RFC 1918 IPv4 address remains unchanged.
    // Expected result: Active LAN Cast relay session is preserved without tearing down the listener or stopping Cast.
    test('connectivityChanges_lanIpUnchanged_preservesActiveRelay', () async {
      final FakeWireguardNativeEngine fakeEngine = FakeWireguardNativeEngine();
      final FakeWireguardTunnelService fakeTunnel = FakeWireguardTunnelService(
        telemetry: buildConnectedTelemetry(),
      );
      final FakeLanIpv4AddressResolver fakeLanResolver =
          FakeLanIpv4AddressResolver();
      final FakeNetworkConnectivityObserver fakeConnectivity =
          FakeNetworkConnectivityObserver();
      final UserspaceVpnCastRelayService service = UserspaceVpnCastRelayService(
        nativeEngine: fakeEngine,
        tunnelService: fakeTunnel,
        lanIpv4AddressResolver: fakeLanResolver,
        connectivityObserver: fakeConnectivity,
      );
      addTearDown(() async {
        await service.dispose();
        await fakeTunnel.dispose();
        await fakeConnectivity.disposeObserver();
      });

      final ObjectResult<VpnCastRelaySession> startResult = await service
          .startRelay(
            StartVpnCastRelayRequest(
              upstreamOrigin: 'http://10.8.0.10:8096',
              allowlist: buildAllowlist(),
            ),
          );

      fakeConnectivity.emit(NetworkConnectivityEvent.networkChanged);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(service.currentSession, startResult.data);
      expect(fakeEngine.stopCastRelayCallCount, 0);
      expect(
        service.isAuthorizedActiveRelayUrl(
          'http://192.168.1.42:54321/c/$relayToken/Videos/item1/stream.mp4',
        ),
        isTrue,
      );
    });
  });
}

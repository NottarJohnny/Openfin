import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_tunnel_wireguard/openfin_tunnel_wireguard.dart';
import 'package:test/test.dart';

import '../../support/fake_wireguard_native_engine.dart';

void main() {
  group('UserspaceWireguardTunnelServiceTest', () {
    final String validPrivateKey = base64Encode(
      Uint8List.fromList(List<int>.generate(32, (int index) => index + 1)),
    );
    final String validPeerPublicKey = base64Encode(
      Uint8List.fromList(List<int>.generate(32, (int index) => 230 - index)),
    );

    WireguardTunnelProfile buildProfile() {
      return WireguardTunnelProfile(
        profileName: 'Home WireGuard',
        interfaceConfig: WireguardInterfaceConfig(
          privateKey: validPrivateKey,
          addresses: const <String>['10.8.0.2/32'],
          dnsServers: const <String>['10.8.0.1'],
        ),
        peerConfig: WireguardPeerConfig(
          publicKey: validPeerPublicKey,
          endpoint: 'vpn.example.com:51820',
          allowedIps: const <String>['10.8.0.0/24'],
          persistentKeepaliveSeconds: 25,
        ),
      );
    }

    WireguardEndpointResolver buildStubEndpointResolver() {
      return WireguardEndpointResolver(
        dnsLookup: (String host) async => <InternetAddress>[
          InternetAddress('203.0.113.10'),
        ],
      );
    }

    // Context: WireguardNativeEngine completes a real Noise_IKpsk2 handshake (lastHandshakeEpochSeconds > 0), then origins and stats are updated.
    // Expected result: Resolves domain endpoint to numeric IP in UAPI while preserving hostname in telemetry, emits connecting then connected, starts the 127.0.0.1 capability bridge, updates allowlisted origins, and refreshes RX/TX counters.
    test(
      'connectTunnel_handshakeVerified_startsLoopbackBridgeAndEmitsConnected',
      () async {
        final FakeWireguardNativeEngine fakeEngine =
            FakeWireguardNativeEngine();
        final UserspaceWireguardTunnelService tunnelService =
            UserspaceWireguardTunnelService(
              nativeEngine: fakeEngine,
              endpointResolver: buildStubEndpointResolver(),
            );
        addTearDown(tunnelService.dispose);

        final List<WireguardConnectionStatus> observedStatuses =
            <WireguardConnectionStatus>[];
        final subscription = tunnelService.telemetryStream.listen((
          WireguardTunnelTelemetry telemetry,
        ) {
          observedStatuses.add(telemetry.status);
        });
        addTearDown(subscription.cancel);

        final ObjectResult<WireguardTunnelTelemetry> connectResult =
            await tunnelService.connectTunnel(
              ConnectWireguardTunnelRequest(
                profile: buildProfile(),
                allowedOriginsBySlot: const <VpnOriginSlot, String>{
                  VpnOriginSlot.jellyfin: 'http://10.8.0.1:8096/jellyfin',
                },
              ),
            );

        expect(connectResult.isSuccess, isTrue);
        await Future<void>(() {});
        final WireguardTunnelTelemetry connected = connectResult.data!;
        expect(connected.status, WireguardConnectionStatus.connected);
        expect(connected.peerEndpoint, 'vpn.example.com:51820');
        expect(
          fakeEngine.lastUapiConfiguration,
          contains('endpoint=203.0.113.10:51820'),
        );
        expect(connected.hasVerifiedConnection, isTrue);
        expect(
          connected.loopbackBridgeBaseUrl,
          startsWith('http://127.0.0.1:'),
        );
        expect(connected.registeredOriginsBySlot, const <VpnOriginSlot, String>{
          VpnOriginSlot.jellyfin: 'http://10.8.0.1:8096',
        });
        expect(
          observedStatuses,
          containsAllInOrder(<WireguardConnectionStatus>[
            WireguardConnectionStatus.connecting,
            WireguardConnectionStatus.connected,
          ]),
        );

        final ObjectResult<WireguardTunnelTelemetry> updatedOriginsResult =
            await tunnelService.updateAllowedOrigins(
              UpdateWireguardAllowedOriginsRequest(
                allowedOriginsBySlot: const <VpnOriginSlot, String>{
                  VpnOriginSlot.jellyfin: 'http://10.8.0.1:8096',
                  VpnOriginSlot.seerr: 'http://10.8.0.1:5055',
                },
              ),
            );
        expect(
          updatedOriginsResult.data!.registeredOriginsBySlot[VpnOriginSlot
              .seerr],
          'http://10.8.0.1:5055',
        );

        final ObjectResult<WireguardTunnelTelemetry> statsTelemetry =
            await tunnelService.getTelemetry(
              const GetWireguardTunnelTelemetryRequest(),
            );
        expect(statsTelemetry.data!.rxBytes, 8192);
        expect(statsTelemetry.data!.txBytes, 4096);
      },
    );

    // Context: WireguardNativeEngine initializes UDP/netstack locally but reports lastHandshakeEpochSeconds == 0.
    // Expected result: Fails closed with wireguardHandshakeTimeout, stops the native engine, emits handshakeFailed, and keeps loopbackBridgeBaseUrl null.
    test(
      'connectTunnel_zeroLastHandshakeTime_failsClosedWithHandshakeTimeout',
      () async {
        final FakeWireguardNativeEngine zeroHandshakeEngine =
            FakeWireguardNativeEngine(
              startResult:
                  const ObjectResult<WireguardEngineStatsSnapshot>.success(
                    actionType: ResultActionType.command,
                    data: WireguardEngineStatsSnapshot(
                      lastHandshakeEpochSeconds: 0,
                      rxBytes: 0,
                      txBytes: 148,
                    ),
                  ),
            );
        final UserspaceWireguardTunnelService tunnelService =
            UserspaceWireguardTunnelService(
              nativeEngine: zeroHandshakeEngine,
              endpointResolver: buildStubEndpointResolver(),
            );
        addTearDown(tunnelService.dispose);

        final ObjectResult<WireguardTunnelTelemetry> connectResult =
            await tunnelService.connectTunnel(
              ConnectWireguardTunnelRequest(profile: buildProfile()),
            );

        expect(connectResult.isFailure, isTrue);
        expect(connectResult.status, ResultStatus.offline);
        expect(
          connectResult.error?.code,
          OpenfinErrorCodes.wireguardHandshakeTimeout,
        );
        expect(zeroHandshakeEngine.stopCallCount, 1);
        expect(
          tunnelService.currentTelemetry.status,
          WireguardConnectionStatus.handshakeFailed,
        );
        expect(tunnelService.currentTelemetry.loopbackBridgeBaseUrl, isNull);
      },
    );

    // Context: An active WireGuard session is disconnected and then reconnected.
    // Expected result: disconnectTunnel stops the bridge and clears loopbackBridgeBaseUrl, and reconnectTunnel issues a fresh capability token.
    test('disconnectTunnel_activeSession_rotatesTokenAndStopsBridge', () async {
      final FakeWireguardNativeEngine fakeEngine = FakeWireguardNativeEngine();
      final UserspaceWireguardTunnelService tunnelService =
          UserspaceWireguardTunnelService(
            nativeEngine: fakeEngine,
            endpointResolver: buildStubEndpointResolver(),
          );
      addTearDown(tunnelService.dispose);

      final ObjectResult<WireguardTunnelTelemetry> firstSession =
          await tunnelService.connectTunnel(
            ConnectWireguardTunnelRequest(profile: buildProfile()),
          );
      final String firstBridgeBaseUrl =
          firstSession.data!.loopbackBridgeBaseUrl!;

      final ActionResult disconnectResult = await tunnelService
          .disconnectTunnel(const DisconnectWireguardTunnelRequest());
      expect(disconnectResult.isSuccess, isTrue);
      expect(
        tunnelService.currentTelemetry.status,
        WireguardConnectionStatus.disconnected,
      );
      expect(tunnelService.currentTelemetry.loopbackBridgeBaseUrl, isNull);

      final ObjectResult<WireguardTunnelTelemetry> reconnectedSession =
          await tunnelService.reconnectTunnel(
            ReconnectWireguardTunnelRequest(profile: buildProfile()),
          );
      expect(reconnectedSession.isSuccess, isTrue);
      expect(
        reconnectedSession.data!.loopbackBridgeBaseUrl,
        isNot(equals(firstBridgeBaseUrl)),
      );
    });

    // Context: FfiWireguardNativeEngine points to an absent shared library binary on an unbuilt host.
    // Expected result: connectTunnel fails gracefully with OPENFIN_WIREGUARD_NATIVE_ENGINE_UNAVAILABLE and classifies status as disconnected (not handshakeFailed).
    test(
      'connectTunnel_missingFfiLibrary_returnsNativeEngineUnavailableError',
      () async {
        final FfiWireguardNativeEngine unavailableFfiEngine =
            FfiWireguardNativeEngine(
              overrideLibraryPath:
                  'missing_openfin_wg_netstack_unit_test_binary.dll',
            );
        expect(unavailableFfiEngine.isNativeLibraryAvailable, isFalse);

        final UserspaceWireguardTunnelService tunnelService =
            UserspaceWireguardTunnelService(nativeEngine: unavailableFfiEngine);
        addTearDown(tunnelService.dispose);

        final ObjectResult<WireguardTunnelTelemetry> connectResult =
            await tunnelService.connectTunnel(
              ConnectWireguardTunnelRequest(profile: buildProfile()),
            );

        expect(connectResult.isFailure, isTrue);
        expect(connectResult.status, isNot(ResultStatus.offline));
        expect(
          connectResult.error?.code,
          OpenfinErrorCodes.wireguardNativeEngineUnavailable,
        );
        expect(
          tunnelService.currentTelemetry.status,
          WireguardConnectionStatus.disconnected,
        );
        expect(tunnelService.currentTelemetry.loopbackBridgeBaseUrl, isNull);
      },
    );
  });
}

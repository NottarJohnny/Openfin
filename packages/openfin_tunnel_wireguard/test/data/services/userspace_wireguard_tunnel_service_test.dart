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

    // Context: DDNS hostname resolves to two IP candidates; candidate 1 times out during handshake while candidate 2 completes handshake.
    // Expected result: Stops failed candidate 1, dials candidate 2 with its numeric endpoint, and transitions cleanly to connected.
    test(
      'connectTunnel_ddnsHandshakeTimeoutOnFirstCandidate_fallsBackToSecondCandidate',
      () async {
        final FakeWireguardNativeEngine
        failoverEngine = FakeWireguardNativeEngine(
          startTunnelCallback:
              (
                String uapiConfiguration,
                Map<VpnOriginSlot, String> allowedOriginsBySlot,
              ) async {
                if (uapiConfiguration.contains('endpoint=198.51.100.1:51820')) {
                  return const ObjectResult<
                    WireguardEngineStatsSnapshot
                  >.failure(
                    actionType: ResultActionType.command,
                    status: ResultStatus.offline,
                    error: OpenfinError(
                      code: OpenfinErrorCodes.wireguardHandshakeTimeout,
                      localizationKey: OpenfinErrorLocalizationKeys
                          .wireguardHandshakeTimeout,
                      technicalMessage: 'Candidate 1 handshake timed out.',
                    ),
                  );
                }
                return const ObjectResult<WireguardEngineStatsSnapshot>.success(
                  actionType: ResultActionType.command,
                  data: WireguardEngineStatsSnapshot(
                    lastHandshakeEpochSeconds: 1765910200,
                    rxBytes: 1024,
                    txBytes: 512,
                  ),
                );
              },
        );
        final WireguardEndpointResolver multiCandidateResolver =
            WireguardEndpointResolver(
              dnsLookup: (String host) async => <InternetAddress>[
                InternetAddress('198.51.100.1'),
                InternetAddress('2001:db8::2'),
              ],
            );
        final UserspaceWireguardTunnelService tunnelService =
            UserspaceWireguardTunnelService(
              nativeEngine: failoverEngine,
              endpointResolver: multiCandidateResolver,
            );
        addTearDown(tunnelService.dispose);

        final ObjectResult<WireguardTunnelTelemetry> connectResult =
            await tunnelService.connectTunnel(
              ConnectWireguardTunnelRequest(
                profile: buildProfile(),
                handshakeTimeout: const Duration(seconds: 4),
              ),
            );

        expect(connectResult.isSuccess, isTrue);
        expect(connectResult.data?.status, WireguardConnectionStatus.connected);
        expect(failoverEngine.startCallCount, 2);
        expect(failoverEngine.stopCallCount, 1);
        expect(
          failoverEngine.recordedUapiConfigurations.first,
          contains('endpoint=198.51.100.1:51820'),
        );
        expect(
          failoverEngine.recordedUapiConfigurations.last,
          contains('endpoint=[2001:db8::2]:51820'),
        );
      },
    );

    // Context: WireguardNativeEngine reports supportsNativeLoopbackBridge == true and returns a Go-hosted loopback bridge URL.
    // Expected result: Skips Dart LoopbackCapabilityBridgeServer, adopts nativeLoopbackBridgeBaseUrl verbatim, and delegates updateAllowedOrigins and notifyNetworkChanged directly to the native engine.
    test(
      'connectTunnel_nativeLoopbackBridgeSupported_usesNativeUrlAndDelegatesOriginAndNetworkCalls',
      () async {
        const String nativeBridgeUrl =
            'http://127.0.0.1:54321/openfin-wg/native-token-abc';
        final FakeWireguardNativeEngine nativeBridgeEngine =
            FakeWireguardNativeEngine(
              supportsNativeLoopbackBridge: true,
              startResult:
                  const ObjectResult<WireguardEngineStatsSnapshot>.success(
                    actionType: ResultActionType.command,
                    data: WireguardEngineStatsSnapshot(
                      lastHandshakeEpochSeconds: 1765910100,
                      rxBytes: 4096,
                      txBytes: 2048,
                      nativeLoopbackBridgeBaseUrl: nativeBridgeUrl,
                    ),
                  ),
            );
        final UserspaceWireguardTunnelService tunnelService =
            UserspaceWireguardTunnelService(
              nativeEngine: nativeBridgeEngine,
              endpointResolver: buildStubEndpointResolver(),
            );
        addTearDown(tunnelService.dispose);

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
        expect(connectResult.data?.loopbackBridgeBaseUrl, nativeBridgeUrl);
        expect(
          nativeBridgeEngine.lastAllowedOriginsBySlot,
          const <VpnOriginSlot, String>{
            VpnOriginSlot.jellyfin: 'http://10.8.0.1:8096',
          },
        );

        final ObjectResult<WireguardTunnelTelemetry> updateResult =
            await tunnelService.updateAllowedOrigins(
              UpdateWireguardAllowedOriginsRequest(
                allowedOriginsBySlot: const <VpnOriginSlot, String>{
                  VpnOriginSlot.jellyfin: 'http://10.8.0.1:8096',
                  VpnOriginSlot.seerr: 'http://10.8.0.1:5055',
                },
              ),
            );
        expect(updateResult.isSuccess, isTrue);
        expect(nativeBridgeEngine.updateAllowedOriginsCallCount, 1);
        expect(
          nativeBridgeEngine.lastAllowedOriginsBySlot[VpnOriginSlot.seerr],
          'http://10.8.0.1:5055',
        );

        final ObjectResult<WireguardTunnelTelemetry> roamingResult =
            await tunnelService.notifyNetworkChanged(
              const NotifyWireguardNetworkChangedRequest(
                reason: 'network_roaming',
              ),
            );
        expect(roamingResult.isSuccess, isTrue);
        expect(nativeBridgeEngine.notifyNetworkChangedCallCount, 1);
        expect(roamingResult.data?.loopbackBridgeBaseUrl, nativeBridgeUrl);
        expect(roamingResult.data?.rxBytes, 16384);
        expect(roamingResult.data?.txBytes, 8192);
      },
    );
  });
}

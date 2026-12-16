import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('NetworkTransportEndpointResolverTest', () {
    const String validBridgeToken =
        '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
    const String validBridgeBaseUrl =
        'http://127.0.0.1:54321/t/$validBridgeToken';

    WireguardTunnelTelemetry buildConnectedTelemetry({
      Map<VpnOriginSlot, String> registeredOrigins =
          const <VpnOriginSlot, String>{
            VpnOriginSlot.jellyfin: 'http://10.8.0.1:8096',
            VpnOriginSlot.seerr: 'https://seerr.internal:8443',
          },
    }) {
      return WireguardTunnelTelemetry(
        status: WireguardConnectionStatus.connected,
        profileName: 'Home VPN',
        peerEndpoint: 'vpn.example.com:51820',
        clientTunnelAddresses: const <String>['10.8.0.2/32'],
        lastHandshakeAtUtc: DateTime.utc(2026, 12, 16, 18, 30),
        rxBytes: 4096,
        txBytes: 2048,
        loopbackBridgeBaseUrl: validBridgeBaseUrl,
        registeredOriginsBySlot: registeredOrigins,
      );
    }

    // Context: Effective transport mode is Web (Direct HTTPS) with both HTTPS and cleartext HTTP logical URLs.
    // Expected result: HTTPS base URLs normalize cleanly while cleartext HTTP logical URLs fail closed to null.
    test('resolveWireBaseUrl_webMode_enforcesHttpsAndRejectsHttp', () {
      expect(
        NetworkTransportEndpointResolver.resolveWireBaseUrl(
          effectiveMode: NetworkTransportMode.web,
          slot: VpnOriginSlot.jellyfin,
          logicalServerUrl: 'https://jellyfin.example.com/jellyfin/',
          telemetry: WireguardTunnelTelemetry.unconfigured,
        ),
        'https://jellyfin.example.com/jellyfin',
      );

      expect(
        NetworkTransportEndpointResolver.resolveWireBaseUrl(
          effectiveMode: NetworkTransportMode.web,
          slot: VpnOriginSlot.jellyfin,
          logicalServerUrl: 'http://10.8.0.1:8096',
          telemetry: buildConnectedTelemetry(),
        ),
        isNull,
      );
    });

    // Context: VPN mode is connected with a verified handshake, registered origin slots, and an optional reverse-proxy subpath.
    // Expected result: Resolves to the verified 127.0.0.1 capability-bridge wire URL while preserving subpaths and redacting telemetry toString().
    test(
      'resolveWireBaseUrl_vpnModeConnectedAndAllowlisted_returnsLoopbackWireUrl',
      () {
        final WireguardTunnelTelemetry telemetry = buildConnectedTelemetry();

        expect(
          NetworkTransportEndpointResolver.resolveWireBaseUrl(
            effectiveMode: NetworkTransportMode.vpn,
            slot: VpnOriginSlot.jellyfin,
            logicalServerUrl: 'http://10.8.0.1:8096/jellyfin/',
            telemetry: telemetry,
          ),
          '$validBridgeBaseUrl/jellyfin/jellyfin',
        );

        expect(
          NetworkTransportEndpointResolver.resolveWireBaseUrl(
            effectiveMode: NetworkTransportMode.vpn,
            slot: VpnOriginSlot.seerr,
            logicalServerUrl: 'https://seerr.internal:8443/',
            telemetry: telemetry,
          ),
          '$validBridgeBaseUrl/seerr',
        );

        expect(telemetry.toString(), isNot(contains(validBridgeToken)));
        expect(
          telemetry.toString(),
          contains(OpenfinServerUrlValidator.redactedBridgeTokenPlaceholder),
        );
      },
    );

    // Context: VPN mode is active while the tunnel is disconnected, missing a verified handshake, or missing a matching registered origin.
    // Expected result: resolveWireBaseUrl returns null in every unverified state so zero requests leak onto raw OS sockets.
    test(
      'resolveWireBaseUrl_vpnModeNotConnectedOrUnregisteredOrigin_returnsNull',
      () {
        final WireguardTunnelTelemetry connected = buildConnectedTelemetry();

        for (final WireguardTunnelTelemetry unverifiedTelemetry
            in <WireguardTunnelTelemetry>[
              WireguardTunnelTelemetry.unconfigured,
              connected.copyWith(status: WireguardConnectionStatus.connecting),
              connected.copyWith(
                status: WireguardConnectionStatus.handshakeFailed,
              ),
              connected.copyWith(clearLastHandshake: true),
              connected.copyWith(clearLoopbackBridgeBaseUrl: true),
              connected.copyWith(
                registeredOriginsBySlot: const <VpnOriginSlot, String>{
                  VpnOriginSlot.jellyfin: 'http://10.8.0.99:8096',
                },
              ),
            ]) {
          expect(
            NetworkTransportEndpointResolver.resolveWireBaseUrl(
              effectiveMode: NetworkTransportMode.vpn,
              slot: VpnOriginSlot.jellyfin,
              logicalServerUrl: 'http://10.8.0.1:8096',
              telemetry: unverifiedTelemetry,
            ),
            isNull,
            reason: '${unverifiedTelemetry.status}',
          );
        }
      },
    );
  });
}

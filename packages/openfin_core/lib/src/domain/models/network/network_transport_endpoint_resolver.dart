import '../credentials/openfin_server_url_validator.dart';
import 'ip_cidr_block.dart';
import 'network_transport_mode.dart';
import 'vpn_origin_slot.dart';
import 'wireguard_tunnel_telemetry.dart';

/// Pure-Dart fail-closed wire URL resolver mapping a connector's logical server
/// URLs, active [NetworkTransportMode], and [WireguardTunnelTelemetry] into the
/// concrete wire base URL used by `Dio`, `ImageProvider`, and `openfin_player`.
///
/// ### Fail-Closed Guarantee (`ADR-0013`)
/// When [effectiveMode] is [NetworkTransportMode.vpn], [resolveWireBaseUrl]
/// returns `null` (blocking 100% of outbound network requests) unless:
/// 1. [logicalServerUrl] is a valid VPN-mode URL,
/// 2. [telemetry] reports a verified `Noise_IKpsk2` handshake
///    ([WireguardTunnelTelemetry.hasVerifiedConnection] is `true`), AND
/// 3. The server's canonical `scheme://host[:port]` origin is currently
///    registered on the loopback capability bridge for [slot].
abstract final class NetworkTransportEndpointResolver {
  /// Resolves the concrete wire base URL for [slot] under [effectiveMode], or
  /// returns `null` when unconfigured or blocked by the fail-closed VPN gate.
  static String? resolveWireBaseUrl({
    required NetworkTransportMode effectiveMode,
    required VpnOriginSlot slot,
    required String? logicalServerUrl,
    required WireguardTunnelTelemetry telemetry,
    Iterable<IpCidrBlock> allowedIpBlocks = const <IpCidrBlock>[],
  }) {
    if (logicalServerUrl == null || logicalServerUrl.trim().isEmpty) {
      return null;
    }

    if (effectiveMode == NetworkTransportMode.web) {
      return OpenfinServerUrlValidator.tryNormalizeBaseUrl(logicalServerUrl);
    }

    // VPN Mode: enforce strict fail-closed verification before emitting a
    // loopback capability-bridge URL.
    if (!telemetry.hasVerifiedConnection) {
      return null;
    }

    final String? normalizedVpnUrl =
        OpenfinServerUrlValidator.tryNormalizeVpnServerUrl(
          logicalServerUrl,
          allowedIpBlocks: allowedIpBlocks,
        );
    if (normalizedVpnUrl == null) {
      return null;
    }

    final String? expectedOrigin =
        OpenfinServerUrlValidator.extractCanonicalOrigin(normalizedVpnUrl);
    final String? registeredOrigin = telemetry.registeredOriginsBySlot[slot];
    final String? bridgeBaseUrl = telemetry.loopbackBridgeBaseUrl;
    if (expectedOrigin == null ||
        registeredOrigin != expectedOrigin ||
        bridgeBaseUrl == null) {
      return null;
    }

    String trimmedBridgeBase = bridgeBaseUrl.trim();
    while (trimmedBridgeBase.endsWith('/')) {
      trimmedBridgeBase = trimmedBridgeBase.substring(
        0,
        trimmedBridgeBase.length - 1,
      );
    }

    // Preserve any reverse-proxy subpath configured on the logical VPN URL
    // (for example, `https://media.internal/jellyfin` -> subpath `/jellyfin` ->
    // `http://127.0.0.1:<port>/t/<token>/jellyfin/jellyfin`).
    final Uri parsedLogicalUri = Uri.parse(normalizedVpnUrl);
    String reverseProxySubpath = parsedLogicalUri.path;
    while (reverseProxySubpath.endsWith('/')) {
      reverseProxySubpath = reverseProxySubpath.substring(
        0,
        reverseProxySubpath.length - 1,
      );
    }
    if (reverseProxySubpath.isNotEmpty &&
        !reverseProxySubpath.startsWith('/')) {
      reverseProxySubpath = '/$reverseProxySubpath';
    }

    final String candidateWireUrl =
        '$trimmedBridgeBase/${slot.pathSegment}$reverseProxySubpath';
    return OpenfinServerUrlValidator.tryNormalizeWireBaseUrl(candidateWireUrl);
  }
}

/// Pure-Dart loopback host matcher and HTTP proxy bypass directive resolver.
///
/// ### Why This Exists (`ADR-0013` / Issue #54)
/// On residential and corporate Wi-Fi networks that advertise an OS HTTP proxy
/// (or PAC script), Dart's `HttpClient` / `Dio` and Flutter's `NetworkImage`
/// forward requests to the configured proxy by default — including requests
/// targeting Openfin's local `127.0.0.1:<ephemeral_port>` WireGuard capability
/// bridge. Forwarding loopback URLs through an external LAN/Wi-Fi proxy both
/// breaks VPN mode and risks leaking the per-session capability token.
///
/// Resolving loopback hosts strictly to [directProxyDirective] (`'DIRECT'`)
/// guarantees every WireGuard capability-bridge request stays on host loopback.
abstract final class LoopbackProxyBypassRules {
  /// Standard `HttpClient.findProxy` directive bypassing any OS-level proxy.
  static const String directProxyDirective = 'DIRECT';

  /// Canonical IPv4 loopback address literal.
  static const String ipv4LoopbackHost = '127.0.0.1';

  /// Canonical IPv6 loopback address literal.
  static const String ipv6LoopbackHost = '::1';

  /// Canonical loopback hostname.
  static const String localhostName = 'localhost';

  /// Returns `true` when [host] identifies a host loopback endpoint
  /// (`127.0.0.1`, any `127.0.0.0/8` IPv4 literal, `localhost`, or `::1` /
  /// `[::1]`).
  static bool isLoopbackHost(String host) {
    final String trimmedHost = host.trim().toLowerCase();
    if (trimmedHost.isEmpty) {
      return false;
    }

    final String normalizedHost =
        trimmedHost.startsWith('[') && trimmedHost.endsWith(']')
        ? trimmedHost.substring(1, trimmedHost.length - 1)
        : trimmedHost;

    if (normalizedHost == localhostName ||
        normalizedHost == ipv4LoopbackHost ||
        normalizedHost == ipv6LoopbackHost) {
      return true;
    }

    return _isIpv4LoopbackLiteral(normalizedHost);
  }

  /// Returns `true` when [uri]'s host identifies a host loopback endpoint.
  static bool isLoopbackUri(Uri uri) => isLoopbackHost(uri.host);

  /// Resolves the `HttpClient.findProxy` directive for [uri].
  ///
  /// Always returns [directProxyDirective] (`'DIRECT'`) for loopback URIs so
  /// WireGuard capability-bridge traffic never transits an OS Wi-Fi proxy. For
  /// non-loopback URIs, delegates to [fallbackProxyResolver] when supplied
  /// (for example `HttpClient.findProxyFromEnvironment`), or falls back to
  /// [directProxyDirective].
  static String resolveProxyDirective(
    Uri uri, {
    String Function(Uri uri)? fallbackProxyResolver,
  }) {
    if (isLoopbackUri(uri)) {
      return directProxyDirective;
    }
    if (fallbackProxyResolver != null) {
      return fallbackProxyResolver(uri);
    }
    return directProxyDirective;
  }

  static bool _isIpv4LoopbackLiteral(String normalizedHost) {
    final List<String> octets = normalizedHost.split('.');
    if (octets.length != 4) {
      return false;
    }
    for (int index = 0; index < octets.length; index++) {
      final int? parsedOctet = int.tryParse(octets[index]);
      if (parsedOctet == null || parsedOctet < 0 || parsedOctet > 255) {
        return false;
      }
      if (index == 0 && parsedOctet != 127) {
        return false;
      }
    }
    return true;
  }
}

import 'package:meta/meta.dart';
import 'package:openfin_core/openfin_core.dart';

/// Immutable allowlisted upstream server origin (`scheme://host[:port]`) bound
/// to a specific [VpnOriginSlot] (`jellyfin` or `seerr`) on the loopback
/// capability bridge.
@immutable
final class LoopbackOriginTarget {
  /// Creates an immutable [LoopbackOriginTarget].
  const LoopbackOriginTarget({
    required this.slot,
    required this.scheme,
    required this.host,
    required this.port,
    required this.canonicalOrigin,
  });

  /// Named loopback origin slot (`jellyfin` or `seerr`).
  final VpnOriginSlot slot;

  /// Lowercase upstream URL scheme (`https` or `http`).
  final String scheme;

  /// Lowercase upstream hostname or IP literal (without `[...]` brackets).
  final String host;

  /// Effective upstream TCP port (`1..65535`).
  final int port;

  /// Canonical `scheme://host[:port]` string omitting default `:443`/`:80`
  /// ports and wrapping IPv6 hosts in `[...]`.
  final String canonicalOrigin;

  /// Parses and validates [serverOrOriginUrl] as a VPN-allowlisted upstream
  /// target for [slot], returning `null` if [serverOrOriginUrl] is not a valid
  /// VPN server URL (`https://` or private-subnet/tunnel-DNS `http://`).
  static LoopbackOriginTarget? tryFromServerUrl({
    required VpnOriginSlot slot,
    required String serverOrOriginUrl,
    Iterable<IpCidrBlock> allowedIpBlocks = const <IpCidrBlock>[],
  }) {
    final String? normalizedUrl =
        OpenfinServerUrlValidator.tryNormalizeVpnServerUrl(
          serverOrOriginUrl,
          allowedIpBlocks: allowedIpBlocks,
        );
    if (normalizedUrl == null) {
      return null;
    }

    final String? canonicalOrigin =
        OpenfinServerUrlValidator.extractCanonicalOrigin(normalizedUrl);
    final Uri? parsedUri = Uri.tryParse(normalizedUrl);
    if (canonicalOrigin == null || parsedUri == null) {
      return null;
    }

    final String scheme = parsedUri.scheme.toLowerCase();
    final int effectivePort = parsedUri.hasPort
        ? parsedUri.port
        : (scheme == 'https' ? 443 : 80);

    return LoopbackOriginTarget(
      slot: slot,
      scheme: scheme,
      host: parsedUri.host.toLowerCase(),
      port: effectivePort,
      canonicalOrigin: canonicalOrigin,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is LoopbackOriginTarget &&
        other.slot == slot &&
        other.scheme == scheme &&
        other.host == host &&
        other.port == port &&
        other.canonicalOrigin == canonicalOrigin;
  }

  @override
  int get hashCode => Object.hash(slot, scheme, host, port, canonicalOrigin);

  @override
  String toString() =>
      'LoopbackOriginTarget(slot: $slot, canonicalOrigin: $canonicalOrigin)';
}

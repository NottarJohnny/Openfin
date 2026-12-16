/// User-selectable network transport mode governing how Openfin reaches
/// configured Jellyfin and Seerr servers.
enum NetworkTransportMode {
  /// Standard direct `https://` connections over the host OS network stack with
  /// valid public CA TLS certificates.
  web('web'),

  /// Fail-closed encrypted userspace WireGuard tunnel (`wireguard-go` +
  /// `gVisor netstack`) accessed exclusively through Openfin's authenticated
  /// `127.0.0.1` loopback capability bridge.
  vpn('vpn');

  const NetworkTransportMode(this.storageValue);

  /// Canonical persistence token written to `LocalKeyValueStore`.
  final String storageValue;

  /// Parses [rawValue] into a [NetworkTransportMode], returning `null` when
  /// [rawValue] does not match a known transport mode.
  static NetworkTransportMode? tryFromStorageValue(String rawValue) {
    final String normalizedValue = rawValue.trim().toLowerCase();
    for (final NetworkTransportMode candidate in NetworkTransportMode.values) {
      if (candidate.storageValue == normalizedValue) {
        return candidate;
      }
    }
    return null;
  }
}

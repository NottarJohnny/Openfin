import 'package:meta/meta.dart';

/// Immutable `[Peer]` block of a standard `wg-quick` compatible WireGuard
/// tunnel profile.
///
/// ### Security Invariant
/// - [toString] masks any non-null [presharedKey] as [redactedSecretPlaceholder]
///   (`<redacted>`) so symmetric PSK secrets never leak into logs or test diffs.
@immutable
final class WireguardPeerConfig {
  /// Creates an immutable [WireguardPeerConfig].
  WireguardPeerConfig({
    required this.publicKey,
    required this.endpoint,
    required Iterable<String> allowedIps,
    this.presharedKey,
    this.persistentKeepaliveSeconds,
  }) : allowedIps = List<String>.unmodifiable(allowedIps);

  /// Maximum allowed `PersistentKeepalive` interval in seconds (`65535`).
  static const int maximumPersistentKeepaliveSeconds = 65535;

  /// Placeholder emitted in [toString] instead of a non-null [presharedKey].
  static const String redactedSecretPlaceholder = '<redacted>';

  /// Base64-encoded 32-byte Curve25519 public key of the remote WireGuard peer.
  final String publicKey;

  /// Optional base64-encoded 32-byte symmetric pre-shared key (`PresharedKey`)
  /// providing post-quantum symmetric resistance (strictly secret).
  final String? presharedKey;

  /// UDP `host:port` endpoint of the remote WireGuard server (for example,
  /// `vpn.example.com:51820` or `[2001:db8::1]:51820`).
  final String endpoint;

  /// IPv4/IPv6 CIDR blocks routed into this WireGuard peer (`AllowedIPs`).
  final List<String> allowedIps;

  /// Optional NAT-traversal keepalive interval in seconds (`0..65535`).
  final int? persistentKeepaliveSeconds;

  /// Returns `true` when a non-empty symmetric [presharedKey] is configured.
  bool get hasPresharedKey =>
      presharedKey != null && presharedKey!.trim().isNotEmpty;

  /// Returns a copy of this `[Peer]` configuration with any provided fields
  /// replaced.
  WireguardPeerConfig copyWith({
    String? publicKey,
    String? presharedKey,
    bool clearPresharedKey = false,
    String? endpoint,
    Iterable<String>? allowedIps,
    int? persistentKeepaliveSeconds,
    bool clearPersistentKeepalive = false,
  }) {
    return WireguardPeerConfig(
      publicKey: publicKey ?? this.publicKey,
      presharedKey: clearPresharedKey
          ? null
          : (presharedKey ?? this.presharedKey),
      endpoint: endpoint ?? this.endpoint,
      allowedIps: allowedIps ?? this.allowedIps,
      persistentKeepaliveSeconds: clearPersistentKeepalive
          ? null
          : (persistentKeepaliveSeconds ?? this.persistentKeepaliveSeconds),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! WireguardPeerConfig ||
        other.publicKey != publicKey ||
        other.presharedKey != presharedKey ||
        other.endpoint != endpoint ||
        other.persistentKeepaliveSeconds != persistentKeepaliveSeconds ||
        other.allowedIps.length != allowedIps.length) {
      return false;
    }
    for (int index = 0; index < allowedIps.length; index++) {
      if (other.allowedIps[index] != allowedIps[index]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    publicKey,
    presharedKey,
    endpoint,
    Object.hashAll(allowedIps),
    persistentKeepaliveSeconds,
  );

  @override
  String toString() {
    final String formattedPresharedKey = hasPresharedKey
        ? redactedSecretPlaceholder
        : 'null';
    return 'WireguardPeerConfig('
        'publicKey: $publicKey, '
        'presharedKey: $formattedPresharedKey, '
        'endpoint: $endpoint, '
        'allowedIps: $allowedIps, '
        'persistentKeepaliveSeconds: $persistentKeepaliveSeconds'
        ')';
  }
}

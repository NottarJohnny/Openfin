import 'package:meta/meta.dart';

/// Immutable IPv4 (`32`-bit) or IPv6 (`128`-bit) CIDR network block used to
/// validate WireGuard `[Interface] Address` and `[Peer] AllowedIPs` entries and
/// evaluate bitwise subnet membership in pure Dart.
@immutable
final class IpCidrBlock {
  /// Creates an immutable [IpCidrBlock] from big-endian network [addressBytes]
  /// (`4` bytes for IPv4 or `16` bytes for IPv6), [prefixLength], and
  /// normalized [canonicalText].
  IpCidrBlock({
    required Iterable<int> addressBytes,
    required this.prefixLength,
    required this.canonicalText,
  }) : addressBytes = List<int>.unmodifiable(addressBytes);

  /// Big-endian network address octets (`4` octets for IPv4, `16` for IPv6).
  final List<int> addressBytes;

  /// Number of leading network prefix bits (`0..32` for IPv4, `0..128` for IPv6).
  final int prefixLength;

  /// Canonical human-readable CIDR notation (for example, `10.8.0.0/24` or
  /// `fd42:42:42::2/64`).
  final String canonicalText;

  /// Returns `true` when this block represents an IPv4 CIDR (`32`-bit address).
  bool get isIpv4 => addressBytes.length == 4;

  /// Returns `true` when this block represents an IPv6 CIDR (`128`-bit address).
  bool get isIpv6 => addressBytes.length == 16;

  /// Returns `true` when this block is a full-tunnel wildcard default route
  /// (`0.0.0.0/0` or `::/0`).
  ///
  /// Wildcard default routes are intentionally excluded when checking whether a
  /// cleartext `http://` server IP was explicitly allowlisted inside VPN mode.
  bool get isWildcardDefaultRoute => prefixLength == 0;

  /// Returns `true` when [candidateAddressBytes] belongs to the same IP family
  /// and shares the leading [prefixLength] bits with [addressBytes].
  bool containsAddress(List<int> candidateAddressBytes) {
    if (candidateAddressBytes.length != addressBytes.length) {
      return false;
    }
    if (prefixLength <= 0) {
      return true;
    }

    final int fullOctetCount = prefixLength ~/ 8;
    final int trailingBitCount = prefixLength % 8;

    for (int index = 0; index < fullOctetCount; index++) {
      if ((candidateAddressBytes[index] & 0xFF) !=
          (addressBytes[index] & 0xFF)) {
        return false;
      }
    }

    if (trailingBitCount > 0) {
      // Construct a big-endian bitmask keeping the top `trailingBitCount` bits
      // of the boundary octet (e.g., `/12` -> `trailingBitCount = 4` -> `0xF0`).
      final int boundaryMask = (0xFF << (8 - trailingBitCount)) & 0xFF;
      if ((candidateAddressBytes[fullOctetCount] & boundaryMask) !=
          (addressBytes[fullOctetCount] & boundaryMask)) {
        return false;
      }
    }

    return true;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! IpCidrBlock ||
        other.prefixLength != prefixLength ||
        other.canonicalText != canonicalText ||
        other.addressBytes.length != addressBytes.length) {
      return false;
    }
    for (int index = 0; index < addressBytes.length; index++) {
      if (other.addressBytes[index] != addressBytes[index]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode =>
      Object.hash(prefixLength, canonicalText, Object.hashAll(addressBytes));

  @override
  String toString() => canonicalText;
}

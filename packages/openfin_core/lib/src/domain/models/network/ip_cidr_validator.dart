import 'ip_cidr_block.dart';

/// Pure-Dart IPv4/IPv6 literal, CIDR block, and VPN private-subnet target
/// validator.
///
/// Uses `dart:core`'s `Uri.parseIPv4Address` and `Uri.parseIPv6Address` so
/// `openfin_core` remains 100% platform-independent without importing `dart:io`.
abstract final class IpCidrValidator {
  static const int _ipv4BitLength = 32;
  static const int _ipv6BitLength = 128;
  static const int _maxDnsHostnameLength = 253;
  static final RegExp _digitsOnlyPattern = RegExp(r'^\d+$');
  static final RegExp _dnsLabelPattern = RegExp(
    r'^[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?$',
  );

  /// Recognized private/internal DNS suffixes permitted for tunnel-internal
  /// DNS resolution over encrypted WireGuard `netstack` without exposing public
  /// internet domains to cleartext `http://`.
  static const Set<String> _privateInternalDnsSuffixes = <String>{
    '.lan',
    '.local',
    '.internal',
    '.home',
    '.arpa',
    '.intranet',
    '.corp',
    '.priv',
    '.private',
    '.vpn',
    '.wg',
    '.localdomain',
    '.box',
    '.test',
  };

  /// Pre-parsed RFC 1918 (`10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`),
  /// CGNAT/VPN (`100.64.0.0/10`), and IPv6 ULA (`fc00::/7`) private blocks.
  static final List<IpCidrBlock> _privateAndVpnCidrBlocks =
      List<IpCidrBlock>.unmodifiable(<IpCidrBlock>[
        tryParseCidr('10.0.0.0/8')!,
        tryParseCidr('172.16.0.0/12')!,
        tryParseCidr('192.168.0.0/16')!,
        tryParseCidr('100.64.0.0/10')!,
        tryParseCidr('fc00::/7')!,
      ]);

  /// Splits a comma-separated WireGuard configuration field (such as `Address`,
  /// `DNS`, or `AllowedIPs`) into trimmed non-empty tokens.
  static List<String> splitCommaSeparatedTokens(String rawField) {
    return rawField
        .split(',')
        .map((String item) => item.trim())
        .where((String item) => item.isNotEmpty)
        .toList(growable: false);
  }

  /// Parses [rawAddress] as an IPv4 (`4` bytes) or IPv6 (`16` bytes) literal.
  ///
  /// When [allowBracketedIpv6] is `true`, a single pair of surrounding `[...]`
  /// brackets (as used in URL authorities) is accepted for IPv6 literals.
  /// Returns `null` if [rawAddress] is not a valid IP literal.
  static List<int>? tryParseIpAddressBytes(
    String rawAddress, {
    bool allowBracketedIpv6 = false,
  }) {
    String candidate = rawAddress.trim();
    if (candidate.isEmpty) {
      return null;
    }

    if (candidate.startsWith('[') || candidate.endsWith(']')) {
      if (!allowBracketedIpv6 ||
          !candidate.startsWith('[') ||
          !candidate.endsWith(']')) {
        return null;
      }
      candidate = candidate.substring(1, candidate.length - 1);
      if (candidate.isEmpty || !candidate.contains(':')) {
        return null;
      }
      try {
        return List<int>.unmodifiable(Uri.parseIPv6Address(candidate));
      } on FormatException {
        return null;
      }
    }

    if (candidate.contains(':')) {
      try {
        return List<int>.unmodifiable(Uri.parseIPv6Address(candidate));
      } on FormatException {
        return null;
      }
    }

    try {
      return List<int>.unmodifiable(Uri.parseIPv4Address(candidate));
    } on FormatException {
      return null;
    }
  }

  /// Normalizes [rawAddress] into a canonical IPv4 or lowercase IPv6 literal,
  /// returning `null` if [rawAddress] is not a valid IP address.
  static String? tryNormalizeIpAddress(String rawAddress) {
    final String trimmed = rawAddress.trim();
    final List<int>? bytes = tryParseIpAddressBytes(trimmed);
    if (bytes == null) {
      return null;
    }
    if (bytes.length == 4) {
      return bytes.join('.');
    }
    return trimmed.toLowerCase();
  }

  /// Returns `true` when [rawAddress] is a valid unbracketed IPv4 or IPv6
  /// literal.
  static bool isValidIpAddress(String rawAddress) {
    return tryParseIpAddressBytes(rawAddress) != null;
  }

  /// Parses [rawCidr] (`<ip>/<prefixLength>`) into an [IpCidrBlock], returning
  /// `null` when either the IP literal or prefix length is invalid.
  static IpCidrBlock? tryParseCidr(String rawCidr) {
    final String trimmed = rawCidr.trim();
    if (trimmed.isEmpty) {
      return null;
    }

    final List<String> segments = trimmed.split('/');
    if (segments.length != 2) {
      return null;
    }

    final String ipSegment = segments[0].trim();
    final String prefixSegment = segments[1].trim();
    if (ipSegment.isEmpty ||
        prefixSegment.isEmpty ||
        !_digitsOnlyPattern.hasMatch(prefixSegment)) {
      return null;
    }

    final List<int>? addressBytes = tryParseIpAddressBytes(ipSegment);
    final int? prefixLength = int.tryParse(prefixSegment);
    if (addressBytes == null || prefixLength == null) {
      return null;
    }

    final int maxPrefixLength = addressBytes.length == 4
        ? _ipv4BitLength
        : _ipv6BitLength;
    if (prefixLength < 0 || prefixLength > maxPrefixLength) {
      return null;
    }

    final String canonicalIp = addressBytes.length == 4
        ? addressBytes.join('.')
        : ipSegment.toLowerCase();

    return IpCidrBlock(
      addressBytes: addressBytes,
      prefixLength: prefixLength,
      canonicalText: '$canonicalIp/$prefixLength',
    );
  }

  /// Parses a non-empty list of CIDR strings into [IpCidrBlock] instances,
  /// returning `null` if [rawCidrs] is empty or any item is invalid.
  static List<IpCidrBlock>? tryParseCidrList(Iterable<String> rawCidrs) {
    final List<IpCidrBlock> parsedBlocks = <IpCidrBlock>[];
    for (final String rawCidr in rawCidrs) {
      final IpCidrBlock? block = tryParseCidr(rawCidr);
      if (block == null) {
        return null;
      }
      parsedBlocks.add(block);
    }
    if (parsedBlocks.isEmpty) {
      return null;
    }
    return List<IpCidrBlock>.unmodifiable(parsedBlocks);
  }

  /// Returns `true` when [addressBytes] represents an IPv4 (`127.0.0.0/8`),
  /// IPv6 (`::1`), or IPv4-mapped (`::ffff:127.0.0.0/104`) loopback address.
  static bool isLoopbackIpBytes(List<int> addressBytes) {
    if (addressBytes.length == 4) {
      return addressBytes[0] == 127;
    }
    if (addressBytes.length == 16) {
      bool leadingTenZero = true;
      for (int index = 0; index < 10; index++) {
        if (addressBytes[index] != 0) {
          leadingTenZero = false;
          break;
        }
      }
      // Native IPv6 loopback `::1`.
      if (leadingTenZero &&
          addressBytes[10] == 0 &&
          addressBytes[11] == 0 &&
          addressBytes[12] == 0 &&
          addressBytes[13] == 0 &&
          addressBytes[14] == 0 &&
          addressBytes[15] == 1) {
        return true;
      }
      // IPv4-mapped IPv6 loopback `::ffff:127.x.x.x`.
      if (leadingTenZero &&
          addressBytes[10] == 0xFF &&
          addressBytes[11] == 0xFF &&
          addressBytes[12] == 127) {
        return true;
      }
    }
    return false;
  }

  /// Returns `true` when [addressBytes] is a 4-byte IPv4 address belonging
  /// strictly to RFC 1918 private LAN ranges (`10.0.0.0/8`, `172.16.0.0/12`,
  /// `192.168.0.0/16`).
  ///
  /// Explicitly rejects loopback (`127/8`), link-local (`169.254/16`), CGNAT
  /// (`100.64/10`), public IPv4 addresses, and IPv6 addresses so LAN Cast relay
  /// binding and receiver source verification stay strictly confined to private
  /// RFC 1918 LANs.
  static bool isRfc1918Ipv4Bytes(List<int> addressBytes) {
    if (addressBytes.length != 4) {
      return false;
    }
    final int firstOctet = addressBytes[0];
    final int secondOctet = addressBytes[1];
    if (firstOctet == 10) {
      return true;
    }
    if (firstOctet == 172 && secondOctet >= 16 && secondOctet <= 31) {
      return true;
    }
    if (firstOctet == 192 && secondOctet == 168) {
      return true;
    }
    return false;
  }

  /// Returns `true` when [rawAddress] parses as a canonical IPv4 literal inside
  /// RFC 1918 private LAN ranges (`10.0.0.0/8`, `172.16.0.0/12`,
  /// `192.168.0.0/16`).
  static bool isRfc1918Ipv4Address(String rawAddress) {
    final List<int>? parsedBytes = tryParseIpAddressBytes(rawAddress);
    if (parsedBytes == null) {
      return false;
    }
    return isRfc1918Ipv4Bytes(parsedBytes);
  }

  /// Returns `true` when [addressBytes] falls inside RFC 1918 private IPv4
  /// (`10/8`, `172.16/12`, `192.168/16`), CGNAT/VPN IPv4 (`100.64/10`), or IPv6
  /// Unique Local Addresses (`fc00::/7`).
  static bool isPrivateOrCgnatOrUlaIpBytes(List<int> addressBytes) {
    for (final IpCidrBlock privateBlock in _privateAndVpnCidrBlocks) {
      if (privateBlock.containsAddress(addressBytes)) {
        return true;
      }
    }
    return false;
  }

  /// Returns `true` when [rawHost] is a syntactically valid RFC 1123 DNS
  /// hostname (and not an IP literal).
  static bool isValidDnsHostname(String rawHost) {
    final String trimmed = rawHost.trim();
    if (trimmed.isEmpty ||
        trimmed.length > _maxDnsHostnameLength ||
        tryParseIpAddressBytes(trimmed, allowBracketedIpv6: true) != null) {
      return false;
    }

    final List<String> labels = trimmed.split('.');
    for (final String label in labels) {
      if (!_dnsLabelPattern.hasMatch(label)) {
        return false;
      }
    }

    // Reject multi-label hosts whose final TLD label is purely numeric (e.g.,
    // malformed IPv4 typos such as `10.8.0.999`).
    if (labels.length > 1 && _digitsOnlyPattern.hasMatch(labels.last)) {
      return false;
    }

    return true;
  }

  /// Evaluates whether [rawHost] is permitted as a cleartext `http://` server
  /// target inside Openfin's encrypted userspace WireGuard tunnel (`ADR-0013`).
  ///
  /// Permitted targets:
  /// 1. RFC 1918 (`10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`), CGNAT/VPN
  ///    (`100.64.0.0/10`), and IPv6 ULA (`fc00::/7`) IP literals.
  /// 2. Explicit non-loopback IP literals falling inside a **non-wildcard**
  ///    block (`!= 0.0.0.0/0` and `!= ::/0`) in [allowedIpBlocks].
  /// 3. Single-label internal hostnames (e.g., `jellyfin`) or private/internal
  ///    DNS hostnames (e.g., `jellyfin.lan`, `seerr.internal`, `media.vpn`)
  ///    resolved inside `gVisor netstack` via `[Interface] DNS`.
  ///
  /// Loopback hosts (`localhost`, `127.0.0.0/8`, `::1`) and public internet
  /// IPs/domains are strictly rejected.
  static bool isAllowedPrivateOrVpnCleartextHost(
    String rawHost, {
    Iterable<IpCidrBlock> allowedIpBlocks = const <IpCidrBlock>[],
  }) {
    final String trimmed = rawHost.trim();
    if (trimmed.isEmpty) {
      return false;
    }

    final List<int>? parsedIpBytes = tryParseIpAddressBytes(
      trimmed,
      allowBracketedIpv6: true,
    );
    if (parsedIpBytes != null) {
      if (isLoopbackIpBytes(parsedIpBytes)) {
        return false;
      }
      if (isPrivateOrCgnatOrUlaIpBytes(parsedIpBytes)) {
        return true;
      }
      // WHY: Full-tunnel wildcard routes (`0.0.0.0/0` or `::/0`) route all IPs
      // into WireGuard, so they must NOT implicitly authorize cleartext HTTP to
      // public internet IPs. Only explicit narrower subnets in AllowedIPs count.
      for (final IpCidrBlock allowedBlock in allowedIpBlocks) {
        if (!allowedBlock.isWildcardDefaultRoute &&
            allowedBlock.containsAddress(parsedIpBytes)) {
          return true;
        }
      }
      return false;
    }

    final String lowerHost = trimmed.toLowerCase();
    if (lowerHost == 'localhost' || lowerHost.endsWith('.localhost')) {
      return false;
    }
    if (!isValidDnsHostname(lowerHost)) {
      return false;
    }

    if (!lowerHost.contains('.')) {
      return true;
    }

    for (final String privateSuffix in _privateInternalDnsSuffixes) {
      if (lowerHost.endsWith(privateSuffix)) {
        return true;
      }
    }

    return false;
  }
}

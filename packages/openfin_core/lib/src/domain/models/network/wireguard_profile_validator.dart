import '../../constants/openfin_error_codes.dart';
import '../../constants/openfin_error_localization_keys.dart';
import '../../results/object_result.dart';
import '../../results/openfin_error.dart';
import '../../results/result_action_type.dart';
import '../../results/result_status.dart';
import 'ip_cidr_block.dart';
import 'ip_cidr_validator.dart';
import 'wireguard_interface_config.dart';
import 'wireguard_key_validator.dart';
import 'wireguard_peer_config.dart';
import 'wireguard_tunnel_profile.dart';

/// Pure-Dart validator and canonical normalizer for [WireguardTunnelProfile]
/// configurations across `.conf` file imports, text pastes, QR scans, manual
/// forms, and encrypted vault persistence.
abstract final class WireguardProfileValidator {
  static const int _minimumUdpPort = 1;
  static const int _maximumUdpPort = 65535;
  static final RegExp _digitsOnlyPattern = RegExp(r'^\d+$');
  static final RegExp _whitespacePattern = RegExp(r'\s');

  /// Validates every `[Interface]` and `[Peer]` field on [candidate] and
  /// returns either a normalized [WireguardTunnelProfile] wrapped in
  /// [ObjectResult.success] or a field-specific `ResultStatus.validationError`.
  static ObjectResult<WireguardTunnelProfile> validateAndNormalize(
    WireguardTunnelProfile candidate, {
    ResultActionType actionType = ResultActionType.command,
  }) {
    final String trimmedProfileName = candidate.profileName.trim();
    final String normalizedProfileName = trimmedProfileName.isEmpty
        ? WireguardTunnelProfile.defaultProfileName
        : trimmedProfileName;

    final String? normalizedPrivateKey =
        WireguardKeyValidator.tryNormalizeKeyBase64(
          candidate.interfaceConfig.privateKey,
        );
    if (normalizedPrivateKey == null) {
      return _validationFailure(
        actionType: actionType,
        code: OpenfinErrorCodes.wireguardInvalidPrivateKey,
        localizationKey:
            OpenfinErrorLocalizationKeys.wireguardInvalidPrivateKey,
        technicalMessage:
            'WireGuard [Interface] PrivateKey must be a canonical 32-byte '
            'base64 Curve25519 key.',
      );
    }

    final List<IpCidrBlock>? parsedAddressBlocks =
        IpCidrValidator.tryParseCidrList(candidate.interfaceConfig.addresses);
    if (parsedAddressBlocks == null) {
      return _validationFailure(
        actionType: actionType,
        code: OpenfinErrorCodes.wireguardInvalidAddressCidr,
        localizationKey:
            OpenfinErrorLocalizationKeys.wireguardInvalidAddressCidr,
        technicalMessage:
            'WireGuard [Interface] Address requires at least one valid IPv4 '
            'or IPv6 CIDR block.',
      );
    }
    final List<String> normalizedAddresses = parsedAddressBlocks
        .map((IpCidrBlock block) => block.canonicalText)
        .toList(growable: false);

    final List<String> normalizedDnsServers = <String>[];
    for (final String rawDns in candidate.interfaceConfig.dnsServers) {
      final String trimmedDns = rawDns.trim();
      if (trimmedDns.isEmpty) {
        continue;
      }
      final String? normalizedDns = IpCidrValidator.tryNormalizeIpAddress(
        trimmedDns,
      );
      if (normalizedDns == null) {
        return _validationFailure(
          actionType: actionType,
          code: OpenfinErrorCodes.wireguardInvalidDnsAddress,
          localizationKey:
              OpenfinErrorLocalizationKeys.wireguardInvalidDnsAddress,
          technicalMessage:
              'WireGuard [Interface] DNS entries must be valid IPv4 or IPv6 '
              'address literals.',
        );
      }
      normalizedDnsServers.add(normalizedDns);
    }

    final int mtu = candidate.interfaceConfig.mtu;
    if (mtu < WireguardInterfaceConfig.minimumMtu ||
        mtu > WireguardInterfaceConfig.maximumMtu) {
      return _validationFailure(
        actionType: actionType,
        code: OpenfinErrorCodes.wireguardInvalidMtu,
        localizationKey: OpenfinErrorLocalizationKeys.wireguardInvalidMtu,
        technicalMessage:
            'WireGuard [Interface] MTU ($mtu) must be between '
            '${WireguardInterfaceConfig.minimumMtu} and '
            '${WireguardInterfaceConfig.maximumMtu}.',
      );
    }

    final String? normalizedPeerPublicKey =
        WireguardKeyValidator.tryNormalizeKeyBase64(
          candidate.peerConfig.publicKey,
        );
    if (normalizedPeerPublicKey == null) {
      return _validationFailure(
        actionType: actionType,
        code: OpenfinErrorCodes.wireguardInvalidPublicKey,
        localizationKey: OpenfinErrorLocalizationKeys.wireguardInvalidPublicKey,
        technicalMessage:
            'WireGuard [Peer] PublicKey must be a canonical 32-byte base64 '
            'Curve25519 key.',
      );
    }

    if (WireguardKeyValidator.doesPeerKeyCollideWithClientKey(
      clientPrivateKeyBase64: normalizedPrivateKey,
      peerPublicKeyBase64: normalizedPeerPublicKey,
    )) {
      return _validationFailure(
        actionType: actionType,
        code: OpenfinErrorCodes.wireguardDuplicateClientAndPeerKey,
        localizationKey:
            OpenfinErrorLocalizationKeys.wireguardDuplicateClientAndPeerKey,
        technicalMessage:
            'WireGuard [Peer] PublicKey matches the client [Interface] '
            'PrivateKey or its derived Curve25519 public key.',
      );
    }

    String? normalizedPresharedKey;
    final String? rawPresharedKey = candidate.peerConfig.presharedKey;
    if (rawPresharedKey != null && rawPresharedKey.trim().isNotEmpty) {
      normalizedPresharedKey = WireguardKeyValidator.tryNormalizeKeyBase64(
        rawPresharedKey,
      );
      if (normalizedPresharedKey == null) {
        return _validationFailure(
          actionType: actionType,
          code: OpenfinErrorCodes.wireguardInvalidPresharedKey,
          localizationKey:
              OpenfinErrorLocalizationKeys.wireguardInvalidPresharedKey,
          technicalMessage:
              'WireGuard [Peer] PresharedKey must be a canonical 32-byte '
              'base64 symmetric key when provided.',
        );
      }
    }

    final String? normalizedEndpoint = tryNormalizePeerEndpoint(
      candidate.peerConfig.endpoint,
    );
    if (normalizedEndpoint == null) {
      return _validationFailure(
        actionType: actionType,
        code: OpenfinErrorCodes.wireguardInvalidEndpoint,
        localizationKey: OpenfinErrorLocalizationKeys.wireguardInvalidEndpoint,
        technicalMessage:
            'WireGuard [Peer] Endpoint must be a valid host:port or '
            '[ipv6]:port UDP authority with port in 1..65535.',
      );
    }

    final List<IpCidrBlock>? parsedAllowedIpBlocks =
        IpCidrValidator.tryParseCidrList(candidate.peerConfig.allowedIps);
    if (parsedAllowedIpBlocks == null) {
      return _validationFailure(
        actionType: actionType,
        code: OpenfinErrorCodes.wireguardInvalidAllowedIps,
        localizationKey:
            OpenfinErrorLocalizationKeys.wireguardInvalidAllowedIps,
        technicalMessage:
            'WireGuard [Peer] AllowedIPs requires at least one valid IPv4 or '
            'IPv6 CIDR block.',
      );
    }
    final List<String> normalizedAllowedIps = parsedAllowedIpBlocks
        .map((IpCidrBlock block) => block.canonicalText)
        .toList(growable: false);

    final int? keepalive = candidate.peerConfig.persistentKeepaliveSeconds;
    if (keepalive != null &&
        (keepalive < 0 ||
            keepalive >
                WireguardPeerConfig.maximumPersistentKeepaliveSeconds)) {
      return _validationFailure(
        actionType: actionType,
        code: OpenfinErrorCodes.wireguardInvalidKeepalive,
        localizationKey: OpenfinErrorLocalizationKeys.wireguardInvalidKeepalive,
        technicalMessage:
            'WireGuard [Peer] PersistentKeepalive ($keepalive) must be '
            'between 0 and '
            '${WireguardPeerConfig.maximumPersistentKeepaliveSeconds} seconds.',
      );
    }

    return ObjectResult<WireguardTunnelProfile>.success(
      actionType: actionType,
      data: WireguardTunnelProfile(
        profileName: normalizedProfileName,
        interfaceConfig: WireguardInterfaceConfig(
          privateKey: normalizedPrivateKey,
          addresses: normalizedAddresses,
          dnsServers: normalizedDnsServers,
          mtu: mtu,
        ),
        peerConfig: WireguardPeerConfig(
          publicKey: normalizedPeerPublicKey,
          presharedKey: normalizedPresharedKey,
          endpoint: normalizedEndpoint,
          allowedIps: normalizedAllowedIps,
          persistentKeepaliveSeconds: keepalive,
        ),
      ),
    );
  }

  /// Validates and normalizes a WireGuard UDP peer endpoint (`host:port` or
  /// `[ipv6]:port`), returning `null` if malformed.
  static String? tryNormalizePeerEndpoint(String rawEndpoint) {
    final String trimmed = rawEndpoint.trim();
    if (trimmed.isEmpty ||
        trimmed.contains('://') ||
        trimmed.contains('/') ||
        trimmed.contains('?') ||
        trimmed.contains('#') ||
        trimmed.contains('@') ||
        _whitespacePattern.hasMatch(trimmed)) {
      return null;
    }

    String hostPart;
    String portPart;

    if (trimmed.startsWith('[')) {
      final int closingBracketIndex = trimmed.indexOf(']');
      if (closingBracketIndex <= 1 ||
          closingBracketIndex + 2 > trimmed.length ||
          trimmed[closingBracketIndex + 1] != ':') {
        return null;
      }
      final String rawIpv6 = trimmed.substring(1, closingBracketIndex);
      final List<int>? ipv6Bytes = IpCidrValidator.tryParseIpAddressBytes(
        rawIpv6,
      );
      if (ipv6Bytes == null || ipv6Bytes.length != 16) {
        return null;
      }
      hostPart = '[${rawIpv6.toLowerCase()}]';
      portPart = trimmed.substring(closingBracketIndex + 2);
    } else {
      final int firstColonIndex = trimmed.indexOf(':');
      final int lastColonIndex = trimmed.lastIndexOf(':');
      // Unbracketed strings containing multiple colons are ambiguous IPv6
      // endpoints and must be bracketed (`[ipv6]:port`) per WireGuard convention.
      if (firstColonIndex <= 0 || firstColonIndex != lastColonIndex) {
        return null;
      }
      final String rawHost = trimmed.substring(0, lastColonIndex);
      portPart = trimmed.substring(lastColonIndex + 1);

      final List<int>? ipv4Bytes = IpCidrValidator.tryParseIpAddressBytes(
        rawHost,
      );
      if (ipv4Bytes != null && ipv4Bytes.length == 4) {
        hostPart = ipv4Bytes.join('.');
      } else if (IpCidrValidator.isValidDnsHostname(rawHost)) {
        hostPart = rawHost.toLowerCase();
      } else {
        return null;
      }
    }

    if (portPart.isEmpty || !_digitsOnlyPattern.hasMatch(portPart)) {
      return null;
    }
    final int? port = int.tryParse(portPart);
    if (port == null || port < _minimumUdpPort || port > _maximumUdpPort) {
      return null;
    }

    return '$hostPart:$port';
  }

  static ObjectResult<WireguardTunnelProfile> _validationFailure({
    required ResultActionType actionType,
    required String code,
    required String localizationKey,
    required String technicalMessage,
  }) {
    return ObjectResult<WireguardTunnelProfile>.failure(
      actionType: actionType,
      status: ResultStatus.validationError,
      error: OpenfinError(
        code: code,
        localizationKey: localizationKey,
        technicalMessage: technicalMessage,
      ),
    );
  }
}

import 'package:openfin_core/openfin_core.dart';

/// Pure-Dart parser converting standard `wg-quick` `.conf` files and QR code
/// payloads (`wg-easy`, `PiVPN`, `OPNsense`, `pfSense`, `UniFi`, `MikroTik`)
/// into validated [WireguardTunnelProfile] records entirely in memory.
///
/// ### Security Invariants
/// - Host-OS-only `wg-quick` hooks (`PostUp`, `PostDown`, `PreUp`, `PreDown`,
///   `SaveConfig`, `Table`, `ListenPort`, `FwMark`) are safely ignored and
///   never executed via any shell.
/// - Raw line contents are never echoed into [OpenfinError.technicalMessage] so
///   malformed `PrivateKey` or `PresharedKey` lines cannot leak into logs.
final class WireguardQuickConfigParser {
  /// Creates a stateless [WireguardQuickConfigParser].
  const WireguardQuickConfigParser();

  static const Set<String> _ignoredInterfaceKeys = <String>{
    'postup',
    'postdown',
    'preup',
    'predown',
    'saveconfig',
    'table',
    'listenport',
    'fwmark',
  };

  static final RegExp _commentProfileNamePattern = RegExp(
    r'^#\s*(?:name|profile)\s*[:=]\s*(.+)$',
    caseSensitive: false,
  );

  /// Parses and validates [rawConfigText] into a [WireguardTunnelProfile].
  ObjectResult<WireguardTunnelProfile> parse(
    String rawConfigText, {
    String? suggestedProfileName,
    ResultActionType actionType = ResultActionType.command,
  }) {
    final String trimmedText = rawConfigText.trim();
    if (trimmedText.isEmpty) {
      return _formatError(
        actionType: actionType,
        technicalMessage: 'WireGuard configuration text was empty.',
      );
    }

    String? currentSection;
    bool sawInterfaceSection = false;
    int peerSectionCount = 0;
    String? commentSuggestedName;

    String? privateKey;
    final List<String> addresses = <String>[];
    final List<String> dnsServers = <String>[];
    int mtu = WireguardInterfaceConfig.defaultMtu;

    String? publicKey;
    String? presharedKey;
    String? endpoint;
    final List<String> allowedIps = <String>[];
    int? persistentKeepaliveSeconds;

    final List<String> lines = trimmedText.split(RegExp(r'\r?\n'));
    for (int index = 0; index < lines.length; index++) {
      final String rawLine = lines[index].trim();
      if (rawLine.isEmpty) {
        continue;
      }

      if (commentSuggestedName == null && rawLine.startsWith('#')) {
        final RegExpMatch? nameMatch = _commentProfileNamePattern.firstMatch(
          rawLine,
        );
        if (nameMatch != null) {
          final String candidateName = (nameMatch.group(1) ?? '').trim();
          if (candidateName.isNotEmpty) {
            commentSuggestedName = candidateName;
          }
        }
        continue;
      }

      final String uncommentedLine = _stripInlineComment(rawLine).trim();
      if (uncommentedLine.isEmpty) {
        continue;
      }

      if (uncommentedLine.startsWith('[') && uncommentedLine.endsWith(']')) {
        final String sectionName = uncommentedLine
            .substring(1, uncommentedLine.length - 1)
            .trim()
            .toLowerCase();
        if (sectionName == 'interface') {
          if (sawInterfaceSection) {
            return _formatError(
              actionType: actionType,
              technicalMessage:
                  'WireGuard configuration contains duplicate [Interface] '
                  'sections.',
            );
          }
          sawInterfaceSection = true;
          currentSection = 'interface';
          continue;
        }
        if (sectionName == 'peer') {
          peerSectionCount++;
          if (peerSectionCount > 1) {
            return _formatError(
              actionType: actionType,
              technicalMessage:
                  'Openfin supports a single [Peer] section per WireGuard '
                  'profile.',
            );
          }
          currentSection = 'peer';
          continue;
        }
        return _formatError(
          actionType: actionType,
          technicalMessage:
              'WireGuard configuration contains an unrecognized section header '
              'at line ${index + 1}.',
        );
      }

      if (currentSection == null) {
        return _formatError(
          actionType: actionType,
          technicalMessage:
              'WireGuard directive appeared outside [Interface] or [Peer] at '
              'line ${index + 1}.',
        );
      }

      final int equalsIndex = uncommentedLine.indexOf('=');
      if (equalsIndex <= 0) {
        return _formatError(
          actionType: actionType,
          technicalMessage:
              'Malformed key = value directive at line ${index + 1}.',
        );
      }

      final String directiveKey = uncommentedLine
          .substring(0, equalsIndex)
          .trim()
          .toLowerCase();
      final String directiveValue = uncommentedLine
          .substring(equalsIndex + 1)
          .trim();

      if (currentSection == 'interface') {
        if (_ignoredInterfaceKeys.contains(directiveKey)) {
          continue;
        }
        switch (directiveKey) {
          case 'privatekey':
            privateKey = directiveValue;
          case 'address':
            addresses.addAll(
              IpCidrValidator.splitCommaSeparatedTokens(directiveValue),
            );
          case 'dns':
            // Filter optional search-domain suffixes only if non-IP? No,
            // WireguardProfileValidator validates each DNS entry strictly so
            // malformed DNS IPs surface a clear localized error.
            dnsServers.addAll(
              IpCidrValidator.splitCommaSeparatedTokens(directiveValue),
            );
          case 'mtu':
            final int? parsedMtu = int.tryParse(directiveValue);
            if (parsedMtu == null) {
              return ObjectResult<WireguardTunnelProfile>.failure(
                actionType: actionType,
                status: ResultStatus.validationError,
                error: const OpenfinError(
                  code: OpenfinErrorCodes.wireguardInvalidMtu,
                  localizationKey:
                      OpenfinErrorLocalizationKeys.wireguardInvalidMtu,
                  technicalMessage:
                      'WireGuard [Interface] MTU must be an integer between '
                      '1280 and 1500.',
                ),
              );
            }
            mtu = parsedMtu;
          default:
            // Unknown optional metadata directives are ignored safely.
            break;
        }
      } else if (currentSection == 'peer') {
        switch (directiveKey) {
          case 'publickey':
            publicKey = directiveValue;
          case 'presharedkey':
            presharedKey = directiveValue;
          case 'endpoint':
            endpoint = directiveValue;
          case 'allowedips':
            allowedIps.addAll(
              IpCidrValidator.splitCommaSeparatedTokens(directiveValue),
            );
          case 'persistentkeepalive':
            if (directiveValue.toLowerCase() == 'off') {
              persistentKeepaliveSeconds = 0;
            } else {
              final int? parsedKeepalive = int.tryParse(directiveValue);
              if (parsedKeepalive == null) {
                return ObjectResult<WireguardTunnelProfile>.failure(
                  actionType: actionType,
                  status: ResultStatus.validationError,
                  error: const OpenfinError(
                    code: OpenfinErrorCodes.wireguardInvalidKeepalive,
                    localizationKey:
                        OpenfinErrorLocalizationKeys.wireguardInvalidKeepalive,
                    technicalMessage:
                        'WireGuard [Peer] PersistentKeepalive must be an '
                        'integer between 0 and 65535.',
                  ),
                );
              }
              persistentKeepaliveSeconds = parsedKeepalive;
            }
          default:
            break;
        }
      }
    }

    if (!sawInterfaceSection || peerSectionCount != 1) {
      return _formatError(
        actionType: actionType,
        technicalMessage:
            'WireGuard configuration must contain both [Interface] and [Peer] '
            'sections.',
      );
    }

    final String resolvedName = _resolveProfileName(
      suggestedProfileName: suggestedProfileName,
      commentSuggestedName: commentSuggestedName,
    );

    final WireguardTunnelProfile candidateProfile = WireguardTunnelProfile(
      profileName: resolvedName,
      interfaceConfig: WireguardInterfaceConfig(
        privateKey: privateKey ?? '',
        addresses: addresses,
        dnsServers: dnsServers,
        mtu: mtu,
      ),
      peerConfig: WireguardPeerConfig(
        publicKey: publicKey ?? '',
        presharedKey: presharedKey,
        endpoint: endpoint ?? '',
        allowedIps: allowedIps,
        persistentKeepaliveSeconds: persistentKeepaliveSeconds,
      ),
    );

    return WireguardProfileValidator.validateAndNormalize(
      candidateProfile,
      actionType: actionType,
    );
  }

  static String _stripInlineComment(String line) {
    final int hashIndex = line.indexOf('#');
    if (hashIndex < 0) {
      return line;
    }
    return line.substring(0, hashIndex);
  }

  static String _resolveProfileName({
    required String? suggestedProfileName,
    required String? commentSuggestedName,
  }) {
    final String trimmedSuggested = (suggestedProfileName ?? '').trim();
    if (trimmedSuggested.isNotEmpty) {
      return trimmedSuggested;
    }
    final String trimmedComment = (commentSuggestedName ?? '').trim();
    if (trimmedComment.isNotEmpty) {
      return trimmedComment;
    }
    return WireguardTunnelProfile.defaultProfileName;
  }

  static ObjectResult<WireguardTunnelProfile> _formatError({
    required ResultActionType actionType,
    required String technicalMessage,
  }) {
    return ObjectResult<WireguardTunnelProfile>.failure(
      actionType: actionType,
      status: ResultStatus.validationError,
      error: OpenfinError(
        code: OpenfinErrorCodes.wireguardInvalidConfigFormat,
        localizationKey:
            OpenfinErrorLocalizationKeys.wireguardInvalidConfigFormat,
        technicalMessage: technicalMessage,
      ),
    );
  }
}

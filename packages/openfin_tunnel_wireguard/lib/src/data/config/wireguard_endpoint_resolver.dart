import 'dart:io';

import 'package:openfin_core/openfin_core.dart';

/// Resolves a WireGuard `[Peer] Endpoint` (`host:port` or `[ipv6]:port`) into
/// the strict numeric IP literal format required by `wireguard-go`'s UAPI
/// `IpcSet` parser (`netip.ParseAddrPort`).
///
/// ### Why Hostname Resolution Happens in Dart
/// 1. `wireguard-go`'s `StdNetBind.ParseEndpoint` rejects domain names
///    (such as `vpn.example.com:51820`) and accepts only numeric IPv4 or
///    bracketed IPv6 literals.
/// 2. Resolving hostnames through Dart's [InternetAddress.lookup] delegates to
///    each platform's native OS resolver (`getaddrinfo` on Android/iOS/Desktop),
///    avoiding Go's `/etc/resolv.conf` pure-Go DNS limitations on Android while
///    preserving the user's original domain name in `SecureKeyValueStore` so
///    DynDNS records refresh cleanly on every reconnect.
/// 3. Returning all deduplicated IPv4-first + IPv6 candidates via
///    [resolveCandidateEndpoints] enables automatic failover on dual-stack or
///    multi-record DDNS endpoints when the primary address family is blocked.
final class WireguardEndpointResolver {
  /// Creates a [WireguardEndpointResolver] with an optional [dnsLookup]
  /// callback for deterministic unit testing without live DNS queries.
  const WireguardEndpointResolver({
    Future<List<InternetAddress>> Function(String host)? dnsLookup,
  }) : _dnsLookup = dnsLookup;

  final Future<List<InternetAddress>> Function(String host)? _dnsLookup;

  /// Resolves [rawEndpoint] (`host:port` or `[ipv6]:port`) into an ordered,
  /// deduplicated list of numeric `ip:port` / `[ipv6]:port` candidates
  /// (IPv4 `A` records first, followed by IPv6 `AAAA` records).
  ///
  /// Returns `ResultStatus.validationError` when [rawEndpoint] is malformed or
  /// `ResultStatus.offline` when DNS lookup fails or yields zero usable IPs.
  Future<CollectionResult<String>> resolveCandidateEndpoints(
    String rawEndpoint, {
    ResultActionType actionType = ResultActionType.command,
  }) async {
    final ({String host, int port})? parsedEndpoint = _splitEndpointHostAndPort(
      rawEndpoint,
    );
    if (parsedEndpoint == null) {
      return CollectionResult<String>.failure(
        actionType: actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.wireguardInvalidEndpoint,
          localizationKey:
              OpenfinErrorLocalizationKeys.wireguardInvalidEndpoint,
          technicalMessage:
              'WireGuard endpoint must be a valid host:port or [ipv6]:port.',
        ),
      );
    }

    final InternetAddress? literalAddress = InternetAddress.tryParse(
      parsedEndpoint.host,
    );
    if (literalAddress != null) {
      return CollectionResult<String>.success(
        actionType: actionType,
        items: <String>[
          _formatNumericEndpoint(literalAddress, parsedEndpoint.port),
        ],
      );
    }

    try {
      final Future<List<InternetAddress>> Function(String host) lookupFunction =
          _dnsLookup ?? InternetAddress.lookup;
      final List<InternetAddress> resolvedAddresses = await lookupFunction(
        parsedEndpoint.host,
      );

      final List<String> orderedCandidates = _orderAndDeduplicateCandidates(
        resolvedAddresses,
        parsedEndpoint.port,
      );
      if (orderedCandidates.isEmpty) {
        return CollectionResult<String>.failure(
          actionType: actionType,
          status: ResultStatus.offline,
          error: const OpenfinError(
            code: OpenfinErrorCodes.wireguardTunnelConnectionFailed,
            localizationKey:
                OpenfinErrorLocalizationKeys.wireguardTunnelConnectionFailed,
            technicalMessage:
                'WireGuard peer endpoint hostname resolved to zero IP addresses.',
          ),
        );
      }

      return CollectionResult<String>.success(
        actionType: actionType,
        items: orderedCandidates,
      );
    } on Object catch (caughtError, stackTrace) {
      return CollectionResult<String>.failure(
        actionType: actionType,
        status: ResultStatus.offline,
        error: OpenfinError(
          code: OpenfinErrorCodes.wireguardTunnelConnectionFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.wireguardTunnelConnectionFailed,
          technicalMessage:
              'Failed to resolve WireGuard peer endpoint hostname via DNS.',
          cause: caughtError.runtimeType,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Resolves [rawEndpoint] (`host:port` or `[ipv6]:port`) to the preferred
  /// canonical numeric `ip:port` or `[ipv6]:port` string suitable for WireGuard
  /// UAPI.
  ///
  /// Delegates to [resolveCandidateEndpoints] and returns its primary candidate.
  Future<ObjectResult<String>> resolveNumericEndpoint(
    String rawEndpoint, {
    ResultActionType actionType = ResultActionType.command,
  }) async {
    final CollectionResult<String> candidatesResult =
        await resolveCandidateEndpoints(rawEndpoint, actionType: actionType);
    if (candidatesResult.isFailure || candidatesResult.items.isEmpty) {
      return ObjectResult<String>.failure(
        actionType: actionType,
        status: candidatesResult.status,
        error:
            candidatesResult.error ??
            const OpenfinError(
              code: OpenfinErrorCodes.wireguardTunnelConnectionFailed,
              localizationKey:
                  OpenfinErrorLocalizationKeys.wireguardTunnelConnectionFailed,
              technicalMessage:
                  'WireGuard peer endpoint hostname resolved to zero IP addresses.',
            ),
      );
    }

    return ObjectResult<String>.success(
      actionType: actionType,
      data: candidatesResult.items.first,
    );
  }

  /// Orders IPv4 `A` records ahead of IPv6 `AAAA` records while preserving
  /// relative DNS order within each address family and removing duplicates.
  static List<String> _orderAndDeduplicateCandidates(
    List<InternetAddress> resolvedAddresses,
    int port,
  ) {
    final List<String> ipv4Endpoints = <String>[];
    final List<String> ipv6Endpoints = <String>[];
    final Set<String> seen = <String>{};

    for (final InternetAddress candidate in resolvedAddresses) {
      if (candidate.type != InternetAddressType.IPv4 &&
          candidate.type != InternetAddressType.IPv6) {
        continue;
      }
      final String formatted = _formatNumericEndpoint(candidate, port);
      if (!seen.add(formatted)) {
        continue;
      }
      if (candidate.type == InternetAddressType.IPv4) {
        ipv4Endpoints.add(formatted);
      } else {
        ipv6Endpoints.add(formatted);
      }
    }

    return <String>[...ipv4Endpoints, ...ipv6Endpoints];
  }

  static String _formatNumericEndpoint(InternetAddress address, int port) {
    if (address.type == InternetAddressType.IPv6) {
      return '[${address.address}]:$port';
    }
    return '${address.address}:$port';
  }

  static ({String host, int port})? _splitEndpointHostAndPort(
    String rawEndpoint,
  ) {
    final String trimmed = rawEndpoint.trim();
    if (trimmed.isEmpty) {
      return null;
    }

    final String host;
    final String portText;
    if (trimmed.startsWith('[')) {
      final int closingBracketIndex = trimmed.indexOf(']:');
      if (closingBracketIndex <= 1) {
        return null;
      }
      host = trimmed.substring(1, closingBracketIndex).trim();
      portText = trimmed.substring(closingBracketIndex + 2).trim();
    } else {
      final int colonIndex = trimmed.lastIndexOf(':');
      if (colonIndex <= 0 || trimmed.indexOf(':') != colonIndex) {
        return null;
      }
      host = trimmed.substring(0, colonIndex).trim();
      portText = trimmed.substring(colonIndex + 1).trim();
    }

    final int? parsedPort = int.tryParse(portText);
    if (host.isEmpty ||
        parsedPort == null ||
        parsedPort < 1 ||
        parsedPort > 65535) {
      return null;
    }
    return (host: host, port: parsedPort);
  }
}

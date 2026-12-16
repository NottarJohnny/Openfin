import '../network/ip_cidr_block.dart';
import '../network/ip_cidr_validator.dart';
import '../network/vpn_origin_slot.dart';

/// Pure-Dart base URL validator and canonical normalizer for Jellyfin and Seerr
/// server connections across `Web (Direct HTTPS)` and `VPN (WireGuard)` modes.
///
/// Enforces encrypted `https://` server root URLs in `Web` mode (`ADR-0005`),
/// private-subnet / tunnel-DNS target rules inside `VPN` mode (`ADR-0013`), and
/// verified `127.0.0.1:<port>/t/<256-bit-hex-token>/<slot>` loopback capability
/// wire URLs while strictly rejecting arbitrary cleartext `http://` endpoints,
/// embedded `user:password@` credentials, query strings on base URLs, and
/// `#fragment` suffixes.
abstract final class OpenfinServerUrlValidator {
  static const String _httpsScheme = 'https';
  static const String _httpScheme = 'http';
  static const String _httpsSchemePrefix = 'https://';
  static const String _cleartextHttpSchemeMarker = 'http:';
  static const String _schemeAuthoritySeparator = '://';
  static const String _loopbackIpv4Host = '127.0.0.1';
  static const String _capabilityTokenPathMarker = 't';

  /// Placeholder replacing 256-bit loopback capability tokens in logs and
  /// `toString()` diagnostics.
  static const String redactedBridgeTokenPlaceholder =
      '<redacted-bridge-token>';

  static const int _minimumTcpPort = 1;
  static const int _maximumTcpPort = 65535;
  static final RegExp _whitespacePattern = RegExp(r'\s');
  static final RegExp _hexCapabilityTokenPattern = RegExp(r'^[0-9a-fA-F]{64}$');
  static final RegExp _inlineCapabilityTokenRedactionPattern = RegExp(
    r'/t/[0-9a-fA-F]{64}(?=/|$|\?|#)',
  );

  /// Returns `true` when [rawUrl] is a valid `https` server base URL with a
  /// non-empty host, empty `userInfo`, no query parameters, and no fragment
  /// identifier.
  static bool isValidHttpsUrl(String rawUrl) {
    return tryNormalizeBaseUrl(rawUrl) != null;
  }

  /// Returns `true` when [rawUrl] explicitly specifies the cleartext `http:`
  /// or `http://` scheme (case-insensitive) rather than `https://`.
  ///
  /// Connectors and UI validators use this distinction to present a dedicated
  /// HTTPS-required security message instead of silently upgrading explicit
  /// cleartext URLs or treating them as generic syntax errors.
  static bool isExplicitCleartextHttpUrl(String rawUrl) {
    final String normalizedLower = rawUrl.trim().toLowerCase();
    // Checking `http:` covers both `http://host` and malformed `http:host`
    // while never matching `https:` because the fifth character is `s`.
    return normalizedLower.startsWith(_cleartextHttpSchemeMarker);
  }

  /// Normalizes user-entered server URLs by automatically prepending `https://`
  /// when no scheme is present, while strictly preserving all `ADR-0005`
  /// security invariants.
  ///
  /// Examples:
  /// - `seerr.example.com` → `https://seerr.example.com`
  /// - `seerr.example.com:5055/seerr/` → `https://seerr.example.com:5055/seerr`
  /// - `https://seerr.example.com/seerr/` → `https://seerr.example.com/seerr`
  /// - `http://seerr.example.com` → `null` (never silently upgraded)
  /// - `ftp://seerr.example.com` → `null`
  static String? tryNormalizeUserInputUrl(String rawUrl) {
    final String trimmedUrl = rawUrl.trim();
    if (trimmedUrl.isEmpty) {
      return null;
    }

    // WHY: Explicit cleartext `http://` or `http:` input must be rejected
    // outright rather than silently rewritten to `https://` so users receive a
    // clear security explanation conforming to ADR-0005.
    if (isExplicitCleartextHttpUrl(trimmedUrl)) {
      return null;
    }

    // WHY: When the input already contains a `://` scheme delimiter (such as
    // `https://` or `ftp://`), delegate directly to `tryNormalizeBaseUrl` so
    // non-HTTPS schemes are rejected without prepending `https://`.
    if (trimmedUrl.contains(_schemeAuthoritySeparator)) {
      return tryNormalizeBaseUrl(trimmedUrl);
    }

    // WHY: Reject leading `/` (protocol-relative `//host` or bare `/path`) and
    // any embedded whitespace before prepending `https://`. Prepending
    // `https://` directly here also avoids Dart's `Uri.tryParse` trap where
    // `seerr.example.com:5055/seerr` would otherwise be misinterpreted as
    // scheme `seerr.example.com` with opaque path `5055/seerr`.
    if (trimmedUrl.startsWith('/') || _whitespacePattern.hasMatch(trimmedUrl)) {
      return null;
    }

    return tryNormalizeBaseUrl('$_httpsSchemePrefix$trimmedUrl');
  }

  /// Trims surrounding whitespace, validates [rawUrl] as an `https` server base
  /// URL, and strips trailing `/` characters so connectors always persist
  /// canonical HTTPS base URLs.
  ///
  /// Returns `null` when [rawUrl] fails validation (including cleartext
  /// `http://` URLs).
  static String? tryNormalizeBaseUrl(String rawUrl) {
    final String trimmedUrl = rawUrl.trim();
    if (trimmedUrl.isEmpty) {
      return null;
    }

    final Uri? parsedUri = Uri.tryParse(trimmedUrl);
    if (parsedUri == null) {
      return null;
    }

    // Enforce HTTPS exclusively so authentication tokens, session cookies, and
    // media metadata cannot be transmitted over cleartext HTTP on LAN or WAN.
    final bool hasHttpsScheme = parsedUri.scheme == _httpsScheme;
    if (!hasHttpsScheme || !parsedUri.hasAuthority || parsedUri.host.isEmpty) {
      return null;
    }

    // Reject embedded `user:pass@host` (or empty `@host`) credentials, query
    // strings (including bare trailing `?`), and URL fragments (including `#`).
    // `Uri.authority` drops an empty userInfo marker, so the raw authority
    // segment of the trimmed input is inspected for a literal `@` instead.
    if (parsedUri.userInfo.isNotEmpty ||
        _rawAuthoritySegment(trimmedUrl).contains('@') ||
        parsedUri.hasQuery ||
        parsedUri.hasFragment) {
      return null;
    }

    if (parsedUri.hasPort &&
        (parsedUri.port < _minimumTcpPort ||
            parsedUri.port > _maximumTcpPort)) {
      return null;
    }

    // Normalize trailing slashes on the path while preserving any reverse-proxy
    // subpath (e.g., `/jellyfin///` -> `/jellyfin` and `/` -> empty path).
    return _stripTrailingSlashes(parsedUri.toString());
  }

  /// Normalizes user-entered VPN Mode Server URLs by defaulting schemeless
  /// inputs to `https://` while preserving explicit `http://` private-subnet or
  /// tunnel-DNS inputs validated by [tryNormalizeVpnServerUrl].
  static String? tryNormalizeVpnUserInputUrl(
    String rawUrl, {
    Iterable<IpCidrBlock> allowedIpBlocks = const <IpCidrBlock>[],
  }) {
    final String trimmedUrl = rawUrl.trim();
    if (trimmedUrl.isEmpty) {
      return null;
    }

    if (trimmedUrl.contains(_schemeAuthoritySeparator)) {
      return tryNormalizeVpnServerUrl(
        trimmedUrl,
        allowedIpBlocks: allowedIpBlocks,
      );
    }

    // Malformed `http:10.8.0.1` without `//` is rejected rather than rewritten.
    if (isExplicitCleartextHttpUrl(trimmedUrl)) {
      return null;
    }

    if (trimmedUrl.startsWith('/') || _whitespacePattern.hasMatch(trimmedUrl)) {
      return null;
    }

    return tryNormalizeVpnServerUrl(
      '$_httpsSchemePrefix$trimmedUrl',
      allowedIpBlocks: allowedIpBlocks,
    );
  }

  /// Validates and normalizes [rawUrl] structurally when hydrating a previously
  /// persisted `vpnServerUrl` from `SecureKeyValueStore`.
  ///
  /// ### Profile-Delete & Key-Rotation Resilience (`ADR-0013`)
  /// Requires an `https://` or `http://` scheme, a non-empty non-loopback host
  /// (`localhost`, `127.0.0.0/8`, and `::1` are rejected), a valid TCP port in
  /// `1..65535` when specified, and zero `userInfo`, `?query`, or `#fragment`
  /// components, stripping trailing `/` characters.
  ///
  /// **WHY**: Vault read deserialization (`decodeFromJson`) deliberately
  /// decouples structural URL validity from the active WireGuard profile's
  /// `[Peer] AllowedIPs` so deleting or rotating a WireGuard profile never
  /// corrupts saved Jellyfin or Seerr sessions
  /// (`OPENFIN_SECURE_CREDENTIALS_CORRUPTED`). Live runtime egress in
  /// `NetworkTransportEndpointResolver` and `LoopbackOriginTarget` still
  /// enforces [tryNormalizeVpnServerUrl] against the active profile's
  /// `parsedAllowedIpBlocks` fail-closed.
  static String? tryNormalizeStoredVpnServerUrl(String rawUrl) {
    final Uri? parsedUri = _tryParseStructuralVpnUri(rawUrl);
    if (parsedUri == null) {
      return null;
    }
    return _stripTrailingSlashes(parsedUri.toString());
  }

  /// Validates and normalizes [rawUrl] as a logical **VPN Mode** server base
  /// URL (`ADR-0013`).
  ///
  /// Permitted VPN targets (dialed exclusively inside `gVisor netstack` over
  /// encrypted WireGuard UDP — never on raw OS sockets):
  /// - Any non-loopback `https://` base URL (end-to-end TLS inside WireGuard).
  /// - `http://` base URLs targeting RFC 1918 (`10/8`, `172.16/12`,
  ///   `192.168/16`), CGNAT (`100.64/10`), IPv6 ULA (`fc00::/7`), explicit
  ///   non-wildcard [allowedIpBlocks], or private internal tunnel-DNS
  ///   hostnames.
  static String? tryNormalizeVpnServerUrl(
    String rawUrl, {
    Iterable<IpCidrBlock> allowedIpBlocks = const <IpCidrBlock>[],
  }) {
    final Uri? parsedUri = _tryParseStructuralVpnUri(rawUrl);
    if (parsedUri == null) {
      return null;
    }

    if (parsedUri.scheme == _httpsScheme) {
      return _stripTrailingSlashes(parsedUri.toString());
    }

    if (parsedUri.scheme == _httpScheme) {
      final bool isAllowedPrivateTarget =
          IpCidrValidator.isAllowedPrivateOrVpnCleartextHost(
            parsedUri.host,
            allowedIpBlocks: allowedIpBlocks,
          );
      if (!isAllowedPrivateTarget) {
        return null;
      }
      return _stripTrailingSlashes(parsedUri.toString());
    }

    return null;
  }

  static Uri? _tryParseStructuralVpnUri(String rawUrl) {
    final String trimmedUrl = rawUrl.trim();
    if (trimmedUrl.isEmpty) {
      return null;
    }

    final Uri? parsedUri = Uri.tryParse(trimmedUrl);
    if (parsedUri == null ||
        (parsedUri.scheme != _httpsScheme && parsedUri.scheme != _httpScheme) ||
        !parsedUri.hasAuthority ||
        parsedUri.host.isEmpty) {
      return null;
    }

    if (parsedUri.userInfo.isNotEmpty ||
        _rawAuthoritySegment(trimmedUrl).contains('@') ||
        parsedUri.hasQuery ||
        parsedUri.hasFragment) {
      return null;
    }

    if (parsedUri.hasPort &&
        (parsedUri.port < _minimumTcpPort ||
            parsedUri.port > _maximumTcpPort)) {
      return null;
    }

    // Reject loopback targets (`127.0.0.1`, `::1`, `localhost`) as logical
    // upstream VPN servers so netstack cannot recurse onto local loopback.
    final String lowerHost = parsedUri.host.toLowerCase();
    if (lowerHost == 'localhost' || lowerHost.endsWith('.localhost')) {
      return null;
    }
    final List<int>? hostIpBytes = IpCidrValidator.tryParseIpAddressBytes(
      parsedUri.host,
      allowBracketedIpv6: true,
    );
    if (hostIpBytes != null && IpCidrValidator.isLoopbackIpBytes(hostIpBytes)) {
      return null;
    }

    return parsedUri;
  }

  /// Returns `true` when [rawUrl] is an authenticated Openfin loopback
  /// capability-bridge URL (`http://127.0.0.1:<port>/t/<64-hex-token>/<slot>[/...]`).
  ///
  /// Accepts both wire base URLs and resource/stream/image URLs carrying query
  /// parameters (such as `?Static=true&api_key=...`), while rejecting fragments,
  /// `userInfo`, non-`127.0.0.1` hosts, missing ports, or invalid tokens/slots.
  static bool isVerifiedLoopbackBridgeUrl(String rawUrl) {
    final String trimmedUrl = rawUrl.trim();
    if (trimmedUrl.isEmpty) {
      return false;
    }

    final Uri? parsedUri = Uri.tryParse(trimmedUrl);
    if (parsedUri == null ||
        parsedUri.scheme != _httpScheme ||
        !parsedUri.hasAuthority ||
        parsedUri.host != _loopbackIpv4Host ||
        !parsedUri.hasPort ||
        parsedUri.port < _minimumTcpPort ||
        parsedUri.port > _maximumTcpPort) {
      return false;
    }

    if (parsedUri.userInfo.isNotEmpty ||
        _rawAuthoritySegment(trimmedUrl).contains('@') ||
        parsedUri.hasFragment) {
      return false;
    }

    final List<String> segments = parsedUri.pathSegments;
    if (segments.length < 3) {
      return false;
    }

    if (segments[0] != _capabilityTokenPathMarker ||
        !_hexCapabilityTokenPattern.hasMatch(segments[1]) ||
        VpnOriginSlot.tryFromPathSegment(segments[2]) == null) {
      return false;
    }

    return true;
  }

  /// Validates and normalizes a **wire base URL** consumed directly by
  /// connectors (`Dio`), image builders, and playback services.
  ///
  /// Accepts ONLY:
  /// 1. Canonical `https://` Web base URLs ([tryNormalizeBaseUrl]), OR
  /// 2. Verified `http://127.0.0.1:<port>/t/<64-hex-token>/<slot>[/<subpath>]`
  ///    loopback capability-bridge base URLs without query or fragment parts.
  ///
  /// All unverified `http://127.0.0.1` URLs and all remote/LAN cleartext
  /// `http://` URLs (such as raw `http://10.8.0.1:8096`) are rejected so
  /// connectors can never dial private VPN servers over raw OS sockets.
  static String? tryNormalizeWireBaseUrl(String rawUrl) {
    final String trimmedUrl = rawUrl.trim();
    if (trimmedUrl.isEmpty) {
      return null;
    }

    final String? normalizedHttps = tryNormalizeBaseUrl(trimmedUrl);
    if (normalizedHttps != null) {
      return normalizedHttps;
    }

    if (!isVerifiedLoopbackBridgeUrl(trimmedUrl)) {
      return null;
    }

    final Uri? parsedUri = Uri.tryParse(trimmedUrl);
    if (parsedUri == null || parsedUri.hasQuery || parsedUri.hasFragment) {
      return null;
    }

    return _stripTrailingSlashes(parsedUri.toString());
  }

  /// Extracts the canonical `scheme://host[:port]` origin from [rawUrl]
  /// (`https://` or `http://`), omitting default ports (`443` for `https`, `80`
  /// for `http`) and wrapping IPv6 hosts in `[...]`.
  static String? extractCanonicalOrigin(String rawUrl) {
    final String trimmedUrl = rawUrl.trim();
    if (trimmedUrl.isEmpty) {
      return null;
    }

    final Uri? parsedUri = Uri.tryParse(trimmedUrl);
    if (parsedUri == null ||
        (parsedUri.scheme != _httpsScheme && parsedUri.scheme != _httpScheme) ||
        !parsedUri.hasAuthority ||
        parsedUri.host.isEmpty ||
        parsedUri.userInfo.isNotEmpty ||
        _rawAuthoritySegment(trimmedUrl).contains('@')) {
      return null;
    }

    if (parsedUri.hasPort &&
        (parsedUri.port < _minimumTcpPort ||
            parsedUri.port > _maximumTcpPort)) {
      return null;
    }

    final String scheme = parsedUri.scheme.toLowerCase();
    final String lowerHost = parsedUri.host.toLowerCase();
    final String formattedHost =
        lowerHost.contains(':') && !lowerHost.startsWith('[')
        ? '[$lowerHost]'
        : lowerHost;

    final int defaultPort = scheme == _httpsScheme ? 443 : 80;
    final bool includePort = parsedUri.hasPort && parsedUri.port != defaultPort;
    return includePort
        ? '$scheme://$formattedHost:${parsedUri.port}'
        : '$scheme://$formattedHost';
  }

  /// Replaces any `/t/<64-hex-token>` loopback capability path segment inside
  /// [input] with `/t/<redacted-bridge-token>` so logs never leak live tokens.
  static String redactLoopbackBridgeToken(String input) {
    return input.replaceAll(
      _inlineCapabilityTokenRedactionPattern,
      '/t/$redactedBridgeTokenPlaceholder',
    );
  }

  static String _stripTrailingSlashes(String url) {
    String normalizedUrl = url;
    while (normalizedUrl.endsWith('/')) {
      normalizedUrl = normalizedUrl.substring(0, normalizedUrl.length - 1);
    }
    return normalizedUrl;
  }

  /// Extracts the raw authority segment (between `//` and the first `/`, `?`
  /// or `#`) of [trimmedUrl] exactly as typed, without any `Uri` normalization.
  static String _rawAuthoritySegment(String trimmedUrl) {
    final int authorityMarkerIndex = trimmedUrl.indexOf('//');
    if (authorityMarkerIndex < 0) {
      return '';
    }
    final String afterMarker = trimmedUrl.substring(authorityMarkerIndex + 2);
    final int authorityEndIndex = afterMarker.indexOf(RegExp(r'[/?#]'));
    return authorityEndIndex < 0
        ? afterMarker
        : afterMarker.substring(0, authorityEndIndex);
  }
}

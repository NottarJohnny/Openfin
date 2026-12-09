/// Pure-Dart HTTPS-only base URL validator and canonical normalizer for
/// Jellyfin and Seerr server connections.
///
/// Enforces encrypted `https://` server root URLs (including custom ports and
/// reverse-proxy subpaths such as `https://media.example.com:8443/jellyfin`)
/// while strictly rejecting cleartext `http://` and all other schemes, embedded
/// `user:password@` credentials, query strings, and `#fragment` suffixes so
/// bearer tokens and session cookies never traverse networks unencrypted.
abstract final class OpenfinServerUrlValidator {
  static const String _httpsScheme = 'https';
  static const String _httpsSchemePrefix = 'https://';
  static const String _cleartextHttpSchemeMarker = 'http:';
  static const String _schemeAuthoritySeparator = '://';
  static const int _minimumTcpPort = 1;
  static const int _maximumTcpPort = 65535;
  static final RegExp _whitespacePattern = RegExp(r'\s');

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
    String normalizedUrl = parsedUri.toString();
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

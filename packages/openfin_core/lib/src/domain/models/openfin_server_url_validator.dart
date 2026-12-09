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
  static const int _minimumTcpPort = 1;
  static const int _maximumTcpPort = 65535;

  /// Returns `true` when [rawUrl] is a valid `https` server base URL with a
  /// non-empty host, empty `userInfo`, no query parameters, and no fragment
  /// identifier.
  static bool isValidHttpsUrl(String rawUrl) {
    return tryNormalizeBaseUrl(rawUrl) != null;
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

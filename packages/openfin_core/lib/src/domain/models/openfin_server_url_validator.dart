/// Pure-Dart HTTP and HTTPS base URL validator and canonical normalizer for
/// Jellyfin and Seerr server connections.
///
/// Enforces clean server root URLs (including custom ports and reverse-proxy
/// subpaths such as `https://media.example.com:8443/jellyfin`) while rejecting
/// non-HTTP(S) schemes, embedded `user:password@` credentials, query strings,
/// and `#fragment` suffixes.
abstract final class OpenfinServerUrlValidator {
  static const String _httpScheme = 'http';
  static const String _httpsScheme = 'https';
  static const int _minimumTcpPort = 1;
  static const int _maximumTcpPort = 65535;

  /// Returns `true` when [rawUrl] is a valid `http` or `https` server base URL
  /// with a non-empty host, empty `userInfo`, no query parameters, and no
  /// fragment identifier.
  static bool isValidHttpOrHttpsUrl(String rawUrl) {
    return tryNormalizeBaseUrl(rawUrl) != null;
  }

  /// Trims surrounding whitespace, validates [rawUrl] as an `http` or `https`
  /// server base URL, and strips trailing `/` characters so connectors always
  /// persist canonical base URLs.
  ///
  /// Returns `null` when [rawUrl] fails validation.
  static String? tryNormalizeBaseUrl(String rawUrl) {
    final String trimmedUrl = rawUrl.trim();
    if (trimmedUrl.isEmpty) {
      return null;
    }

    final Uri? parsedUri = Uri.tryParse(trimmedUrl);
    if (parsedUri == null) {
      return null;
    }

    final bool hasAllowedScheme =
        parsedUri.scheme == _httpScheme || parsedUri.scheme == _httpsScheme;
    if (!hasAllowedScheme ||
        !parsedUri.hasAuthority ||
        parsedUri.host.isEmpty) {
      return null;
    }

    // Reject embedded `user:pass@host` (or empty `@host`) credentials, query
    // strings (including bare trailing `?`), and URL fragments (including `#`).
    if (parsedUri.userInfo.isNotEmpty ||
        parsedUri.authority.contains('@') ||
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
}

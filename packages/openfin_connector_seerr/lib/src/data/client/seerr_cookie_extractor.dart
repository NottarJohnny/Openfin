/// Extracts the canonical `connect.sid=<value>` session cookie from raw HTTP
/// `Set-Cookie` response headers returned by Seerr authentication endpoints.
abstract final class SeerrCookieExtractor {
  static const String _canonicalCookieName = 'connect.sid';

  /// Scans all [setCookieHeaders] for a non-empty `connect.sid` cookie pair,
  /// stripping cookie attributes (`Path`, `HttpOnly`, `Secure`, `Expires`,
  /// `SameSite`, etc.) and returning canonical `connect.sid=<value>`.
  ///
  /// Returns `null` when [setCookieHeaders] is `null`, empty, contains no
  /// `connect.sid` cookie, or carries an empty cookie value (such as a logout
  /// clearing cookie `connect.sid=;`).
  static String? extractSessionCookie(List<String>? setCookieHeaders) {
    if (setCookieHeaders == null || setCookieHeaders.isEmpty) {
      return null;
    }

    // WHY: HTTP responses commonly include multiple `Set-Cookie` headers (for
    // example reverse-proxy affinity cookies alongside Seerr's `connect.sid`).
    // Each header starts with `<name>=<value>` followed by optional `;`-separated
    // attributes. Scanning each header individually, matching the cookie name
    // case-insensitively, and rejecting blank values ensures we only persist a
    // clean, minimal `Cookie` header value without leaking extraneous cookies.
    for (final String rawHeader in setCookieHeaders) {
      final int semicolonIndex = rawHeader.indexOf(';');
      final String cookiePair =
          (semicolonIndex >= 0
                  ? rawHeader.substring(0, semicolonIndex)
                  : rawHeader)
              .trim();
      if (cookiePair.isEmpty) {
        continue;
      }

      final int equalsIndex = cookiePair.indexOf('=');
      if (equalsIndex <= 0) {
        continue;
      }

      final String cookieName = cookiePair
          .substring(0, equalsIndex)
          .trim()
          .toLowerCase();
      final String cookieValue = cookiePair.substring(equalsIndex + 1).trim();

      if (cookieName == _canonicalCookieName && cookieValue.isNotEmpty) {
        return '$_canonicalCookieName=$cookieValue';
      }
    }

    return null;
  }
}

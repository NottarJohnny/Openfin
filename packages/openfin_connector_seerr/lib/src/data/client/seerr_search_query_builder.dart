import 'package:openfin_core/openfin_core.dart';

import 'seerr_api_paths.dart';

/// Builds strictly RFC 3986 percent-encoded relative request paths for Seerr
/// v1 full-text search (`GET api/v1/search`).
///
/// ### Seerr Validator Invariant
/// Seerr, Jellyseerr, and Overseerr validate `GET /api/v1/search` through
/// `express-openapi-validator` with `validateReservedCharacters` enabled, which
/// rejects any raw RFC 3986 reserved character (`[:/?#\[\]@!$&'()*+,;=]`) in
/// the raw `query` parameter with HTTP `400 Bad Request`.
///
/// Using [buildSearchRequestPath] avoids two common encoding pitfalls:
/// 1. `Dio`'s default `queryParameters` serializer uses
///    `Uri.encodeQueryComponent`, which form-encodes spaces as literal `+`.
///    Because `+` is an RFC 3986 reserved character, every multi-word query
///    fails validation with HTTP `400`.
/// 2. Dart's `Uri.encodeComponent` follows ECMAScript `encodeURIComponent`
///    semantics and leaves `!`, `'`, `(`, `)`, and `*` unencoded, which also
///    trigger HTTP `400` on titles containing apostrophes, exclamations, or
///    parentheses.
abstract final class SeerrSearchQueryBuilder {
  /// Matches one or more consecutive whitespace characters (spaces, tabs,
  /// newlines, and Unicode whitespace) for search query normalization.
  static final RegExp _consecutiveWhitespacePattern = RegExp(r'\s+');

  /// Matches the five RFC 3986 sub-delimiter reserved characters that Dart's
  /// `Uri.encodeComponent` intentionally leaves unencoded.
  static final RegExp _remainingRfc3986ReservedPattern = RegExp(r"[!'()*]");

  /// Uppercase percent-encodings for every character matched by
  /// [_remainingRfc3986ReservedPattern].
  static const Map<String, String> _remainingRfc3986ReservedEncodings =
      <String, String>{
        '!': '%21',
        "'": '%27',
        '(': '%28',
        ')': '%29',
        '*': '%2A',
      };

  /// Trims leading and trailing whitespace from [rawQuery] and collapses any
  /// internal run of whitespace into a single ASCII space (`' '`).
  ///
  /// Returns an empty string (`''`) when [rawQuery] contains only whitespace.
  static String normalizeQuery(String rawQuery) {
    final String trimmedQuery = rawQuery.trim();
    if (trimmedQuery.isEmpty) {
      return '';
    }
    return trimmedQuery.replaceAll(_consecutiveWhitespacePattern, ' ');
  }

  /// Percent-encodes [value] strictly according to RFC 3986 so the returned
  /// string contains only RFC 3986 unreserved characters
  /// (`A-Z`, `a-z`, `0-9`, `-`, `.`, `_`, `~`) and uppercase `%XX` sequences.
  static String encodeRfc3986Component(String value) {
    // WHY: Seerr/Jellyseerr/Overseerr runs `express-openapi-validator`'s
    // `validateReservedCharacters` check on the raw query string against the
    // full RFC 3986 reserved set `[:/?#\[\]@!$&'()*+,;=]`.
    // - `Uri.encodeQueryComponent` encodes spaces as `+`, which is in that
    //   reserved set and causes HTTP 400 on every multi-word search.
    // - `Uri.encodeComponent` encodes spaces as `%20` and percent-encodes
    //   13 of the 18 reserved characters, but leaves `!`, `'`, `(`, `)`, and
    //   `*` unencoded per ECMAScript `encodeURIComponent`, which also causes
    //   HTTP 400 on titles such as "Ocean's Eleven" or "Alien (1979)".
    // Post-encoding those remaining 5 characters guarantees strict RFC 3986
    // compliance with uppercase hex escapes (`%21`, `%27`, `%28`, `%29`, `%2A`).
    final String encodedComponent = Uri.encodeComponent(value);
    return encodedComponent.replaceAllMapped(_remainingRfc3986ReservedPattern, (
      Match reservedCharacterMatch,
    ) {
      final String matchedCharacter = reservedCharacterMatch.group(0)!;
      return _remainingRfc3986ReservedEncodings[matchedCharacter]!;
    });
  }

  /// Builds a strictly relative `api/v1/search?...` path from [request] with
  /// RFC 3986 percent-encoded `query` (and optional `language`) parameters.
  ///
  /// The returned path omits a leading `/` so `Dio` preserves any reverse-proxy
  /// subpath configured on `BaseOptions.baseUrl`.
  ///
  /// Throws an [ArgumentError] if `request.query` is empty after calling
  /// [normalizeQuery].
  static String buildSearchRequestPath(SearchSeerrCatalogueRequest request) {
    final String normalizedQuery = normalizeQuery(request.query);
    if (normalizedQuery.isEmpty) {
      throw ArgumentError.value(
        request.query,
        'request.query',
        'Seerr search query must not be empty after normalization.',
      );
    }

    final List<String> querySegments = <String>[
      'query=${encodeRfc3986Component(normalizedQuery)}',
      'page=${request.page}',
    ];

    final String trimmedLanguage = request.languageCode.trim();
    if (trimmedLanguage.isNotEmpty) {
      querySegments.add('language=${encodeRfc3986Component(trimmedLanguage)}');
    }

    return '${SeerrApiPaths.search}?${querySegments.join('&')}';
  }
}

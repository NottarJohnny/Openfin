/// Pure Unicode-aware utility that extracts up to 2 uppercase initials from a
/// person's display name for lightweight portrait fallback medallions.
///
/// Returns `null` when [name] is blank or contains no letter characters so the
/// caller can fall back to a neutral silhouette icon.
abstract final class PersonInitialsExtractor {
  static final RegExp _whitespacePattern = RegExp(r'\s+');
  static final RegExp _unicodeLetterPattern = RegExp(r'\p{L}', unicode: true);

  /// Extracts 1 or 2 uppercase initials from [name], or `null` when no letter
  /// characters exist.
  ///
  /// Single-word names yield a single uppercase initial (for example
  /// `'Zendaya'` -> `'Z'`). Multi-word names yield the first letter of the
  /// first letter-bearing token paired with the first letter of the last
  /// letter-bearing token (for example `'Keanu Reeves'` -> `'KR'`).
  static String? extractInitials(String name) {
    final String trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      return null;
    }

    final List<String> leadingLetters = <String>[];
    for (final String token in trimmedName.split(_whitespacePattern)) {
      if (token.isEmpty) {
        continue;
      }
      final RegExpMatch? letterMatch = _unicodeLetterPattern.firstMatch(token);
      final String? matchedLetter = letterMatch?.group(0);
      if (matchedLetter != null && matchedLetter.isNotEmpty) {
        leadingLetters.add(matchedLetter.toUpperCase());
      }
    }

    if (leadingLetters.isEmpty) {
      return null;
    }
    if (leadingLetters.length == 1) {
      return leadingLetters.first;
    }
    return '${leadingLetters.first}${leadingLetters.last}';
  }
}

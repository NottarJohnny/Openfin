/// Pure-Dart utility resolving ISO 639-1 (`en`, `fr`, `ja`) and ISO 639-2
/// (`eng`, `fre`, `fra`, `jpn`) language codes into normalized uppercase
/// two-letter display codes and corresponding regional flag emojis.
///
/// Keeps language pill rendering deterministic and offline-safe without
/// external localization packages or hardcoded prose.
abstract final class LanguageCodeFlagResolver {
  /// Mapping of normalized ISO 639-2 three-letter codes (bibliographic and
  /// terminological) to canonical ISO 639-1 two-letter codes.
  static const Map<String, String> _iso6392ToIso6391 = <String, String>{
    'eng': 'en',
    'fre': 'fr',
    'fra': 'fr',
    'spa': 'es',
    'ger': 'de',
    'deu': 'de',
    'ita': 'it',
    'por': 'pt',
    'jpn': 'ja',
    'kor': 'ko',
    'chi': 'zh',
    'zho': 'zh',
    'rus': 'ru',
    'ara': 'ar',
    'hin': 'hi',
    'dut': 'nl',
    'nld': 'nl',
    'pol': 'pl',
    'tur': 'tr',
    'swe': 'sv',
    'nor': 'no',
    'dan': 'da',
    'fin': 'fi',
    'cze': 'cs',
    'ces': 'cs',
    'hun': 'hu',
    'gre': 'el',
    'ell': 'el',
    'heb': 'he',
    'tha': 'th',
    'vie': 'vi',
    'ukr': 'uk',
    'rum': 'ro',
    'ron': 'ro',
    'ind': 'id',
  };

  /// Mapping of canonical lowercase ISO 639-1 language codes to representative
  /// regional flag emojis.
  static const Map<String, String> _languageFlags = <String, String>{
    'en': '🇬🇧',
    'fr': '🇫🇷',
    'es': '🇪🇸',
    'de': '🇩🇪',
    'it': '🇮🇹',
    'pt': '🇵🇹',
    'ja': '🇯🇵',
    'ko': '🇰🇷',
    'zh': '🇨🇳',
    'ru': '🇷🇺',
    'ar': '🇸🇦',
    'hi': '🇮🇳',
    'nl': '🇳🇱',
    'pl': '🇵🇱',
    'tr': '🇹🇷',
    'sv': '🇸🇪',
    'no': '🇳🇴',
    'da': '🇩🇰',
    'fi': '🇫🇮',
    'cs': '🇨🇿',
    'hu': '🇭🇺',
    'el': '🇬🇷',
    'he': '🇮🇱',
    'th': '🇹🇭',
    'vi': '🇻🇳',
    'uk': '🇺🇦',
    'ro': '🇷🇴',
    'id': '🇮🇩',
  };

  /// Normalizes [rawCode] (stripping region suffixes like `en-US` and mapping
  /// ISO 639-2 codes to ISO 639-1 when known) and returns a compact uppercase
  /// display label (for example `FR`, `EN`, `JA`).
  static String resolveDisplayCode(String rawCode) {
    final String normalizedBase = _normalizeBaseCode(rawCode);
    if (normalizedBase.isEmpty) {
      return '';
    }
    final String canonical =
        _iso6392ToIso6391[normalizedBase] ?? normalizedBase;
    return canonical.toUpperCase();
  }

  /// Resolves a representative flag emoji for [rawCode], or `null` when no
  /// standard flag mapping exists (for example `und` or uncommon codes).
  static String? resolveFlagEmoji(String rawCode) {
    final String normalizedBase = _normalizeBaseCode(rawCode);
    if (normalizedBase.isEmpty) {
      return null;
    }
    final String canonical =
        _iso6392ToIso6391[normalizedBase] ?? normalizedBase;
    return _languageFlags[canonical];
  }

  static String _normalizeBaseCode(String rawCode) {
    final String trimmed = rawCode.trim().toLowerCase();
    if (trimmed.isEmpty) {
      return '';
    }
    final int hyphenIndex = trimmed.indexOf('-');
    final int underscoreIndex = trimmed.indexOf('_');
    int splitIndex = -1;
    if (hyphenIndex > 0 && underscoreIndex > 0) {
      splitIndex = hyphenIndex < underscoreIndex
          ? hyphenIndex
          : underscoreIndex;
    } else if (hyphenIndex > 0) {
      splitIndex = hyphenIndex;
    } else if (underscoreIndex > 0) {
      splitIndex = underscoreIndex;
    }
    return splitIndex > 0 ? trimmed.substring(0, splitIndex) : trimmed;
  }
}

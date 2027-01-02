/// Formats raw Jellyfin Quick Connect pairing codes into spaced groups
/// optimized for 10-foot living-room legibility (for example, `482915` ->
/// `482 915`).
abstract final class JellyfinQuickConnectCodeFormatter {
  static const int _groupSize = 3;
  static final RegExp _whitespacePattern = RegExp(r'\s+');

  /// Strips whitespace from [rawCode] and inserts a single space every 3
  /// characters when the code length is at least 6 characters.
  static String formatForDisplay(String rawCode) {
    final String compactCode = rawCode
        .replaceAll(_whitespacePattern, '')
        .trim();
    if (compactCode.length < _groupSize * 2) {
      return compactCode;
    }

    final StringBuffer buffer = StringBuffer();
    for (int index = 0; index < compactCode.length; index++) {
      if (index > 0 && index % _groupSize == 0) {
        buffer.write(' ');
      }
      buffer.write(compactCode[index]);
    }
    return buffer.toString();
  }
}

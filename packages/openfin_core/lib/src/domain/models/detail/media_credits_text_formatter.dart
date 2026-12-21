/// Pure-Dart formatter for compact Key Credit value strings displayed inside
/// Media Detail views.
///
/// Keeps key-credit rows visually concise by displaying at most
/// [maxVisibleKeyCreditNames] (`5`) unique names joined with `", "` and
/// appending a localized overflow suffix (for example `+3 more` / `+3 autres`)
/// when additional names exist.
abstract final class MediaCreditsTextFormatter {
  /// Maximum number of individual names rendered inline before collapsing the
  /// remainder into a localized overflow suffix.
  static const int maxVisibleKeyCreditNames = 5;

  /// Formats [names] into a single display string capped at [maxVisibleNames].
  ///
  /// Returns an empty string when [names] is empty. When [names] exceeds
  /// [maxVisibleNames], invokes [overflowSuffixBuilder] with the exact count of
  /// omitted names and appends it after a single space.
  static String formatNames({
    required List<String> names,
    required String Function(int overflowCount) overflowSuffixBuilder,
    int maxVisibleNames = maxVisibleKeyCreditNames,
  }) {
    if (names.isEmpty || maxVisibleNames <= 0) {
      return '';
    }

    if (names.length <= maxVisibleNames) {
      return names.join(', ');
    }

    final String visibleNames = names.take(maxVisibleNames).join(', ');
    final int overflowCount = names.length - maxVisibleNames;
    final String overflowSuffix = overflowSuffixBuilder(overflowCount).trim();
    if (overflowSuffix.isEmpty) {
      return visibleNames;
    }
    return '$visibleNames $overflowSuffix';
  }
}

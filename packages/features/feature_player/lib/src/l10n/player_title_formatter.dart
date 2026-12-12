/// Formats movie and TV episode titles for the video player Top Bar and Up Next
/// card.
///
/// TV episodes with season & episode numbers render strictly as
/// `SxxExx — Episode Title` (with zero-padded two-digit season/episode indices);
/// movies render their clean trimmed title.
abstract final class PlayerTitleFormatter {
  /// Formats a media title from [title], [isSeries], optional [seasonNumber],
  /// and optional [episodeNumber].
  static String formatTitle({
    required String title,
    required bool isSeries,
    int? seasonNumber,
    int? episodeNumber,
  }) {
    final String trimmedTitle = title.trim();
    if (!isSeries || seasonNumber == null || episodeNumber == null) {
      return trimmedTitle;
    }

    final String paddedSeason = seasonNumber.toString().padLeft(2, '0');
    final String paddedEpisode = episodeNumber.toString().padLeft(2, '0');
    final String episodeCode = 'S${paddedSeason}E$paddedEpisode';

    if (trimmedTitle.isEmpty) {
      return episodeCode;
    }
    // Avoid duplicating the prefix if the caller already formatted `SxxExx`.
    if (trimmedTitle.startsWith(episodeCode)) {
      return trimmedTitle;
    }
    return '$episodeCode — $trimmedTitle';
  }
}

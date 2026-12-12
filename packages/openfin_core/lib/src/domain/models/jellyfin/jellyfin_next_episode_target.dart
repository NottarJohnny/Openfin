import 'package:meta/meta.dart';

/// Immutable metadata describing the next eligible TV episode for Up Next
/// display and seamless in-place Auto-Play transition.
@immutable
final class JellyfinNextEpisodeTarget {
  /// Creates an immutable [JellyfinNextEpisodeTarget].
  const JellyfinNextEpisodeTarget({
    required this.episodeId,
    required this.seriesId,
    required this.title,
    this.seriesTitle,
    this.seasonNumber,
    this.episodeNumber,
    this.thumbnailUrl,
    this.runTimeTicks,
  });

  /// Jellyfin identifier of the next eligible episode.
  final String episodeId;

  /// Parent Jellyfin TV series identifier.
  final String seriesId;

  /// Episode title (without `SxxExx` prefix; formatted by the player UI).
  final String title;

  /// Optional parent series title.
  final String? seriesTitle;

  /// Optional season number (`>= 1`; Specials `S00` are excluded).
  final int? seasonNumber;

  /// Optional episode index number within [seasonNumber].
  final int? episodeNumber;

  /// Optional fully resolved HTTPS thumbnail URL for the Up Next card backdrop.
  final String? thumbnailUrl;

  /// Optional episode runtime in Jellyfin ticks.
  final int? runTimeTicks;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinNextEpisodeTarget &&
        other.episodeId == episodeId &&
        other.seriesId == seriesId &&
        other.title == title &&
        other.seriesTitle == seriesTitle &&
        other.seasonNumber == seasonNumber &&
        other.episodeNumber == episodeNumber &&
        other.thumbnailUrl == thumbnailUrl &&
        other.runTimeTicks == runTimeTicks;
  }

  @override
  int get hashCode => Object.hash(
    episodeId,
    seriesId,
    title,
    seriesTitle,
    seasonNumber,
    episodeNumber,
    thumbnailUrl,
    runTimeTicks,
  );

  @override
  String toString() {
    return 'JellyfinNextEpisodeTarget('
        'episodeId: $episodeId, '
        'seriesId: $seriesId, '
        'title: $title, '
        'seasonNumber: $seasonNumber, '
        'episodeNumber: $episodeNumber'
        ')';
  }
}

import 'package:meta/meta.dart';

/// Immutable domain entity representing a single season of a Jellyfin TV
/// series returned by `GET Shows/{seriesId}/Seasons`.
@immutable
final class JellyfinSeasonItem {
  /// Creates an immutable [JellyfinSeasonItem].
  const JellyfinSeasonItem({
    required this.id,
    required this.seasonNumber,
    required this.name,
    this.isPlayed = false,
    this.unplayedEpisodeCount = 0,
    this.episodeCount = 0,
  });

  /// Unique Jellyfin season item identifier (`seasonId`).
  final String id;

  /// Numeric season index (`0` denotes `Specials`).
  final int seasonNumber;

  /// Display name reported by Jellyfin (for example `Season 1` or `Specials`).
  final String name;

  /// Whether every episode in this season has been marked watched.
  final bool isPlayed;

  /// Number of unplayed episodes remaining in this season.
  final int unplayedEpisodeCount;

  /// Total episode count reported for this season.
  final int episodeCount;

  /// Returns `true` when this season represents Specials (`seasonNumber == 0`).
  bool get isSpecials => seasonNumber == 0;

  /// Returns a copy of this season with updated watched counts.
  JellyfinSeasonItem copyWith({bool? isPlayed, int? unplayedEpisodeCount}) {
    return JellyfinSeasonItem(
      id: id,
      seasonNumber: seasonNumber,
      name: name,
      isPlayed: isPlayed ?? this.isPlayed,
      unplayedEpisodeCount: unplayedEpisodeCount ?? this.unplayedEpisodeCount,
      episodeCount: episodeCount,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinSeasonItem &&
        other.id == id &&
        other.seasonNumber == seasonNumber &&
        other.name == name &&
        other.isPlayed == isPlayed &&
        other.unplayedEpisodeCount == unplayedEpisodeCount &&
        other.episodeCount == episodeCount;
  }

  @override
  int get hashCode => Object.hash(
    id,
    seasonNumber,
    name,
    isPlayed,
    unplayedEpisodeCount,
    episodeCount,
  );

  @override
  String toString() {
    return 'JellyfinSeasonItem('
        'id: $id, '
        'seasonNumber: $seasonNumber, '
        'name: $name, '
        'isPlayed: $isPlayed, '
        'unplayedEpisodeCount: $unplayedEpisodeCount, '
        'episodeCount: $episodeCount'
        ')';
  }
}

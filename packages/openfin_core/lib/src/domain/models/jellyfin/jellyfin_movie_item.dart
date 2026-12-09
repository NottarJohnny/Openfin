import 'package:meta/meta.dart';

/// Immutable domain entity representing a Jellyfin movie rendered in the
/// Movies poster grid and temporary Detail preview.
@immutable
final class JellyfinMovieItem {
  /// Creates an immutable [JellyfinMovieItem].
  JellyfinMovieItem({
    required this.id,
    required this.title,
    this.releaseYear,
    this.runtimeMinutes,
    this.communityRating,
    this.overview,
    List<String> genres = const <String>[],
    this.posterUrl,
    this.isPlayed = false,
    this.isFavorite = false,
    this.playbackProgressFraction,
  }) : genres = List<String>.unmodifiable(genres);

  /// Unique Jellyfin item identifier.
  final String id;

  /// Movie display title.
  final String title;

  /// Optional four-digit production/release year.
  final int? releaseYear;

  /// Optional movie duration rounded to whole minutes.
  final int? runtimeMinutes;

  /// Optional community rating (`0.0`–`10.0`).
  final double? communityRating;

  /// Optional plot overview/synopsis.
  final String? overview;

  /// Unmodifiable list of genre names attached to this movie.
  final List<String> genres;

  /// Optional optimized HTTPS primary poster image URL.
  final String? posterUrl;

  /// Whether the authenticated user has marked this movie as watched.
  final bool isPlayed;

  /// Whether the authenticated user has marked this movie as a favorite.
  final bool isFavorite;

  /// Optional playback resume progress fraction strictly between `0.0` and
  /// `1.0` (`0 < fraction < 1`) when the movie is partially watched and not
  /// yet marked [isPlayed].
  final double? playbackProgressFraction;

  /// Returns `true` when [playbackProgressFraction] represents active
  /// mid-movie progress that should display a resume progress bar.
  bool get hasResumeProgress =>
      !isPlayed &&
      playbackProgressFraction != null &&
      playbackProgressFraction! > 0.0 &&
      playbackProgressFraction! < 1.0;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinMovieItem &&
        other.id == id &&
        other.title == title &&
        other.releaseYear == releaseYear &&
        other.runtimeMinutes == runtimeMinutes &&
        other.communityRating == communityRating &&
        other.overview == overview &&
        _areStringListsEqual(other.genres, genres) &&
        other.posterUrl == posterUrl &&
        other.isPlayed == isPlayed &&
        other.isFavorite == isFavorite &&
        other.playbackProgressFraction == playbackProgressFraction;
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    releaseYear,
    runtimeMinutes,
    communityRating,
    overview,
    Object.hashAll(genres),
    posterUrl,
    isPlayed,
    isFavorite,
    playbackProgressFraction,
  );

  @override
  String toString() {
    return 'JellyfinMovieItem('
        'id: $id, '
        'title: $title, '
        'releaseYear: $releaseYear, '
        'runtimeMinutes: $runtimeMinutes, '
        'communityRating: $communityRating, '
        'isPlayed: $isPlayed, '
        'isFavorite: $isFavorite, '
        'playbackProgressFraction: $playbackProgressFraction'
        ')';
  }

  static bool _areStringListsEqual(List<String> first, List<String> second) {
    if (first.length != second.length) {
      return false;
    }
    for (int index = 0; index < first.length; index += 1) {
      if (first[index] != second[index]) {
        return false;
      }
    }
    return true;
  }
}

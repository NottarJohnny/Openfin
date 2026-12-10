import 'package:meta/meta.dart';

import 'jellyfin_series_status.dart';

/// Immutable domain entity representing a Jellyfin TV series rendered in the
/// Series poster grid and temporary Detail preview.
@immutable
final class JellyfinSeriesItem {
  /// Creates an immutable [JellyfinSeriesItem].
  JellyfinSeriesItem({
    required this.id,
    required this.title,
    this.premiereYear,
    this.endYear,
    this.status = JellyfinSeriesStatus.unknown,
    this.communityRating,
    this.overview,
    List<String> genres = const <String>[],
    this.posterUrl,
    this.isPlayed = false,
    this.unplayedEpisodeCount = 0,
    this.isFavorite = false,
  }) : genres = List<String>.unmodifiable(genres);

  /// Unique Jellyfin item identifier.
  final String id;

  /// Series display title.
  final String title;

  /// Optional four-digit first-air / production year.
  final int? premiereYear;

  /// Optional four-digit end year extracted from Jellyfin's `EndDate`.
  final int? endYear;

  /// Normalized broadcast run status (`continuing`, `ended`, or `unknown`).
  final JellyfinSeriesStatus status;

  /// Optional community rating (`0.0`–`10.0`).
  final double? communityRating;

  /// Optional plot overview/synopsis.
  final String? overview;

  /// Unmodifiable list of genre names attached to this series.
  final List<String> genres;

  /// Optional optimized HTTPS primary poster image URL.
  final String? posterUrl;

  /// Whether the authenticated user has watched every episode in this series.
  final bool isPlayed;

  /// Number of unplayed episodes remaining for the authenticated user.
  ///
  /// Normalized to `0` whenever [isPlayed] is `true` or when the server omits
  /// or returns a non-positive value.
  final int unplayedEpisodeCount;

  /// Whether the authenticated user has marked this series as a favorite.
  final bool isFavorite;

  /// Returns `true` when the series is not fully played and has at least one
  /// unplayed episode to display in the top-right poster badge or detail view.
  bool get hasUnplayedEpisodes => !isPlayed && unplayedEpisodeCount > 0;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinSeriesItem &&
        other.id == id &&
        other.title == title &&
        other.premiereYear == premiereYear &&
        other.endYear == endYear &&
        other.status == status &&
        other.communityRating == communityRating &&
        other.overview == overview &&
        _areStringListsEqual(other.genres, genres) &&
        other.posterUrl == posterUrl &&
        other.isPlayed == isPlayed &&
        other.unplayedEpisodeCount == unplayedEpisodeCount &&
        other.isFavorite == isFavorite;
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    premiereYear,
    endYear,
    status,
    communityRating,
    overview,
    Object.hashAll(genres),
    posterUrl,
    isPlayed,
    unplayedEpisodeCount,
    isFavorite,
  );

  @override
  String toString() {
    return 'JellyfinSeriesItem('
        'id: $id, '
        'title: $title, '
        'premiereYear: $premiereYear, '
        'endYear: $endYear, '
        'status: $status, '
        'communityRating: $communityRating, '
        'isPlayed: $isPlayed, '
        'unplayedEpisodeCount: $unplayedEpisodeCount, '
        'isFavorite: $isFavorite'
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

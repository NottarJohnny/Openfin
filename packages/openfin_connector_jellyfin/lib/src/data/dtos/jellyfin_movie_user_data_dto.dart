import 'package:meta/meta.dart';

/// Raw JSON DTO representing the nested `UserData` watch-state object on a
/// Jellyfin media item.
@immutable
final class JellyfinMovieUserDataDto {
  /// Creates a [JellyfinMovieUserDataDto].
  const JellyfinMovieUserDataDto({
    this.isPlayed = false,
    this.isFavorite = false,
    this.playedPercentage,
    this.playbackPositionTicks,
  });

  /// Parses a Jellyfin `UserData` JSON object, returning [empty] when absent
  /// or malformed.
  factory JellyfinMovieUserDataDto.fromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      return empty;
    }

    final Object? rawPlayed = rawJson['Played'];
    final Object? rawIsFavorite = rawJson['IsFavorite'];
    final Object? rawPlayedPercentage = rawJson['PlayedPercentage'];
    final Object? rawPlaybackPositionTicks = rawJson['PlaybackPositionTicks'];

    return JellyfinMovieUserDataDto(
      isPlayed: rawPlayed is bool ? rawPlayed : false,
      isFavorite: rawIsFavorite is bool ? rawIsFavorite : false,
      playedPercentage: rawPlayedPercentage is num
          ? rawPlayedPercentage.toDouble()
          : null,
      playbackPositionTicks: rawPlaybackPositionTicks is num
          ? rawPlaybackPositionTicks.toInt()
          : null,
    );
  }

  /// Empty default watch-state used when `UserData` is omitted by the server.
  static const JellyfinMovieUserDataDto empty = JellyfinMovieUserDataDto();

  /// Whether Jellyfin marks the movie as fully watched (`Played`).
  final bool isPlayed;

  /// Whether the user has favorited the movie (`IsFavorite`).
  final bool isFavorite;

  /// Optional server-computed percentage (`0.0`–`100.0`) from
  /// `PlayedPercentage`.
  final double? playedPercentage;

  /// Optional playback resume offset in Jellyfin ticks (`10,000,000` ticks/s).
  final int? playbackPositionTicks;
}

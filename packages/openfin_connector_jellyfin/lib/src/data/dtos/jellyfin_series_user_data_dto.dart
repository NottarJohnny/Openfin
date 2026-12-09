import 'package:meta/meta.dart';

/// Raw JSON DTO representing the nested `UserData` watch-state object on a
/// Jellyfin `Series` item.
@immutable
final class JellyfinSeriesUserDataDto {
  /// Creates a [JellyfinSeriesUserDataDto].
  const JellyfinSeriesUserDataDto({
    this.isPlayed = false,
    this.isFavorite = false,
    this.unplayedItemCount,
  });

  /// Parses a Jellyfin `UserData` JSON object, returning [empty] when absent
  /// or malformed.
  factory JellyfinSeriesUserDataDto.fromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      return empty;
    }

    final Object? rawPlayed = rawJson['Played'];
    final Object? rawIsFavorite = rawJson['IsFavorite'];
    final Object? rawUnplayedItemCount = rawJson['UnplayedItemCount'];

    return JellyfinSeriesUserDataDto(
      isPlayed: rawPlayed is bool ? rawPlayed : false,
      isFavorite: rawIsFavorite is bool ? rawIsFavorite : false,
      unplayedItemCount: rawUnplayedItemCount is num
          ? rawUnplayedItemCount.toInt()
          : null,
    );
  }

  /// Empty default watch-state used when `UserData` is omitted by the server.
  static const JellyfinSeriesUserDataDto empty = JellyfinSeriesUserDataDto();

  /// Whether Jellyfin marks the series as fully watched (`Played`).
  final bool isPlayed;

  /// Whether the user has favorited the series (`IsFavorite`).
  final bool isFavorite;

  /// Optional count of unplayed episodes remaining (`UnplayedItemCount`).
  final int? unplayedItemCount;
}

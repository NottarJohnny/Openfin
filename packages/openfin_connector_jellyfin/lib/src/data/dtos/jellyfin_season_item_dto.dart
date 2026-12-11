import 'package:meta/meta.dart';

/// Raw JSON DTO representing a single Jellyfin `Season` item returned by
/// `GET Shows/{seriesId}/Seasons`.
@immutable
final class JellyfinSeasonItemDto {
  /// Creates a [JellyfinSeasonItemDto].
  const JellyfinSeasonItemDto({
    required this.id,
    required this.name,
    this.indexNumber,
    this.childCount,
    this.isPlayed = false,
    this.unplayedItemCount,
  });

  /// Parses a single Jellyfin season JSON object, returning `null` when
  /// malformed or missing a non-empty `Id` or `Name`.
  static JellyfinSeasonItemDto? tryFromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      return null;
    }

    final Object? rawId = rawJson['Id'];
    final Object? rawName = rawJson['Name'];
    if (rawId is! String || rawId.trim().isEmpty) {
      return null;
    }
    if (rawName is! String || rawName.trim().isEmpty) {
      return null;
    }

    final Object? rawIndexNumber = rawJson['IndexNumber'];
    final Object? rawChildCount = rawJson['ChildCount'];

    bool isPlayed = false;
    int? unplayedItemCount;
    final Object? rawUserData = rawJson['UserData'];
    if (rawUserData is Map<Object?, Object?>) {
      isPlayed = rawUserData['Played'] is bool
          ? rawUserData['Played']! as bool
          : false;
      final Object? rawUnplayed = rawUserData['UnplayedItemCount'];
      if (rawUnplayed is num) {
        unplayedItemCount = rawUnplayed.toInt();
      }
    }

    return JellyfinSeasonItemDto(
      id: rawId.trim(),
      name: rawName.trim(),
      indexNumber: rawIndexNumber is num ? rawIndexNumber.toInt() : null,
      childCount: rawChildCount is num ? rawChildCount.toInt() : null,
      isPlayed: isPlayed,
      unplayedItemCount: unplayedItemCount,
    );
  }

  /// Unique Jellyfin season identifier (`Id`).
  final String id;

  /// Display season name (`Name`, for example `Season 1` or `Specials`).
  final String name;

  /// Numeric season number (`IndexNumber`; `0` represents `Specials`).
  final int? indexNumber;

  /// Optional episode count reported on the season (`ChildCount`).
  final int? childCount;

  /// Whether every episode in the season is marked played (`UserData.Played`).
  final bool isPlayed;

  /// Optional count of unplayed episodes (`UserData.UnplayedItemCount`).
  final int? unplayedItemCount;
}

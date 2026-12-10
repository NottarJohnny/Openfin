import 'package:meta/meta.dart';

import 'jellyfin_series_user_data_dto.dart';

/// Raw JSON DTO representing a Jellyfin `Series` item returned by
/// `GET Users/{userId}/Items` (`IncludeItemTypes=Series`).
@immutable
final class JellyfinSeriesItemDto {
  /// Creates a [JellyfinSeriesItemDto].
  JellyfinSeriesItemDto({
    required this.id,
    required this.name,
    this.productionYear,
    this.endDate,
    this.status,
    this.communityRating,
    this.overview,
    List<String> genres = const <String>[],
    this.primaryImageTag,
    this.userData = JellyfinSeriesUserDataDto.empty,
  }) : genres = List<String>.unmodifiable(genres);

  /// Parses a single Jellyfin `Series` JSON object, returning `null` if the
  /// entry is malformed or lacks a non-empty `Id` / `Name`.
  static JellyfinSeriesItemDto? tryFromJson(Object? rawJson) {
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

    final Object? rawYear = rawJson['ProductionYear'];
    final Object? rawEndDate = rawJson['EndDate'];
    final Object? rawStatus = rawJson['Status'];
    final Object? rawCommunityRating = rawJson['CommunityRating'];
    final Object? rawOverview = rawJson['Overview'];
    final Object? rawGenres = rawJson['Genres'];
    final Object? rawImageTags = rawJson['ImageTags'];
    final Object? rawUserData = rawJson['UserData'];

    final List<String> parsedGenres = <String>[];
    if (rawGenres is List<Object?>) {
      for (final Object? candidate in rawGenres) {
        if (candidate is String && candidate.trim().isNotEmpty) {
          parsedGenres.add(candidate.trim());
        }
      }
    }

    String? primaryImageTag;
    if (rawImageTags is Map<Object?, Object?>) {
      final Object? rawPrimary = rawImageTags['Primary'];
      if (rawPrimary is String && rawPrimary.trim().isNotEmpty) {
        primaryImageTag = rawPrimary.trim();
      }
    }

    return JellyfinSeriesItemDto(
      id: rawId.trim(),
      name: rawName.trim(),
      productionYear: rawYear is num ? rawYear.toInt() : null,
      endDate: rawEndDate is String && rawEndDate.trim().isNotEmpty
          ? rawEndDate.trim()
          : null,
      status: rawStatus is String && rawStatus.trim().isNotEmpty
          ? rawStatus.trim()
          : null,
      communityRating: rawCommunityRating is num
          ? rawCommunityRating.toDouble()
          : null,
      overview: rawOverview is String && rawOverview.trim().isNotEmpty
          ? rawOverview.trim()
          : null,
      genres: parsedGenres,
      primaryImageTag: primaryImageTag,
      userData: JellyfinSeriesUserDataDto.fromJson(rawUserData),
    );
  }

  /// Unique Jellyfin item identifier (`Id`).
  final String id;

  /// Series title (`Name`).
  final String name;

  /// Optional first-air / production year (`ProductionYear`).
  final int? productionYear;

  /// Optional ISO-8601 end date string (`EndDate`).
  final String? endDate;

  /// Optional raw Jellyfin broadcast status string (`Status`, e.g. `Continuing`
  /// or `Ended`).
  final String? status;

  /// Optional community rating (`CommunityRating`).
  final double? communityRating;

  /// Optional synopsis (`Overview`).
  final String? overview;

  /// Unmodifiable list of genre names (`Genres`).
  final List<String> genres;

  /// Optional primary poster cache tag (`ImageTags.Primary`).
  final String? primaryImageTag;

  /// Nested watch-state metadata (`UserData`).
  final JellyfinSeriesUserDataDto userData;
}

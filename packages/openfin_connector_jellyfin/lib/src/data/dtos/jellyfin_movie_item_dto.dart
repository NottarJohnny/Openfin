import 'package:meta/meta.dart';

import 'jellyfin_movie_user_data_dto.dart';

/// Raw JSON DTO representing a Jellyfin `Movie` item returned by
/// `GET Users/{userId}/Items`.
@immutable
final class JellyfinMovieItemDto {
  /// Creates a [JellyfinMovieItemDto].
  JellyfinMovieItemDto({
    required this.id,
    required this.name,
    this.productionYear,
    this.runTimeTicks,
    this.communityRating,
    this.overview,
    List<String> genres = const <String>[],
    this.primaryImageTag,
    this.userData = JellyfinMovieUserDataDto.empty,
  }) : genres = List<String>.unmodifiable(genres);

  /// Parses a single Jellyfin `Movie` JSON object, returning `null` if the
  /// entry is malformed or lacks a non-empty `Id` / `Name`.
  static JellyfinMovieItemDto? tryFromJson(Object? rawJson) {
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
    final Object? rawRunTimeTicks = rawJson['RunTimeTicks'];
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

    return JellyfinMovieItemDto(
      id: rawId.trim(),
      name: rawName.trim(),
      productionYear: rawYear is num ? rawYear.toInt() : null,
      runTimeTicks: rawRunTimeTicks is num ? rawRunTimeTicks.toInt() : null,
      communityRating: rawCommunityRating is num
          ? rawCommunityRating.toDouble()
          : null,
      overview: rawOverview is String && rawOverview.trim().isNotEmpty
          ? rawOverview.trim()
          : null,
      genres: parsedGenres,
      primaryImageTag: primaryImageTag,
      userData: JellyfinMovieUserDataDto.fromJson(rawUserData),
    );
  }

  /// Unique Jellyfin item identifier (`Id`).
  final String id;

  /// Movie title (`Name`).
  final String name;

  /// Optional production/release year (`ProductionYear`).
  final int? productionYear;

  /// Optional total movie runtime in Jellyfin ticks (`RunTimeTicks`).
  final int? runTimeTicks;

  /// Optional community rating (`CommunityRating`).
  final double? communityRating;

  /// Optional synopsis (`Overview`).
  final String? overview;

  /// Unmodifiable list of genre names (`Genres`).
  final List<String> genres;

  /// Optional primary poster cache tag (`ImageTags.Primary`).
  final String? primaryImageTag;

  /// Nested watch-state metadata (`UserData`).
  final JellyfinMovieUserDataDto userData;
}

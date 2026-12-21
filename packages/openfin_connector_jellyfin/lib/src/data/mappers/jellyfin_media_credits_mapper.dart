import 'package:openfin_core/openfin_core.dart';

import '../dtos/jellyfin_person_dto.dart';
import 'jellyfin_image_url_builder.dart';

/// Maps raw Jellyfin `People[]` and `Studios[]` detail metadata into a
/// normalized, source-agnostic [MediaCredits] domain entity.
///
/// Applies case-insensitive deduplication across crew and studios, resolves
/// series Creator → Director label fallback, builds reverse-proxy-safe person
/// portrait URLs only when both `Id` and `PrimaryImageTag` are present, and
/// caps cast members at 20.
abstract final class JellyfinMediaCreditsMapper {
  static const String _directorType = 'director';
  static const String _creatorType = 'creator';
  static const String _writerType = 'writer';
  static const String _actorType = 'actor';

  /// Converts [people] and [studios] for a Jellyfin movie or series into
  /// [MediaCredits].
  static MediaCredits toDomain({
    required List<JellyfinPersonDto> people,
    required List<String> studios,
    required bool isSeries,
    required String canonicalServerUrl,
  }) {
    final List<String> rawCreators = <String>[];
    final List<String> rawDirectors = <String>[];
    final List<String> rawWriters = <String>[];
    final List<MediaCastMember> rawCast = <MediaCastMember>[];

    for (final JellyfinPersonDto person in people) {
      final String? normalizedType = person.type?.trim().toLowerCase();
      switch (normalizedType) {
        case _creatorType:
          rawCreators.add(person.name);
        case _directorType:
          rawDirectors.add(person.name);
        case _writerType:
          rawWriters.add(person.name);
        case _actorType:
          // WHY: Only emit a Jellyfin person portrait URL when both `Id` and
          // `PrimaryImageTag` are non-empty; Jellyfin returns HTTP 404 for
          // persons lacking a primary image tag, so omitting the URL lets the
          // UI immediately render its glass-tinted initials/silhouette
          // fallback with zero failed network requests.
          final String? portraitUrl =
              JellyfinImageUrlBuilder.buildPersonPortraitUrl(
                canonicalServerUrl: canonicalServerUrl,
                personId: person.id,
                primaryImageTag: person.primaryImageTag,
              );
          rawCast.add(
            MediaCastMember(
              id: person.id,
              name: person.name,
              role: person.role,
              profileImageUrl: portraitUrl,
            ),
          );
        default:
          break;
      }
    }

    final List<String> uniqueCreators = MediaCreditsNormalizer.deduplicateNames(
      rawCreators,
    );
    final List<String> uniqueDirectors =
        MediaCreditsNormalizer.deduplicateNames(rawDirectors);
    final List<String> uniqueWriters = MediaCreditsNormalizer.deduplicateNames(
      rawWriters,
    );
    final List<String> uniqueStudios = MediaCreditsNormalizer.deduplicateNames(
      studios,
    );
    final List<MediaCastMember> normalizedCast =
        MediaCreditsNormalizer.deduplicateAndCapCast(rawCast);

    final MediaPrimaryCrewRole primaryCrewRole;
    final List<String> primaryCrewNames;
    if (isSeries) {
      if (uniqueCreators.isNotEmpty) {
        primaryCrewRole = MediaPrimaryCrewRole.creator;
        primaryCrewNames = uniqueCreators;
      } else if (uniqueDirectors.isNotEmpty) {
        primaryCrewRole = MediaPrimaryCrewRole.director;
        primaryCrewNames = uniqueDirectors;
      } else {
        primaryCrewRole = MediaPrimaryCrewRole.creator;
        primaryCrewNames = const <String>[];
      }
    } else {
      primaryCrewRole = MediaPrimaryCrewRole.director;
      primaryCrewNames = uniqueDirectors;
    }

    final MediaCredits mappedCredits = MediaCredits(
      primaryCrewRole: primaryCrewRole,
      primaryCrewNames: primaryCrewNames,
      writers: uniqueWriters,
      studios: uniqueStudios,
      cast: normalizedCast,
    );
    return mappedCredits.hasAnyCredits ? mappedCredits : MediaCredits.empty;
  }
}

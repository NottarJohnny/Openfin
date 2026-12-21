import 'package:meta/meta.dart';

import 'media_cast_member.dart';
import 'media_primary_crew_role.dart';
import 'media_studio_role.dart';

/// Immutable unified Extended Metadata & Credits container shared by both
/// Jellyfin (`JellyfinMediaDetail`) and Seerr (`SeerrMediaDetail`) items.
///
/// Key-credit lists ([primaryCrewNames], [writers], [studios]) store the full
/// deduplicated collections so presentation mappers can compute exact
/// singular/plural labels and `+{count} more` overflow indicators without
/// losing count accuracy. [cast] is deduplicated and capped at 20 entries by
/// `MediaCreditsNormalizer`.
@immutable
final class MediaCredits {
  /// Creates an immutable [MediaCredits] instance wrapping all collections as
  /// unmodifiable lists.
  MediaCredits({
    this.primaryCrewRole = MediaPrimaryCrewRole.director,
    Iterable<String> primaryCrewNames = const <String>[],
    Iterable<String> writers = const <String>[],
    this.studioRole = MediaStudioRole.studio,
    Iterable<String> studios = const <String>[],
    Iterable<MediaCastMember> cast = const <MediaCastMember>[],
  }) : primaryCrewNames = List<String>.unmodifiable(primaryCrewNames),
       writers = List<String>.unmodifiable(writers),
       studios = List<String>.unmodifiable(studios),
       cast = List<MediaCastMember>.unmodifiable(cast);

  const MediaCredits._empty()
    : primaryCrewRole = MediaPrimaryCrewRole.director,
      primaryCrewNames = const <String>[],
      writers = const <String>[],
      studioRole = MediaStudioRole.studio,
      studios = const <String>[],
      cast = const <MediaCastMember>[];

  /// Canonical empty credits instance returned when no credits are present.
  static const MediaCredits empty = MediaCredits._empty();

  /// Resolved label role (`director` or `creator`) for [primaryCrewNames].
  final MediaPrimaryCrewRole primaryCrewRole;

  /// Full deduplicated list of primary creative lead names (directors or
  /// series creators).
  final List<String> primaryCrewNames;

  /// Full deduplicated list of writer / screenwriter names.
  final List<String> writers;

  /// Resolved label role (`studio` or `network`) for [studios].
  final MediaStudioRole studioRole;

  /// Full deduplicated list of production studio or broadcast network names.
  final List<String> studios;

  /// Deduplicated list of cast members, capped at 20 entries.
  final List<MediaCastMember> cast;

  /// Returns `true` when at least one primary creative lead or writer exists.
  bool get hasCrew => primaryCrewNames.isNotEmpty || writers.isNotEmpty;

  /// Returns `true` when at least one studio or network exists.
  bool get hasStudios => studios.isNotEmpty;

  /// Returns `true` when at least one cast member exists.
  bool get hasCast => cast.isNotEmpty;

  /// Returns `true` when any crew, studio/network, or cast entry exists.
  bool get hasAnyCredits => hasCrew || hasStudios || hasCast;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is MediaCredits &&
        other.primaryCrewRole == primaryCrewRole &&
        _areListsEqual<String>(other.primaryCrewNames, primaryCrewNames) &&
        _areListsEqual<String>(other.writers, writers) &&
        other.studioRole == studioRole &&
        _areListsEqual<String>(other.studios, studios) &&
        _areListsEqual<MediaCastMember>(other.cast, cast);
  }

  @override
  int get hashCode => Object.hash(
    primaryCrewRole,
    Object.hashAll(primaryCrewNames),
    Object.hashAll(writers),
    studioRole,
    Object.hashAll(studios),
    Object.hashAll(cast),
  );

  @override
  String toString() {
    return 'MediaCredits('
        'primaryCrewRole: $primaryCrewRole, '
        'primaryCrewCount: ${primaryCrewNames.length}, '
        'writersCount: ${writers.length}, '
        'studioRole: $studioRole, '
        'studiosCount: ${studios.length}, '
        'castCount: ${cast.length}'
        ')';
  }

  static bool _areListsEqual<T>(List<T> first, List<T> second) {
    if (first.length != second.length) {
      return false;
    }
    for (int itemIndex = 0; itemIndex < first.length; itemIndex += 1) {
      if (first[itemIndex] != second[itemIndex]) {
        return false;
      }
    }
    return true;
  }
}

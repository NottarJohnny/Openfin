import 'package:openfin_core/openfin_core.dart';

/// Pure-Dart resolver that orders Jellyfin TV series seasons and determines
/// which season should be selected by default when opening a series detail.
///
/// ### Ordering & Default Selection Invariants
/// - **Specials last**: Jellyfin returns `Season 0` (`Specials`) with
///   `seasonNumber == 0`. Placing `Specials` after numbered seasons (`1, 2, …`)
///   keeps the user's primary viewing progression at the leading edge of the
///   horizontal season pill rail.
/// - **NextUp precedence**: When Jellyfin reports a `NextUp` episode whose
///   season is present in [seasons], that season takes top priority so the
///   user lands directly on their active episode.
/// - **Unwatched fallback**: Otherwise, the first non-special season with
///   unwatched episodes (`!isPlayed || unplayedEpisodeCount > 0`) is selected,
///   falling back to the first non-special season and finally the first
///   available season (for specials-only series).
abstract final class LibraryDefaultSeasonResolver {
  /// Returns an unmodifiable copy of [seasons] ordered ascending by
  /// `seasonNumber` with `Specials` (`seasonNumber == 0`) placed last.
  static List<JellyfinSeasonItem> sortSeasons(
    Iterable<JellyfinSeasonItem> seasons,
  ) {
    final List<JellyfinSeasonItem> sorted = List<JellyfinSeasonItem>.of(
      seasons,
    );
    sorted.sort((JellyfinSeasonItem first, JellyfinSeasonItem second) {
      if (first.isSpecials && !second.isSpecials) {
        return 1;
      }
      if (!first.isSpecials && second.isSpecials) {
        return -1;
      }
      return first.seasonNumber.compareTo(second.seasonNumber);
    });
    return List<JellyfinSeasonItem>.unmodifiable(sorted);
  }

  /// Resolves the default `seasonNumber` to display for a Jellyfin series,
  /// returning `null` when [seasons] is empty.
  static int? resolveDefaultSeasonNumber({
    required List<JellyfinSeasonItem> seasons,
    JellyfinEpisodeItem? nextUpEpisode,
  }) {
    if (seasons.isEmpty) {
      return null;
    }

    // Priority 1: Season containing Jellyfin's NextUp episode.
    if (nextUpEpisode != null) {
      for (final JellyfinSeasonItem season in seasons) {
        if (season.seasonNumber == nextUpEpisode.seasonNumber) {
          return season.seasonNumber;
        }
      }
    }

    // Priority 2: First non-special season that still has unwatched episodes.
    for (final JellyfinSeasonItem season in seasons) {
      if (!season.isSpecials &&
          (!season.isPlayed || season.unplayedEpisodeCount > 0)) {
        return season.seasonNumber;
      }
    }

    // Priority 3: First non-special season (when all numbered seasons are watched).
    for (final JellyfinSeasonItem season in seasons) {
      if (!season.isSpecials) {
        return season.seasonNumber;
      }
    }

    // Priority 4: First season (e.g., specials-only series).
    return seasons.first.seasonNumber;
  }
}

import 'package:openfin_core/openfin_core.dart';

/// Pure-Dart resolver ordering Seerr TV series seasons (`Specials` / `0` last)
/// and selecting the default initial season (`Season 1` / first non-special
/// season, falling back to the first available season).
abstract final class CatalogueDefaultSeasonResolver {
  /// Returns an unmodifiable copy of [seasons] ordered ascending by
  /// `seasonNumber` with `Specials` (`seasonNumber == 0`) placed last.
  static List<SeerrSeasonSummary> sortSeasons(
    Iterable<SeerrSeasonSummary> seasons,
  ) {
    final List<SeerrSeasonSummary> sorted = List<SeerrSeasonSummary>.of(
      seasons,
    );
    sorted.sort((SeerrSeasonSummary first, SeerrSeasonSummary second) {
      if (first.isSpecials && !second.isSpecials) {
        return 1;
      }
      if (!first.isSpecials && second.isSpecials) {
        return -1;
      }
      return first.seasonNumber.compareTo(second.seasonNumber);
    });
    return List<SeerrSeasonSummary>.unmodifiable(sorted);
  }

  /// Resolves the default `seasonNumber` for a Seerr TV series, selecting
  /// `Season 1` (the first non-special season) by default and falling back to
  /// the first season for specials-only entries.
  static int? resolveDefaultSeasonNumber(List<SeerrSeasonSummary> seasons) {
    if (seasons.isEmpty) {
      return null;
    }
    for (final SeerrSeasonSummary season in seasons) {
      if (!season.isSpecials) {
        return season.seasonNumber;
      }
    }
    return seasons.first.seasonNumber;
  }
}

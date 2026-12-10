import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('JellyfinSeriesFilterCriteriaTest', () {
    // Context: Default criteria with no non-default sort or filter fields set.
    // Expected result: activeFilterCount is 0, hasActiveFilters is false, and isDefault is true.
    test('defaults_noOverrides_reportsZeroActiveFilters', () {
      const JellyfinSeriesFilterCriteria criteria =
          JellyfinSeriesFilterCriteria.defaults;

      expect(criteria.activeFilterCount, 0);
      expect(criteria.hasActiveFilters, isFalse);
      expect(criteria.isDefault, isTrue);
      expect(criteria.premiereYearFrom, isNull);
      expect(criteria.premiereYearTo, isNull);
      expect(criteria.minCommunityRating, isNull);
    });

    // Context: Premiere year range has only from, only to, or both bounds set.
    // Expected result: Any combination of premiereYearFrom/premiereYearTo counts as a single (+1) active filter.
    test('activeFilterCount_yearRangeBounds_countsAsSingleFilter', () {
      const JellyfinSeriesFilterCriteria fromOnly =
          JellyfinSeriesFilterCriteria(premiereYearFrom: 2012);
      const JellyfinSeriesFilterCriteria toOnly = JellyfinSeriesFilterCriteria(
        premiereYearTo: 2024,
      );
      const JellyfinSeriesFilterCriteria bothBounds =
          JellyfinSeriesFilterCriteria(
            premiereYearFrom: 2012,
            premiereYearTo: 2024,
          );

      expect(fromOnly.activeFilterCount, 1);
      expect(toOnly.activeFilterCount, 1);
      expect(bothBounds.activeFilterCount, 1);
      expect(bothBounds.hasActiveFilters, isTrue);
      expect(bothBounds.isDefault, isFalse);
    });

    // Context: Every supported sort and filter dimension is active simultaneously.
    // Expected result: activeFilterCount equals 6 (sort, genre, premiere year range, min rating, watched status, favorites).
    test('activeFilterCount_allDimensionsActive_returnsSix', () {
      const JellyfinSeriesFilterCriteria criteria =
          JellyfinSeriesFilterCriteria(
            sortField: JellyfinSeriesSortField.communityRating,
            sortOrder: SortOrder.descending,
            genreId: 'genre-drama',
            premiereYearFrom: 2010,
            premiereYearTo: 2025,
            minCommunityRating: 8.2,
            watchedFilter: JellyfinWatchedFilter.unwatched,
            favoritesOnly: true,
          );

      expect(criteria.activeFilterCount, 6);
      expect(criteria.hasActiveFilters, isTrue);
    });

    // Context: Whitespace-only genreId is supplied.
    // Expected result: activeFilterCount ignores blank genreId and remains 0.
    test('activeFilterCount_blankGenreId_ignoresWhitespace', () {
      const JellyfinSeriesFilterCriteria criteria =
          JellyfinSeriesFilterCriteria(genreId: '  ');

      expect(criteria.activeFilterCount, 0);
      expect(criteria.hasActiveFilters, isFalse);
    });

    // Context: copyWith clears premiereYearFrom, premiereYearTo, minCommunityRating, and genreId individually.
    // Expected result: Explicit clear flags null out target fields while preserving all sibling fields.
    test('copyWith_clearFlags_nullsSelectedFieldsAndPreservesOthers', () {
      const JellyfinSeriesFilterCriteria initial = JellyfinSeriesFilterCriteria(
        sortField: JellyfinSeriesSortField.premiereDate,
        sortOrder: SortOrder.descending,
        genreId: 'genre-2',
        premiereYearFrom: 2008,
        premiereYearTo: 2022,
        minCommunityRating: 7.0,
        watchedFilter: JellyfinWatchedFilter.watched,
        favoritesOnly: true,
      );

      final JellyfinSeriesFilterCriteria cleared = initial.copyWith(
        clearGenreId: true,
        clearPremiereYearFrom: true,
        clearPremiereYearTo: true,
        clearMinCommunityRating: true,
      );

      expect(cleared.genreId, isNull);
      expect(cleared.premiereYearFrom, isNull);
      expect(cleared.premiereYearTo, isNull);
      expect(cleared.minCommunityRating, isNull);
      expect(cleared.sortField, JellyfinSeriesSortField.premiereDate);
      expect(cleared.sortOrder, SortOrder.descending);
      expect(cleared.watchedFilter, JellyfinWatchedFilter.watched);
      expect(cleared.favoritesOnly, isTrue);
      expect(cleared.activeFilterCount, 3);
    });

    // Context: withoutGenre is called when genreId is set versus already null.
    // Expected result: Clears genreId while preserving year/rating criteria, or returns the same instance if already null.
    test('withoutGenre_clearsGenreOnlyAndReturnsSameInstanceWhenNull', () {
      const JellyfinSeriesFilterCriteria withGenre =
          JellyfinSeriesFilterCriteria(
            genreId: 'genre-comedy',
            premiereYearFrom: 2018,
            minCommunityRating: 7.0,
          );

      final JellyfinSeriesFilterCriteria without = withGenre.withoutGenre();
      expect(without.genreId, isNull);
      expect(without.premiereYearFrom, 2018);
      expect(without.minCommunityRating, 7.0);
      expect(identical(without.withoutGenre(), without), isTrue);
    });

    // Context: Two instances have identical field values vs one differing year/rating field.
    // Expected result: Value equality, hashCode, and toString reflect premiereYearFrom, premiereYearTo, and minCommunityRating.
    test('equalityAndHashCode_comparesAllFieldsIncludingYearAndRating', () {
      const JellyfinSeriesFilterCriteria first = JellyfinSeriesFilterCriteria(
        premiereYearFrom: 2015,
        premiereYearTo: 2023,
        minCommunityRating: 8.5,
      );
      const JellyfinSeriesFilterCriteria identicalCopy =
          JellyfinSeriesFilterCriteria(
            premiereYearFrom: 2015,
            premiereYearTo: 2023,
            minCommunityRating: 8.5,
          );
      const JellyfinSeriesFilterCriteria differentYear =
          JellyfinSeriesFilterCriteria(
            premiereYearFrom: 2016,
            premiereYearTo: 2023,
            minCommunityRating: 8.5,
          );

      expect(first, equals(identicalCopy));
      expect(first.hashCode, equals(identicalCopy.hashCode));
      expect(first, isNot(equals(differentYear)));
      expect(first.toString(), contains('premiereYearFrom: 2015'));
      expect(first.toString(), contains('premiereYearTo: 2023'));
      expect(first.toString(), contains('minCommunityRating: 8.5'));
    });
  });
}

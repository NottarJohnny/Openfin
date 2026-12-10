import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('JellyfinMovieFilterCriteriaTest', () {
    // Context: Default criteria with no non-default sort or filter fields set.
    // Expected result: activeFilterCount is 0, hasActiveFilters is false, and isDefault is true.
    test('defaults_noOverrides_reportsZeroActiveFilters', () {
      const JellyfinMovieFilterCriteria criteria =
          JellyfinMovieFilterCriteria.defaults;

      expect(criteria.activeFilterCount, 0);
      expect(criteria.hasActiveFilters, isFalse);
      expect(criteria.isDefault, isTrue);
      expect(criteria.releaseYearFrom, isNull);
      expect(criteria.releaseYearTo, isNull);
      expect(criteria.minCommunityRating, isNull);
    });

    // Context: Release year range has only from, only to, or both bounds set.
    // Expected result: Any combination of releaseYearFrom/releaseYearTo counts as a single (+1) active filter.
    test('activeFilterCount_yearRangeBounds_countsAsSingleFilter', () {
      const JellyfinMovieFilterCriteria fromOnly = JellyfinMovieFilterCriteria(
        releaseYearFrom: 2010,
      );
      const JellyfinMovieFilterCriteria toOnly = JellyfinMovieFilterCriteria(
        releaseYearTo: 2024,
      );
      const JellyfinMovieFilterCriteria bothBounds =
          JellyfinMovieFilterCriteria(
            releaseYearFrom: 2010,
            releaseYearTo: 2024,
          );

      expect(fromOnly.activeFilterCount, 1);
      expect(toOnly.activeFilterCount, 1);
      expect(bothBounds.activeFilterCount, 1);
      expect(bothBounds.hasActiveFilters, isTrue);
      expect(bothBounds.isDefault, isFalse);
    });

    // Context: Every supported sort and filter dimension is active simultaneously.
    // Expected result: activeFilterCount equals 6 (sort, genre, year range, min rating, watched status, favorites).
    test('activeFilterCount_allDimensionsActive_returnsSix', () {
      const JellyfinMovieFilterCriteria criteria = JellyfinMovieFilterCriteria(
        sortField: JellyfinMovieSortField.communityRating,
        sortOrder: SortOrder.descending,
        genreId: 'genre-scifi',
        releaseYearFrom: 2000,
        releaseYearTo: 2025,
        minCommunityRating: 7.5,
        watchedFilter: JellyfinWatchedFilter.unwatched,
        favoritesOnly: true,
      );

      expect(criteria.activeFilterCount, 6);
      expect(criteria.hasActiveFilters, isTrue);
    });

    // Context: Whitespace-only genreId is supplied.
    // Expected result: activeFilterCount ignores blank genreId and remains 0.
    test('activeFilterCount_blankGenreId_ignoresWhitespace', () {
      const JellyfinMovieFilterCriteria criteria = JellyfinMovieFilterCriteria(
        genreId: '   ',
      );

      expect(criteria.activeFilterCount, 0);
      expect(criteria.hasActiveFilters, isFalse);
    });

    // Context: copyWith clears releaseYearFrom, releaseYearTo, minCommunityRating, and genreId individually.
    // Expected result: Explicit clear flags null out target fields while preserving all sibling fields.
    test('copyWith_clearFlags_nullsSelectedFieldsAndPreservesOthers', () {
      const JellyfinMovieFilterCriteria initial = JellyfinMovieFilterCriteria(
        sortField: JellyfinMovieSortField.releaseDate,
        sortOrder: SortOrder.descending,
        genreId: 'genre-1',
        releaseYearFrom: 1999,
        releaseYearTo: 2023,
        minCommunityRating: 8.0,
        watchedFilter: JellyfinWatchedFilter.watched,
        favoritesOnly: true,
      );

      final JellyfinMovieFilterCriteria cleared = initial.copyWith(
        clearGenreId: true,
        clearReleaseYearFrom: true,
        clearReleaseYearTo: true,
        clearMinCommunityRating: true,
      );

      expect(cleared.genreId, isNull);
      expect(cleared.releaseYearFrom, isNull);
      expect(cleared.releaseYearTo, isNull);
      expect(cleared.minCommunityRating, isNull);
      expect(cleared.sortField, JellyfinMovieSortField.releaseDate);
      expect(cleared.sortOrder, SortOrder.descending);
      expect(cleared.watchedFilter, JellyfinWatchedFilter.watched);
      expect(cleared.favoritesOnly, isTrue);
      expect(cleared.activeFilterCount, 3);
    });

    // Context: withoutGenre is called when genreId is set versus already null.
    // Expected result: Clears genreId while preserving year/rating criteria, or returns the same instance if already null.
    test('withoutGenre_clearsGenreOnlyAndReturnsSameInstanceWhenNull', () {
      const JellyfinMovieFilterCriteria withGenre = JellyfinMovieFilterCriteria(
        genreId: 'genre-action',
        releaseYearFrom: 2015,
        minCommunityRating: 6.5,
      );

      final JellyfinMovieFilterCriteria without = withGenre.withoutGenre();
      expect(without.genreId, isNull);
      expect(without.releaseYearFrom, 2015);
      expect(without.minCommunityRating, 6.5);
      expect(identical(without.withoutGenre(), without), isTrue);
    });

    // Context: Two instances have identical field values vs one differing year/rating field.
    // Expected result: Value equality, hashCode, and toString reflect releaseYearFrom, releaseYearTo, and minCommunityRating.
    test('equalityAndHashCode_comparesAllFieldsIncludingYearAndRating', () {
      const JellyfinMovieFilterCriteria first = JellyfinMovieFilterCriteria(
        releaseYearFrom: 2010,
        releaseYearTo: 2020,
        minCommunityRating: 7.5,
      );
      const JellyfinMovieFilterCriteria identicalCopy =
          JellyfinMovieFilterCriteria(
            releaseYearFrom: 2010,
            releaseYearTo: 2020,
            minCommunityRating: 7.5,
          );
      const JellyfinMovieFilterCriteria differentRating =
          JellyfinMovieFilterCriteria(
            releaseYearFrom: 2010,
            releaseYearTo: 2020,
            minCommunityRating: 8.0,
          );

      expect(first, equals(identicalCopy));
      expect(first.hashCode, equals(identicalCopy.hashCode));
      expect(first, isNot(equals(differentRating)));
      expect(first.toString(), contains('releaseYearFrom: 2010'));
      expect(first.toString(), contains('releaseYearTo: 2020'));
      expect(first.toString(), contains('minCommunityRating: 7.5'));
    });
  });
}

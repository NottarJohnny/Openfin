import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('JellyfinMovieFilterCriteriaTest', () {
    // Context: Filter criteria are initialized with JellyfinMovieFilterCriteria.defaults (Title A-Z, all genres, all watched states, favorites off).
    // Expected result: activeFilterCount returns 0, hasActiveFilters is false, and isDefault is true.
    test('activeFilterCount_defaults_returnsZero', () {
      const JellyfinMovieFilterCriteria criteria =
          JellyfinMovieFilterCriteria.defaults;

      expect(criteria.activeFilterCount, 0);
      expect(criteria.hasActiveFilters, isFalse);
      expect(criteria.isDefault, isTrue);
    });

    // Context: User combines a non-default sort order, genre ID, watched status filter, and favorites-only toggle.
    // Expected result: activeFilterCount counts each active non-default criterion (4) and hasActiveFilters is true.
    test(
      'activeFilterCount_combinedNonDefaultCriteria_countsEachCriterion',
      () {
        const JellyfinMovieFilterCriteria criteria =
            JellyfinMovieFilterCriteria(
              sortField: JellyfinMovieSortField.communityRating,
              sortOrder: SortOrder.descending,
              genreId: 'genre-scifi',
              watchedFilter: JellyfinWatchedFilter.unwatched,
              favoritesOnly: true,
            );

        expect(criteria.activeFilterCount, 4);
        expect(criteria.hasActiveFilters, isTrue);
        expect(criteria.isDefault, isFalse);
      },
    );

    // Context: Filter criteria include a genreId alongside custom sort, watched status, and favorites-only settings.
    // Expected result: withoutGenre() clears genreId while preserving sortField, sortOrder, watchedFilter, and favoritesOnly.
    test('withoutGenre_clearsGenrePreservingOtherCriteria', () {
      const JellyfinMovieFilterCriteria initial = JellyfinMovieFilterCriteria(
        sortField: JellyfinMovieSortField.releaseDate,
        sortOrder: SortOrder.descending,
        genreId: 'genre-action',
        watchedFilter: JellyfinWatchedFilter.watched,
        favoritesOnly: true,
      );

      final JellyfinMovieFilterCriteria cleared = initial.withoutGenre();

      expect(cleared.genreId, isNull);
      expect(cleared.sortField, JellyfinMovieSortField.releaseDate);
      expect(cleared.sortOrder, SortOrder.descending);
      expect(cleared.watchedFilter, JellyfinWatchedFilter.watched);
      expect(cleared.favoritesOnly, isTrue);
      expect(cleared.activeFilterCount, 3);
    });
  });
}

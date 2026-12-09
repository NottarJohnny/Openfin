import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('SeerrCatalogueFilterCriteriaTest', () {
    // Context: Default filter criteria have popularity descending sort and no constraints.
    // Expected result: activeFilterCount is 0, hasActiveFilters is false, and isDefault is true.
    test('activeFilterCount_defaults_returnsZero', () {
      const SeerrCatalogueFilterCriteria criteria =
          SeerrCatalogueFilterCriteria.defaults;

      expect(criteria.activeFilterCount, 0);
      expect(criteria.hasActiveFilters, isFalse);
      expect(criteria.isDefault, isTrue);
    });

    // Context: Multiple sort, genre, range, vote count, runtime, and language constraints are populated.
    // Expected result: activeFilterCount counts each active criterion once (grouping min/max ranges as one each).
    test('activeFilterCount_multipleConstraints_countsAll', () {
      const SeerrCatalogueFilterCriteria criteria =
          SeerrCatalogueFilterCriteria(
            sortField: SeerrCatalogueSortField.rating,
            sortOrder: SortOrder.ascending,
            genreId: 28,
            releaseYearFrom: 2010,
            releaseYearTo: 2024,
            minVoteAverage: 7.0,
            maxVoteAverage: 9.5,
            minVoteCount: 500,
            minRuntimeMinutes: 90,
            maxRuntimeMinutes: 150,
            originalLanguage: 'ja',
          );

      expect(criteria.activeFilterCount, 7);
      expect(criteria.hasActiveFilters, isTrue);
      expect(criteria.isDefault, isFalse);
    });

    // Context: Switching between Movies and Series invokes withoutGenre() on populated criteria.
    // Expected result: genreId is cleared to null while all shared sort, range, vote, runtime, and language criteria are preserved.
    test('withoutGenre_preservesOtherCriteria', () {
      const SeerrCatalogueFilterCriteria original =
          SeerrCatalogueFilterCriteria(
            sortField: SeerrCatalogueSortField.releaseDate,
            sortOrder: SortOrder.ascending,
            genreId: 878,
            releaseYearFrom: 2000,
            releaseYearTo: 2025,
            minVoteAverage: 6.5,
            maxVoteAverage: 9.0,
            minVoteCount: 250,
            minRuntimeMinutes: 80,
            maxRuntimeMinutes: 180,
            originalLanguage: 'fr',
          );

      final SeerrCatalogueFilterCriteria updated = original.withoutGenre();

      expect(updated.genreId, isNull);
      expect(updated.sortField, SeerrCatalogueSortField.releaseDate);
      expect(updated.sortOrder, SortOrder.ascending);
      expect(updated.releaseYearFrom, 2000);
      expect(updated.releaseYearTo, 2025);
      expect(updated.minVoteAverage, 6.5);
      expect(updated.maxVoteAverage, 9.0);
      expect(updated.minVoteCount, 250);
      expect(updated.minRuntimeMinutes, 80);
      expect(updated.maxRuntimeMinutes, 180);
      expect(updated.originalLanguage, 'fr');
      expect(updated.activeFilterCount, 6);
    });
  });
}

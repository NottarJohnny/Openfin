import 'package:feature_catalogue/feature_catalogue.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

void main() {
  group('CatalogueFilterValidatorTest', () {
    // Context: User enters coherent year, TMDB rating (0-10), minimum vote count, and runtime ranges.
    // Expected result: Returns a valid CatalogueFilterValidationResult containing the parsed SeerrCatalogueFilterCriteria with no field errors.
    test('validate_validRanges_returnsValid', () {
      final CatalogueFilterValidationResult result =
          CatalogueFilterValidator.validate(
            sortField: SeerrCatalogueSortField.rating,
            sortOrder: SortOrder.descending,
            genreId: 878,
            rawYearFrom: '2010',
            rawYearTo: '2024',
            rawMinRating: '6.5',
            rawMaxRating: '9,5',
            rawMinVoteCount: '250',
            rawMinRuntime: '85',
            rawMaxRuntime: '180',
            originalLanguage: ' fr ',
          );

      expect(result.isValid, isTrue);
      expect(result.releaseYearErrorKey, isNull);
      expect(result.ratingErrorKey, isNull);
      expect(result.minVoteCountErrorKey, isNull);
      expect(result.runtimeErrorKey, isNull);
      expect(result.criteria, isNotNull);
      expect(result.criteria!.sortField, SeerrCatalogueSortField.rating);
      expect(result.criteria!.genreId, 878);
      expect(result.criteria!.releaseYearFrom, 2010);
      expect(result.criteria!.releaseYearTo, 2024);
      expect(result.criteria!.minVoteAverage, 6.5);
      expect(result.criteria!.maxVoteAverage, 9.5);
      expect(result.criteria!.minVoteCount, 250);
      expect(result.criteria!.minRuntimeMinutes, 85);
      expect(result.criteria!.maxRuntimeMinutes, 180);
      expect(result.criteria!.originalLanguage, 'fr');
    });

    // Context: User enters inverted min > max ranges for release year, rating, and runtime, plus a negative vote count.
    // Expected result: Returns an invalid result with null criteria and exact per-field error keys.
    test('validate_minGreaterThanMax_returnsFieldErrors', () {
      final CatalogueFilterValidationResult result =
          CatalogueFilterValidator.validate(
            sortField: SeerrCatalogueSortField.popularity,
            sortOrder: SortOrder.descending,
            genreId: null,
            rawYearFrom: '2025',
            rawYearTo: '2020',
            rawMinRating: '8.5',
            rawMaxRating: '6.0',
            rawMinVoteCount: '-10',
            rawMinRuntime: '150',
            rawMaxRuntime: '90',
            originalLanguage: null,
          );

      expect(result.isValid, isFalse);
      expect(result.criteria, isNull);
      expect(
        result.releaseYearErrorKey,
        CatalogueFilterValidator.yearRangeInvalidKey,
      );
      expect(
        result.ratingErrorKey,
        CatalogueFilterValidator.ratingRangeInvalidKey,
      );
      expect(
        result.minVoteCountErrorKey,
        CatalogueFilterValidator.voteCountNegativeKey,
      );
      expect(
        result.runtimeErrorKey,
        CatalogueFilterValidator.runtimeRangeInvalidKey,
      );
    });
  });
}

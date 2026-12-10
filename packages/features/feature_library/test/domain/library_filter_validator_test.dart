import 'package:feature_library/src/domain/library_filter_validation_result.dart';
import 'package:feature_library/src/domain/library_filter_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LibraryFilterValidatorTest', () {
    const int fixedReferenceYear = 2026;

    // Context: All numeric filter fields are left empty or whitespace-only.
    // Expected result: Returns a valid result with null parsed values and zero error keys.
    test('validate_emptyInputs_returnsValidWithNullValues', () {
      final LibraryFilterValidationResult result =
          LibraryFilterValidator.validate(
            rawYearFrom: '  ',
            rawYearTo: '',
            rawMinRating: ' ',
            referenceYear: fixedReferenceYear,
          );

      expect(result.isValid, isTrue);
      expect(result.yearFrom, isNull);
      expect(result.yearTo, isNull);
      expect(result.minCommunityRating, isNull);
      expect(result.yearRangeErrorKey, isNull);
      expect(result.minRatingErrorKey, isNull);
    });

    // Context: Valid boundary year range (1888 .. 2031) and fractional rating using a French comma ('7,5').
    // Expected result: Parses integers and decimal rating accurately with zero errors.
    test('validate_validBoundsAndCommaDecimal_returnsParsedValues', () {
      final LibraryFilterValidationResult result =
          LibraryFilterValidator.validate(
            rawYearFrom: '1888',
            rawYearTo: '2031',
            rawMinRating: '7,5',
            referenceYear: fixedReferenceYear,
          );

      expect(result.isValid, isTrue);
      expect(result.yearFrom, 1888);
      expect(result.yearTo, 2031);
      expect(result.minCommunityRating, 7.5);
    });

    // Context: Year inputs contain non-integer text, out-of-bounds years, or inverted bounds (from > to).
    // Expected result: Emits the exact typed yearRangeErrorKey and suppresses parsed year outputs.
    test('validate_invalidYearInputs_returnsTypedYearErrors', () {
      final LibraryFilterValidationResult nonInteger =
          LibraryFilterValidator.validate(
            rawYearFrom: '20ab',
            rawYearTo: '',
            rawMinRating: '',
            referenceYear: fixedReferenceYear,
          );
      expect(nonInteger.isValid, isFalse);
      expect(
        nonInteger.yearRangeErrorKey,
        LibraryFilterValidator.invalidYearNumberKey,
      );
      expect(nonInteger.yearFrom, isNull);

      final LibraryFilterValidationResult tooOld =
          LibraryFilterValidator.validate(
            rawYearFrom: '1887',
            rawYearTo: '',
            rawMinRating: '',
            referenceYear: fixedReferenceYear,
          );
      expect(tooOld.isValid, isFalse);
      expect(
        tooOld.yearRangeErrorKey,
        LibraryFilterValidator.yearOutOfBoundsKey,
      );

      final LibraryFilterValidationResult tooFuture =
          LibraryFilterValidator.validate(
            rawYearFrom: '',
            rawYearTo: '2032',
            rawMinRating: '',
            referenceYear: fixedReferenceYear,
          );
      expect(tooFuture.isValid, isFalse);
      expect(
        tooFuture.yearRangeErrorKey,
        LibraryFilterValidator.yearOutOfBoundsKey,
      );

      final LibraryFilterValidationResult inverted =
          LibraryFilterValidator.validate(
            rawYearFrom: '2024',
            rawYearTo: '2020',
            rawMinRating: '',
            referenceYear: fixedReferenceYear,
          );
      expect(inverted.isValid, isFalse);
      expect(
        inverted.yearRangeErrorKey,
        LibraryFilterValidator.yearRangeInvertedKey,
      );
      expect(inverted.yearFrom, isNull);
      expect(inverted.yearTo, isNull);
    });

    // Context: Minimum community rating is non-numeric, negative, or exceeds 10.0.
    // Expected result: Emits the exact typed minRatingErrorKey and nulls minCommunityRating while preserving valid years.
    test('validate_invalidRatingInputs_returnsTypedRatingErrors', () {
      final LibraryFilterValidationResult nonNumeric =
          LibraryFilterValidator.validate(
            rawYearFrom: '2020',
            rawYearTo: '2024',
            rawMinRating: 'abc',
            referenceYear: fixedReferenceYear,
          );
      expect(nonNumeric.isValid, isFalse);
      expect(
        nonNumeric.minRatingErrorKey,
        LibraryFilterValidator.invalidRatingNumberKey,
      );
      expect(nonNumeric.minCommunityRating, isNull);
      expect(nonNumeric.yearFrom, 2020);
      expect(nonNumeric.yearTo, 2024);

      final LibraryFilterValidationResult belowZero =
          LibraryFilterValidator.validate(
            rawYearFrom: '',
            rawYearTo: '',
            rawMinRating: '-0.1',
            referenceYear: fixedReferenceYear,
          );
      expect(
        belowZero.minRatingErrorKey,
        LibraryFilterValidator.ratingOutOfBoundsKey,
      );

      final LibraryFilterValidationResult aboveTen =
          LibraryFilterValidator.validate(
            rawYearFrom: '',
            rawYearTo: '',
            rawMinRating: '10.1',
            referenceYear: fixedReferenceYear,
          );
      expect(
        aboveTen.minRatingErrorKey,
        LibraryFilterValidator.ratingOutOfBoundsKey,
      );
    });
  });
}

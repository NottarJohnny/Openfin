import 'library_filter_validation_result.dart';

/// Pure-Dart validator for numeric Library Filter Popup fields (release /
/// premiere year range and minimum community rating).
///
/// Validates:
/// - `yearFrom` and `yearTo`: optional whole integers within
///   `[minSupportedYear, currentYear + maxFutureYearOffset]`, with
///   `yearFrom <= yearTo` when both are provided.
/// - `minCommunityRating`: optional decimal (accepting `.` or `,` decimal
///   separators for FR/EN ergonomics) within `[0.0, 10.0]`.
abstract final class LibraryFilterValidator {
  /// Earliest valid cinema release year (`1888`, Roundhay Garden Scene).
  static const int minSupportedYear = 1888;

  /// Maximum years ahead of the current calendar year permitted for upcoming
  /// release/premiere metadata (`+5`).
  static const int maxFutureYearOffset = 5;

  /// Minimum valid Jellyfin community rating (`0.0`).
  static const double minSupportedRating = 0.0;

  /// Maximum valid Jellyfin community rating (`10.0`).
  static const double maxSupportedRating = 10.0;

  /// Validation error key when a year input is not a valid integer.
  static const String invalidYearNumberKey = 'library_validation_invalid_year';

  /// Validation error key when a year lies outside `[minSupportedYear, maxYear]`.
  static const String yearOutOfBoundsKey = 'library_validation_year_bounds';

  /// Validation error key when `yearFrom > yearTo`.
  static const String yearRangeInvertedKey = 'library_validation_year_inverted';

  /// Validation error key when the rating input is not a valid number.
  static const String invalidRatingNumberKey =
      'library_validation_invalid_rating';

  /// Validation error key when the rating lies outside `[0.0, 10.0]`.
  static const String ratingOutOfBoundsKey = 'library_validation_rating_bounds';

  /// Validates raw text values entered in the Library Filter Popup.
  ///
  /// Accepts an optional [referenceYear] override so unit tests remain
  /// deterministic and independent of the system clock.
  static LibraryFilterValidationResult validate({
    required String rawYearFrom,
    required String rawYearTo,
    required String rawMinRating,
    int? referenceYear,
  }) {
    final int maxSupportedYear =
        (referenceYear ?? DateTime.now().year) + maxFutureYearOffset;

    String? yearRangeErrorKey;
    int? parsedYearFrom;
    int? parsedYearTo;

    final String trimmedYearFrom = rawYearFrom.trim();
    final String trimmedYearTo = rawYearTo.trim();

    if (trimmedYearFrom.isNotEmpty) {
      final int? candidate = int.tryParse(trimmedYearFrom);
      if (candidate == null) {
        yearRangeErrorKey = invalidYearNumberKey;
      } else if (candidate < minSupportedYear || candidate > maxSupportedYear) {
        yearRangeErrorKey = yearOutOfBoundsKey;
      } else {
        parsedYearFrom = candidate;
      }
    }

    if (trimmedYearTo.isNotEmpty) {
      final int? candidate = int.tryParse(trimmedYearTo);
      if (candidate == null) {
        yearRangeErrorKey ??= invalidYearNumberKey;
      } else if (candidate < minSupportedYear || candidate > maxSupportedYear) {
        yearRangeErrorKey ??= yearOutOfBoundsKey;
      } else {
        parsedYearTo = candidate;
      }
    }

    if (yearRangeErrorKey == null &&
        parsedYearFrom != null &&
        parsedYearTo != null &&
        parsedYearFrom > parsedYearTo) {
      yearRangeErrorKey = yearRangeInvertedKey;
    }

    String? minRatingErrorKey;
    double? parsedMinRating;
    final String trimmedMinRating = rawMinRating.trim();
    if (trimmedMinRating.isNotEmpty) {
      // WHY: French keyboard layouts commonly enter decimal commas (`7,5`).
      // Normalizing `,` to `.` before parsing ensures both EN and FR users
      // can enter fractional ratings smoothly without validation friction.
      final String normalizedRating = trimmedMinRating.replaceAll(',', '.');
      final double? candidate = double.tryParse(normalizedRating);
      if (candidate == null || !candidate.isFinite) {
        minRatingErrorKey = invalidRatingNumberKey;
      } else if (candidate < minSupportedRating ||
          candidate > maxSupportedRating) {
        minRatingErrorKey = ratingOutOfBoundsKey;
      } else {
        parsedMinRating = candidate;
      }
    }

    return LibraryFilterValidationResult(
      yearFrom: yearRangeErrorKey == null ? parsedYearFrom : null,
      yearTo: yearRangeErrorKey == null ? parsedYearTo : null,
      minCommunityRating: minRatingErrorKey == null ? parsedMinRating : null,
      yearRangeErrorKey: yearRangeErrorKey,
      minRatingErrorKey: minRatingErrorKey,
    );
  }
}

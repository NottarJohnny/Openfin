import 'package:openfin_core/openfin_core.dart';

import 'catalogue_filter_validation_result.dart';

/// Pure-Dart validator for draft Catalogue filter form fields (release years,
/// TMDB rating `0–10`, minimum vote count, and runtime range in minutes).
abstract final class CatalogueFilterValidator {
  /// Error key indicating a non-numeric input string.
  static const String invalidNumberKey = 'invalidNumber';

  /// Error key indicating `releaseYearFrom > releaseYearTo`.
  static const String yearRangeInvalidKey = 'yearRangeInvalid';

  /// Error key indicating a TMDB rating outside `[0, 10]`.
  static const String ratingOutOfBoundsKey = 'ratingOutOfBounds';

  /// Error key indicating `minVoteAverage > maxVoteAverage`.
  static const String ratingRangeInvalidKey = 'ratingRangeInvalid';

  /// Error key indicating a negative minimum vote count.
  static const String voteCountNegativeKey = 'voteCountNegative';

  /// Error key indicating a negative runtime value.
  static const String runtimeNegativeKey = 'runtimeNegative';

  /// Error key indicating `minRuntimeMinutes > maxRuntimeMinutes`.
  static const String runtimeRangeInvalidKey = 'runtimeRangeInvalid';

  /// Minimum permitted TMDB average rating.
  static const double minimumRating = 0.0;

  /// Maximum permitted TMDB average rating.
  static const double maximumRating = 10.0;

  /// Validates raw text and selection inputs from the Glass Filter Popup and
  /// returns a [CatalogueFilterValidationResult].
  static CatalogueFilterValidationResult validate({
    required SeerrCatalogueSortField sortField,
    required SortOrder sortOrder,
    required int? genreId,
    required String rawYearFrom,
    required String rawYearTo,
    required String rawMinRating,
    required String rawMaxRating,
    required String rawMinVoteCount,
    required String rawMinRuntime,
    required String rawMaxRuntime,
    required String? originalLanguage,
  }) {
    String? releaseYearErrorKey;
    final ({int? value, bool hasError}) parsedYearFrom = _parseOptionalInt(
      rawYearFrom,
    );
    final ({int? value, bool hasError}) parsedYearTo = _parseOptionalInt(
      rawYearTo,
    );
    if (parsedYearFrom.hasError || parsedYearTo.hasError) {
      releaseYearErrorKey = invalidNumberKey;
    } else if (parsedYearFrom.value != null &&
        parsedYearTo.value != null &&
        parsedYearFrom.value! > parsedYearTo.value!) {
      releaseYearErrorKey = yearRangeInvalidKey;
    }

    String? ratingErrorKey;
    final ({double? value, bool hasError}) parsedMinRating =
        _parseOptionalDouble(rawMinRating);
    final ({double? value, bool hasError}) parsedMaxRating =
        _parseOptionalDouble(rawMaxRating);
    if (parsedMinRating.hasError || parsedMaxRating.hasError) {
      ratingErrorKey = invalidNumberKey;
    } else if ((parsedMinRating.value != null &&
            (parsedMinRating.value! < minimumRating ||
                parsedMinRating.value! > maximumRating)) ||
        (parsedMaxRating.value != null &&
            (parsedMaxRating.value! < minimumRating ||
                parsedMaxRating.value! > maximumRating))) {
      ratingErrorKey = ratingOutOfBoundsKey;
    } else if (parsedMinRating.value != null &&
        parsedMaxRating.value != null &&
        parsedMinRating.value! > parsedMaxRating.value!) {
      ratingErrorKey = ratingRangeInvalidKey;
    }

    String? minVoteCountErrorKey;
    final ({int? value, bool hasError}) parsedMinVoteCount = _parseOptionalInt(
      rawMinVoteCount,
    );
    if (parsedMinVoteCount.hasError) {
      minVoteCountErrorKey = invalidNumberKey;
    } else if (parsedMinVoteCount.value != null &&
        parsedMinVoteCount.value! < 0) {
      minVoteCountErrorKey = voteCountNegativeKey;
    }

    String? runtimeErrorKey;
    final ({int? value, bool hasError}) parsedMinRuntime = _parseOptionalInt(
      rawMinRuntime,
    );
    final ({int? value, bool hasError}) parsedMaxRuntime = _parseOptionalInt(
      rawMaxRuntime,
    );
    if (parsedMinRuntime.hasError || parsedMaxRuntime.hasError) {
      runtimeErrorKey = invalidNumberKey;
    } else if ((parsedMinRuntime.value != null &&
            parsedMinRuntime.value! < 0) ||
        (parsedMaxRuntime.value != null && parsedMaxRuntime.value! < 0)) {
      runtimeErrorKey = runtimeNegativeKey;
    } else if (parsedMinRuntime.value != null &&
        parsedMaxRuntime.value != null &&
        parsedMinRuntime.value! > parsedMaxRuntime.value!) {
      runtimeErrorKey = runtimeRangeInvalidKey;
    }

    final bool hasAnyError =
        releaseYearErrorKey != null ||
        ratingErrorKey != null ||
        minVoteCountErrorKey != null ||
        runtimeErrorKey != null;

    if (hasAnyError) {
      return CatalogueFilterValidationResult(
        releaseYearErrorKey: releaseYearErrorKey,
        ratingErrorKey: ratingErrorKey,
        minVoteCountErrorKey: minVoteCountErrorKey,
        runtimeErrorKey: runtimeErrorKey,
      );
    }

    final String? normalizedLanguage = originalLanguage?.trim();
    return CatalogueFilterValidationResult(
      criteria: SeerrCatalogueFilterCriteria(
        sortField: sortField,
        sortOrder: sortOrder,
        genreId: genreId,
        releaseYearFrom: parsedYearFrom.value,
        releaseYearTo: parsedYearTo.value,
        minVoteAverage: parsedMinRating.value,
        maxVoteAverage: parsedMaxRating.value,
        minVoteCount: parsedMinVoteCount.value,
        minRuntimeMinutes: parsedMinRuntime.value,
        maxRuntimeMinutes: parsedMaxRuntime.value,
        originalLanguage:
            (normalizedLanguage == null || normalizedLanguage.isEmpty)
            ? null
            : normalizedLanguage,
      ),
    );
  }

  static ({int? value, bool hasError}) _parseOptionalInt(String rawInput) {
    final String trimmed = rawInput.trim();
    if (trimmed.isEmpty) {
      return (value: null, hasError: false);
    }
    final int? parsed = int.tryParse(trimmed);
    if (parsed == null) {
      return (value: null, hasError: true);
    }
    return (value: parsed, hasError: false);
  }

  static ({double? value, bool hasError}) _parseOptionalDouble(
    String rawInput,
  ) {
    final String trimmed = rawInput.trim().replaceAll(',', '.');
    if (trimmed.isEmpty) {
      return (value: null, hasError: false);
    }
    final double? parsed = double.tryParse(trimmed);
    if (parsed == null || !parsed.isFinite) {
      return (value: null, hasError: true);
    }
    return (value: parsed, hasError: false);
  }
}

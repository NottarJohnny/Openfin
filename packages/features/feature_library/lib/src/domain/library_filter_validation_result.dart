import 'package:meta/meta.dart';

/// Immutable validation outcome produced by `LibraryFilterValidator` for the
/// unified Library Glass Filter Popup numeric inputs (release/premiere year
/// range and minimum community rating).
@immutable
final class LibraryFilterValidationResult {
  /// Creates an immutable [LibraryFilterValidationResult].
  const LibraryFilterValidationResult({
    this.yearFrom,
    this.yearTo,
    this.minCommunityRating,
    this.yearRangeErrorKey,
    this.minRatingErrorKey,
  });

  /// Validated inclusive lower year bound, or `null` when left empty or
  /// invalid.
  final int? yearFrom;

  /// Validated inclusive upper year bound, or `null` when left empty or
  /// invalid.
  final int? yearTo;

  /// Validated inclusive minimum community rating (`0.0` – `10.0`), or `null`
  /// when left empty or invalid.
  final double? minCommunityRating;

  /// Typed error key for the year range row when invalid, or `null` when valid.
  final String? yearRangeErrorKey;

  /// Typed error key for the minimum community rating field when invalid, or
  /// `null` when valid.
  final String? minRatingErrorKey;

  /// Returns `true` when both the year range and minimum rating inputs passed
  /// validation with zero errors.
  bool get isValid => yearRangeErrorKey == null && minRatingErrorKey == null;
}

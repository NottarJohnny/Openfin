import 'package:meta/meta.dart';

import '../../requests/base/sort_order.dart';
import 'seerr_catalogue_sort_field.dart';

/// Immutable value object describing the sort order and core TMDB/Seerr
/// discovery filter criteria applied to a Movies or Series catalogue feed.
@immutable
final class SeerrCatalogueFilterCriteria {
  /// Creates an immutable [SeerrCatalogueFilterCriteria].
  const SeerrCatalogueFilterCriteria({
    this.sortField = SeerrCatalogueSortField.popularity,
    this.sortOrder = SortOrder.descending,
    this.genreId,
    this.releaseYearFrom,
    this.releaseYearTo,
    this.minVoteAverage,
    this.maxVoteAverage,
    this.minVoteCount,
    this.minRuntimeMinutes,
    this.maxRuntimeMinutes,
    this.originalLanguage,
  });

  /// Default unfiltered discovery criteria (`popularity.desc`, no constraints).
  static const SeerrCatalogueFilterCriteria defaults =
      SeerrCatalogueFilterCriteria();

  /// Active sort dimension for Seerr discovery results.
  final SeerrCatalogueSortField sortField;

  /// Active sort direction paired with [sortField].
  final SortOrder sortOrder;

  /// Optional single TMDB genre identifier selected for the active media type.
  final int? genreId;

  /// Optional inclusive lower bound on release or first-air year.
  final int? releaseYearFrom;

  /// Optional inclusive upper bound on release or first-air year.
  final int? releaseYearTo;

  /// Optional inclusive lower bound on TMDB average rating (`0.0`–`10.0`).
  final double? minVoteAverage;

  /// Optional inclusive upper bound on TMDB average rating (`0.0`–`10.0`).
  final double? maxVoteAverage;

  /// Optional inclusive minimum TMDB vote count.
  final int? minVoteCount;

  /// Optional inclusive lower bound on runtime in minutes.
  final int? minRuntimeMinutes;

  /// Optional inclusive upper bound on runtime in minutes.
  final int? maxRuntimeMinutes;

  /// Optional ISO 639-1 original language code (for example `en`, `fr`, `ja`).
  final String? originalLanguage;

  /// Number of non-default sort/filter criteria currently active.
  ///
  /// Range pairs (year, rating, runtime) count as a single active criterion
  /// when at least one bound is populated so the Filter badge stays concise.
  int get activeFilterCount {
    int count = 0;
    if (sortField != defaults.sortField || sortOrder != defaults.sortOrder) {
      count += 1;
    }
    if (genreId != null) {
      count += 1;
    }
    if (releaseYearFrom != null || releaseYearTo != null) {
      count += 1;
    }
    if (minVoteAverage != null || maxVoteAverage != null) {
      count += 1;
    }
    if (minVoteCount != null) {
      count += 1;
    }
    if (minRuntimeMinutes != null || maxRuntimeMinutes != null) {
      count += 1;
    }
    final String? trimmedLanguage = originalLanguage?.trim();
    if (trimmedLanguage != null && trimmedLanguage.isNotEmpty) {
      count += 1;
    }
    return count;
  }

  /// Returns `true` when at least one non-default sort or filter criterion is
  /// active.
  bool get hasActiveFilters => activeFilterCount > 0;

  /// Returns `true` when every field matches [defaults].
  bool get isDefault => this == defaults;

  /// Returns a copy with [genreId] cleared while preserving all shared
  /// cross-media filters (sort, years, ratings, votes, runtime, language).
  ///
  /// Used when switching between Movies and Series because TMDB movie and TV
  /// genre identifiers are not interchangeable.
  SeerrCatalogueFilterCriteria withoutGenre() {
    if (genreId == null) {
      return this;
    }
    return copyWith(clearGenreId: true);
  }

  /// Returns an updated copy of these criteria with selective overrides or
  /// explicit field clears.
  SeerrCatalogueFilterCriteria copyWith({
    SeerrCatalogueSortField? sortField,
    SortOrder? sortOrder,
    int? genreId,
    bool clearGenreId = false,
    int? releaseYearFrom,
    bool clearReleaseYearFrom = false,
    int? releaseYearTo,
    bool clearReleaseYearTo = false,
    double? minVoteAverage,
    bool clearMinVoteAverage = false,
    double? maxVoteAverage,
    bool clearMaxVoteAverage = false,
    int? minVoteCount,
    bool clearMinVoteCount = false,
    int? minRuntimeMinutes,
    bool clearMinRuntimeMinutes = false,
    int? maxRuntimeMinutes,
    bool clearMaxRuntimeMinutes = false,
    String? originalLanguage,
    bool clearOriginalLanguage = false,
  }) {
    return SeerrCatalogueFilterCriteria(
      sortField: sortField ?? this.sortField,
      sortOrder: sortOrder ?? this.sortOrder,
      genreId: clearGenreId ? null : (genreId ?? this.genreId),
      releaseYearFrom: clearReleaseYearFrom
          ? null
          : (releaseYearFrom ?? this.releaseYearFrom),
      releaseYearTo: clearReleaseYearTo
          ? null
          : (releaseYearTo ?? this.releaseYearTo),
      minVoteAverage: clearMinVoteAverage
          ? null
          : (minVoteAverage ?? this.minVoteAverage),
      maxVoteAverage: clearMaxVoteAverage
          ? null
          : (maxVoteAverage ?? this.maxVoteAverage),
      minVoteCount: clearMinVoteCount
          ? null
          : (minVoteCount ?? this.minVoteCount),
      minRuntimeMinutes: clearMinRuntimeMinutes
          ? null
          : (minRuntimeMinutes ?? this.minRuntimeMinutes),
      maxRuntimeMinutes: clearMaxRuntimeMinutes
          ? null
          : (maxRuntimeMinutes ?? this.maxRuntimeMinutes),
      originalLanguage: clearOriginalLanguage
          ? null
          : (originalLanguage ?? this.originalLanguage),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SeerrCatalogueFilterCriteria &&
        other.sortField == sortField &&
        other.sortOrder == sortOrder &&
        other.genreId == genreId &&
        other.releaseYearFrom == releaseYearFrom &&
        other.releaseYearTo == releaseYearTo &&
        other.minVoteAverage == minVoteAverage &&
        other.maxVoteAverage == maxVoteAverage &&
        other.minVoteCount == minVoteCount &&
        other.minRuntimeMinutes == minRuntimeMinutes &&
        other.maxRuntimeMinutes == maxRuntimeMinutes &&
        other.originalLanguage == originalLanguage;
  }

  @override
  int get hashCode => Object.hash(
    sortField,
    sortOrder,
    genreId,
    releaseYearFrom,
    releaseYearTo,
    minVoteAverage,
    maxVoteAverage,
    minVoteCount,
    minRuntimeMinutes,
    maxRuntimeMinutes,
    originalLanguage,
  );

  @override
  String toString() {
    return 'SeerrCatalogueFilterCriteria('
        'sortField: $sortField, '
        'sortOrder: $sortOrder, '
        'genreId: $genreId, '
        'releaseYearFrom: $releaseYearFrom, '
        'releaseYearTo: $releaseYearTo, '
        'minVoteAverage: $minVoteAverage, '
        'maxVoteAverage: $maxVoteAverage, '
        'minVoteCount: $minVoteCount, '
        'minRuntimeMinutes: $minRuntimeMinutes, '
        'maxRuntimeMinutes: $maxRuntimeMinutes, '
        'originalLanguage: $originalLanguage'
        ')';
  }
}

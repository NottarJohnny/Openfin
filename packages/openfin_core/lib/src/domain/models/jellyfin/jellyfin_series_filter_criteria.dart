import 'package:meta/meta.dart';

import '../../requests/base/sort_order.dart';
import 'jellyfin_series_sort_field.dart';
import 'jellyfin_watched_filter.dart';

/// Immutable value object describing sort order, genre, premiere year range,
/// minimum community rating, watched status, and favorites criteria applied to
/// a Jellyfin TV series library query.
@immutable
final class JellyfinSeriesFilterCriteria {
  /// Creates an immutable [JellyfinSeriesFilterCriteria].
  const JellyfinSeriesFilterCriteria({
    this.sortField = JellyfinSeriesSortField.title,
    this.sortOrder = SortOrder.ascending,
    this.genreId,
    this.premiereYearFrom,
    this.premiereYearTo,
    this.minCommunityRating,
    this.watchedFilter = JellyfinWatchedFilter.all,
    this.favoritesOnly = false,
  });

  /// Default unfiltered criteria (Title A–Z, all genres, no year or rating
  /// bounds, all watched states, favorites filter off).
  static const JellyfinSeriesFilterCriteria defaults =
      JellyfinSeriesFilterCriteria();

  /// Active sort dimension for Jellyfin series results.
  final JellyfinSeriesSortField sortField;

  /// Active sort direction paired with [sortField].
  final SortOrder sortOrder;

  /// Optional Jellyfin genre identifier (`GenreIds`) selected by the user.
  final String? genreId;

  /// Optional inclusive lower premiere-year bound mapped to `MinPremiereDate`.
  final int? premiereYearFrom;

  /// Optional inclusive upper premiere-year bound mapped to `MaxPremiereDate`.
  final int? premiereYearTo;

  /// Optional inclusive minimum community rating (`0.0` – `10.0`) mapped to
  /// `MinCommunityRating`.
  final double? minCommunityRating;

  /// Active watched-status filter (`all`, `unwatched`, or `watched`).
  final JellyfinWatchedFilter watchedFilter;

  /// When `true`, restricts results to series marked as favorite (`IsFavorite`).
  final bool favoritesOnly;

  /// Number of non-default sort or filter criteria currently active.
  ///
  /// Used to drive the active-filter count badge on the Library Filter button.
  /// Setting either or both bounds of the premiere-year range counts as a
  /// single active filter (`+1`).
  int get activeFilterCount {
    int count = 0;
    if (sortField != defaults.sortField || sortOrder != defaults.sortOrder) {
      count += 1;
    }
    final String? trimmedGenreId = genreId?.trim();
    if (trimmedGenreId != null && trimmedGenreId.isNotEmpty) {
      count += 1;
    }
    if (premiereYearFrom != null || premiereYearTo != null) {
      count += 1;
    }
    if (minCommunityRating != null) {
      count += 1;
    }
    if (watchedFilter != defaults.watchedFilter) {
      count += 1;
    }
    if (favoritesOnly) {
      count += 1;
    }
    return count;
  }

  /// Returns `true` when at least one non-default sort or filter criterion is
  /// active.
  bool get hasActiveFilters => activeFilterCount > 0;

  /// Returns `true` when every field matches [defaults].
  bool get isDefault => this == defaults;

  /// Returns a copy with [genreId] cleared while preserving all other filter
  /// criteria.
  JellyfinSeriesFilterCriteria withoutGenre() {
    if (genreId == null) {
      return this;
    }
    return copyWith(clearGenreId: true);
  }

  /// Returns an updated copy of these criteria with selective overrides or
  /// explicit field clears.
  JellyfinSeriesFilterCriteria copyWith({
    JellyfinSeriesSortField? sortField,
    SortOrder? sortOrder,
    String? genreId,
    bool clearGenreId = false,
    int? premiereYearFrom,
    bool clearPremiereYearFrom = false,
    int? premiereYearTo,
    bool clearPremiereYearTo = false,
    double? minCommunityRating,
    bool clearMinCommunityRating = false,
    JellyfinWatchedFilter? watchedFilter,
    bool? favoritesOnly,
  }) {
    return JellyfinSeriesFilterCriteria(
      sortField: sortField ?? this.sortField,
      sortOrder: sortOrder ?? this.sortOrder,
      genreId: clearGenreId ? null : (genreId ?? this.genreId),
      premiereYearFrom: clearPremiereYearFrom
          ? null
          : (premiereYearFrom ?? this.premiereYearFrom),
      premiereYearTo: clearPremiereYearTo
          ? null
          : (premiereYearTo ?? this.premiereYearTo),
      minCommunityRating: clearMinCommunityRating
          ? null
          : (minCommunityRating ?? this.minCommunityRating),
      watchedFilter: watchedFilter ?? this.watchedFilter,
      favoritesOnly: favoritesOnly ?? this.favoritesOnly,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinSeriesFilterCriteria &&
        other.sortField == sortField &&
        other.sortOrder == sortOrder &&
        other.genreId == genreId &&
        other.premiereYearFrom == premiereYearFrom &&
        other.premiereYearTo == premiereYearTo &&
        other.minCommunityRating == minCommunityRating &&
        other.watchedFilter == watchedFilter &&
        other.favoritesOnly == favoritesOnly;
  }

  @override
  int get hashCode => Object.hash(
    sortField,
    sortOrder,
    genreId,
    premiereYearFrom,
    premiereYearTo,
    minCommunityRating,
    watchedFilter,
    favoritesOnly,
  );

  @override
  String toString() {
    return 'JellyfinSeriesFilterCriteria('
        'sortField: $sortField, '
        'sortOrder: $sortOrder, '
        'genreId: $genreId, '
        'premiereYearFrom: $premiereYearFrom, '
        'premiereYearTo: $premiereYearTo, '
        'minCommunityRating: $minCommunityRating, '
        'watchedFilter: $watchedFilter, '
        'favoritesOnly: $favoritesOnly'
        ')';
  }
}

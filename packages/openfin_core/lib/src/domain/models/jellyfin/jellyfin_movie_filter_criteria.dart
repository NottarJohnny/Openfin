import 'package:meta/meta.dart';

import '../../requests/base/sort_order.dart';
import 'jellyfin_movie_sort_field.dart';
import 'jellyfin_watched_filter.dart';

/// Immutable value object describing sort order, genre, release year range,
/// minimum community rating, watched status, and favorites criteria applied to
/// a Jellyfin movies library query.
@immutable
final class JellyfinMovieFilterCriteria {
  /// Creates an immutable [JellyfinMovieFilterCriteria].
  const JellyfinMovieFilterCriteria({
    this.sortField = JellyfinMovieSortField.title,
    this.sortOrder = SortOrder.ascending,
    this.genreId,
    this.releaseYearFrom,
    this.releaseYearTo,
    this.minCommunityRating,
    this.watchedFilter = JellyfinWatchedFilter.all,
    this.favoritesOnly = false,
  });

  /// Default unfiltered criteria (Title A–Z, all genres, no year or rating
  /// bounds, all watched states, favorites filter off).
  static const JellyfinMovieFilterCriteria defaults =
      JellyfinMovieFilterCriteria();

  /// Active sort dimension for Jellyfin movie results.
  final JellyfinMovieSortField sortField;

  /// Active sort direction paired with [sortField].
  final SortOrder sortOrder;

  /// Optional Jellyfin genre identifier (`GenreIds`) selected by the user.
  final String? genreId;

  /// Optional inclusive lower release-year bound mapped to `MinPremiereDate`.
  final int? releaseYearFrom;

  /// Optional inclusive upper release-year bound mapped to `MaxPremiereDate`.
  final int? releaseYearTo;

  /// Optional inclusive minimum community rating (`0.0` – `10.0`) mapped to
  /// `MinCommunityRating`.
  final double? minCommunityRating;

  /// Active watched-status filter (`all`, `unwatched`, or `watched`).
  final JellyfinWatchedFilter watchedFilter;

  /// When `true`, restricts results to movies marked as favorite (`IsFavorite`).
  final bool favoritesOnly;

  /// Number of non-default sort or filter criteria currently active.
  ///
  /// Used to drive the active-filter count badge on the Library Filter button.
  /// Setting either or both bounds of the release-year range counts as a single
  /// active filter (`+1`).
  int get activeFilterCount {
    int count = 0;
    if (sortField != defaults.sortField || sortOrder != defaults.sortOrder) {
      count += 1;
    }
    final String? trimmedGenreId = genreId?.trim();
    if (trimmedGenreId != null && trimmedGenreId.isNotEmpty) {
      count += 1;
    }
    if (releaseYearFrom != null || releaseYearTo != null) {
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
  JellyfinMovieFilterCriteria withoutGenre() {
    if (genreId == null) {
      return this;
    }
    return copyWith(clearGenreId: true);
  }

  /// Returns an updated copy of these criteria with selective overrides or
  /// explicit field clears.
  JellyfinMovieFilterCriteria copyWith({
    JellyfinMovieSortField? sortField,
    SortOrder? sortOrder,
    String? genreId,
    bool clearGenreId = false,
    int? releaseYearFrom,
    bool clearReleaseYearFrom = false,
    int? releaseYearTo,
    bool clearReleaseYearTo = false,
    double? minCommunityRating,
    bool clearMinCommunityRating = false,
    JellyfinWatchedFilter? watchedFilter,
    bool? favoritesOnly,
  }) {
    return JellyfinMovieFilterCriteria(
      sortField: sortField ?? this.sortField,
      sortOrder: sortOrder ?? this.sortOrder,
      genreId: clearGenreId ? null : (genreId ?? this.genreId),
      releaseYearFrom: clearReleaseYearFrom
          ? null
          : (releaseYearFrom ?? this.releaseYearFrom),
      releaseYearTo: clearReleaseYearTo
          ? null
          : (releaseYearTo ?? this.releaseYearTo),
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
    return other is JellyfinMovieFilterCriteria &&
        other.sortField == sortField &&
        other.sortOrder == sortOrder &&
        other.genreId == genreId &&
        other.releaseYearFrom == releaseYearFrom &&
        other.releaseYearTo == releaseYearTo &&
        other.minCommunityRating == minCommunityRating &&
        other.watchedFilter == watchedFilter &&
        other.favoritesOnly == favoritesOnly;
  }

  @override
  int get hashCode => Object.hash(
    sortField,
    sortOrder,
    genreId,
    releaseYearFrom,
    releaseYearTo,
    minCommunityRating,
    watchedFilter,
    favoritesOnly,
  );

  @override
  String toString() {
    return 'JellyfinMovieFilterCriteria('
        'sortField: $sortField, '
        'sortOrder: $sortOrder, '
        'genreId: $genreId, '
        'releaseYearFrom: $releaseYearFrom, '
        'releaseYearTo: $releaseYearTo, '
        'minCommunityRating: $minCommunityRating, '
        'watchedFilter: $watchedFilter, '
        'favoritesOnly: $favoritesOnly'
        ')';
  }
}

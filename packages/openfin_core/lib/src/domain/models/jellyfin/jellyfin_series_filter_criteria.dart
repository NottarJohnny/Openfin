import 'package:meta/meta.dart';

import '../../requests/base/sort_order.dart';
import 'jellyfin_series_sort_field.dart';
import 'jellyfin_watched_filter.dart';

/// Immutable value object describing sort order, genre, watched status, and
/// favorites criteria applied to a Jellyfin TV series library query.
@immutable
final class JellyfinSeriesFilterCriteria {
  /// Creates an immutable [JellyfinSeriesFilterCriteria].
  const JellyfinSeriesFilterCriteria({
    this.sortField = JellyfinSeriesSortField.title,
    this.sortOrder = SortOrder.ascending,
    this.genreId,
    this.watchedFilter = JellyfinWatchedFilter.all,
    this.favoritesOnly = false,
  });

  /// Default unfiltered criteria (Title A–Z, all genres, all watched states,
  /// favorites filter off).
  static const JellyfinSeriesFilterCriteria defaults =
      JellyfinSeriesFilterCriteria();

  /// Active sort dimension for Jellyfin series results.
  final JellyfinSeriesSortField sortField;

  /// Active sort direction paired with [sortField].
  final SortOrder sortOrder;

  /// Optional Jellyfin genre identifier (`GenreIds`) selected by the user.
  final String? genreId;

  /// Active watched-status filter (`all`, `unwatched`, or `watched`).
  final JellyfinWatchedFilter watchedFilter;

  /// When `true`, restricts results to series marked as favorite (`IsFavorite`).
  final bool favoritesOnly;

  /// Number of non-default sort or filter criteria currently active.
  ///
  /// Used to drive the active-filter count badge on the Series Filter button.
  int get activeFilterCount {
    int count = 0;
    if (sortField != defaults.sortField || sortOrder != defaults.sortOrder) {
      count += 1;
    }
    final String? trimmedGenreId = genreId?.trim();
    if (trimmedGenreId != null && trimmedGenreId.isNotEmpty) {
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

  /// Returns a copy with [genreId] cleared while preserving sort, watched
  /// status, and favorites filters.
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
    JellyfinWatchedFilter? watchedFilter,
    bool? favoritesOnly,
  }) {
    return JellyfinSeriesFilterCriteria(
      sortField: sortField ?? this.sortField,
      sortOrder: sortOrder ?? this.sortOrder,
      genreId: clearGenreId ? null : (genreId ?? this.genreId),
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
        other.watchedFilter == watchedFilter &&
        other.favoritesOnly == favoritesOnly;
  }

  @override
  int get hashCode =>
      Object.hash(sortField, sortOrder, genreId, watchedFilter, favoritesOnly);

  @override
  String toString() {
    return 'JellyfinSeriesFilterCriteria('
        'sortField: $sortField, '
        'sortOrder: $sortOrder, '
        'genreId: $genreId, '
        'watchedFilter: $watchedFilter, '
        'favoritesOnly: $favoritesOnly'
        ')';
  }
}

/// Watched-status filter constraint applied to Jellyfin movie queries.
enum JellyfinWatchedFilter {
  /// Include both watched and unwatched movies.
  all,

  /// Include only unwatched movies (`Filters=IsUnplayed`).
  unwatched,

  /// Include only watched movies (`Filters=IsPlayed`).
  watched,
}

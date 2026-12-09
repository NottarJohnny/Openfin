/// Supported sort dimensions for Jellyfin movie library queries.
enum JellyfinMovieSortField {
  /// Sort alphabetically by Jellyfin's `SortName` (default A–Z).
  title,

  /// Sort by when the movie was added to the Jellyfin library (`DateCreated`).
  dateAdded,

  /// Sort by movie theatrical/premiere release date (`PremiereDate`).
  releaseDate,

  /// Sort by community rating score (`CommunityRating`).
  communityRating,
}

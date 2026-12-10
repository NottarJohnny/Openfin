/// Supported sort dimensions for Jellyfin TV series library queries.
enum JellyfinSeriesSortField {
  /// Sort alphabetically by Jellyfin's `SortName` (default A–Z).
  title,

  /// Sort by when the series was added to the Jellyfin library (`DateCreated`).
  dateAdded,

  /// Sort by the series first-air / premiere date (`PremiereDate`).
  premiereDate,

  /// Sort by community rating score (`CommunityRating`).
  communityRating,
}

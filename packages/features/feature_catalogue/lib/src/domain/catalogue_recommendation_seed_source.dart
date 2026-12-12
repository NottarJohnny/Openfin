/// Origin of the active seed title driving the contextualized
/// **Recommended For You** carousel rail.
enum CatalogueRecommendationSeedSource {
  /// Seeded from the connected Jellyfin server's recent watch history or
  /// favorites ("Because you watched {title}").
  jellyfin,

  /// Fallback seeded from the signed-in user's recent Seerr media requests
  /// ("Because you requested {title}").
  seerrRequest,
}

/// Origin backend providing a media trailer source.
enum MediaTrailerOrigin {
  /// Server-hosted local trailer served directly by the user's Jellyfin
  /// instance (`GET Users/{userId}/Items/{itemId}/LocalTrailers`).
  jellyfinLocal,

  /// Remote YouTube trailer referenced by Seerr `relatedVideos` or Jellyfin
  /// `RemoteTrailers`.
  youtube,
}

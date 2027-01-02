/// Relative Jellyfin REST API endpoint paths used by
/// `openfin_connector_jellyfin`.
///
/// Paths intentionally omit a leading `/` so `Dio`'s RFC 3986 URI resolution
/// preserves reverse-proxy subpaths configured on `BaseOptions.baseUrl` (for
/// example, `https://media.example.com:8920/jellyfin/` + `System/Info/Public`
/// resolves to `https://media.example.com:8920/jellyfin/System/Info/Public`).
abstract final class JellyfinApiPaths {
  /// Public Jellyfin server metadata and initialization status endpoint.
  static const String publicSystemInfo = 'System/Info/Public';

  /// Username/password authentication endpoint.
  static const String authenticateByName = 'Users/AuthenticateByName';

  /// Quick Connect server feature-availability probe (`GET QuickConnect/Enabled`).
  static const String quickConnectEnabled = 'QuickConnect/Enabled';

  /// Quick Connect session initiation endpoint (`POST QuickConnect/Initiate`).
  static const String quickConnectInitiate = 'QuickConnect/Initiate';

  /// Quick Connect approval polling endpoint (`GET QuickConnect/Connect`).
  static const String quickConnectConnect = 'QuickConnect/Connect';

  /// Quick Connect secret-to-token exchange endpoint
  /// (`POST Users/AuthenticateWithQuickConnect`).
  static const String authenticateWithQuickConnect =
      'Users/AuthenticateWithQuickConnect';

  /// Authenticated current-user profile endpoint used to verify live tokens.
  static const String currentUser = 'Users/Me';

  /// Best-effort remote session termination endpoint.
  static const String logout = 'Sessions/Logout';

  /// Movie/media genres listing endpoint (`GET Genres`).
  static const String genres = 'Genres';

  /// Relative path for fetching a user's top-level Jellyfin libraries
  /// (`GET Users/{userId}/Views`).
  static String userViews(String userId) =>
      'Users/${Uri.encodeComponent(userId)}/Views';

  /// Relative path for querying a user's paginated media items
  /// (`GET Users/{userId}/Items`).
  static String userItems(String userId) =>
      'Users/${Uri.encodeComponent(userId)}/Items';

  /// Relative path for fetching full detail metadata for a single item
  /// (`GET Users/{userId}/Items/{itemId}`).
  static String userItem(String userId, String itemId) =>
      'Users/${Uri.encodeComponent(userId)}/Items/${Uri.encodeComponent(itemId)}';

  /// Relative path for fetching server-hosted local trailers for a single item
  /// (`GET Users/{userId}/Items/{itemId}/LocalTrailers`).
  static String userItemLocalTrailers(String userId, String itemId) =>
      'Users/${Uri.encodeComponent(userId)}/Items/${Uri.encodeComponent(itemId)}/LocalTrailers';

  /// Relative path for fetching seasons of a TV series
  /// (`GET Shows/{seriesId}/Seasons`).
  static String showSeasons(String seriesId) =>
      'Shows/${Uri.encodeComponent(seriesId)}/Seasons';

  /// Relative path for fetching episodes of a TV series or season
  /// (`GET Shows/{seriesId}/Episodes`).
  static String showEpisodes(String seriesId) =>
      'Shows/${Uri.encodeComponent(seriesId)}/Episodes';

  /// NextUp episode lookup endpoint (`GET Shows/NextUp`).
  static const String showsNextUp = 'Shows/NextUp';

  /// Relative path for marking or unmarking a user's favorite item
  /// (`POST` / `DELETE Users/{userId}/FavoriteItems/{itemId}`).
  static String userFavoriteItem(String userId, String itemId) =>
      'Users/${Uri.encodeComponent(userId)}/FavoriteItems/${Uri.encodeComponent(itemId)}';

  /// Relative path for marking or unmarking a user's played item
  /// (`POST` / `DELETE Users/{userId}/PlayedItems/{itemId}`).
  static String userPlayedItem(String userId, String itemId) =>
      'Users/${Uri.encodeComponent(userId)}/PlayedItems/${Uri.encodeComponent(itemId)}';

  /// Relative path for a media item's primary poster image
  /// (`GET Items/{itemId}/Images/Primary`).
  static String itemPrimaryImage(String itemId) =>
      'Items/${Uri.encodeComponent(itemId)}/Images/Primary';

  /// Relative path for a media item's primary backdrop image
  /// (`GET Items/{itemId}/Images/Backdrop`).
  static String itemBackdropImage(String itemId) =>
      'Items/${Uri.encodeComponent(itemId)}/Images/Backdrop';

  /// Relative path for negotiating stream playback info
  /// (`POST Items/{itemId}/PlaybackInfo`).
  static String itemPlaybackInfo(String itemId) =>
      'Items/${Uri.encodeComponent(itemId)}/PlaybackInfo';

  /// Playback session start notification endpoint (`POST Sessions/Playing`).
  static const String sessionsPlaying = 'Sessions/Playing';

  /// Playback session progress notification endpoint
  /// (`POST Sessions/Playing/Progress`).
  static const String sessionsPlayingProgress = 'Sessions/Playing/Progress';

  /// Playback session stop notification endpoint
  /// (`POST Sessions/Playing/Stopped`).
  static const String sessionsPlayingStopped = 'Sessions/Playing/Stopped';

  /// Relative path for querying Intro/Outro/Recap media segments
  /// (`GET MediaSegments/{itemId}`).
  static String mediaSegments(String itemId) =>
      'MediaSegments/${Uri.encodeComponent(itemId)}';

  /// Relative path for Direct Play video streaming
  /// (`GET Videos/{itemId}/stream`).
  static String videoStream(String itemId) =>
      'Videos/${Uri.encodeComponent(itemId)}/stream';
}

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

  /// Relative path for a media item's primary poster image
  /// (`GET Items/{itemId}/Images/Primary`).
  static String itemPrimaryImage(String itemId) =>
      'Items/${Uri.encodeComponent(itemId)}/Images/Primary';
}

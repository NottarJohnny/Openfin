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
}

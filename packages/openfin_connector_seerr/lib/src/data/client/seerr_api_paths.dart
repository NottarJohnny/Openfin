/// Relative Seerr / Jellyseerr / Overseerr v1 REST API endpoint paths.
///
/// ### Reverse-Proxy Subpath Invariant
/// Every path MUST omit a leading `/` so `Dio`'s `Uri.resolve` appends it to a
/// trailing-slash `BaseOptions.baseUrl` (for example,
/// `https://media.example.com:8443/seerr/` + `api/v1/status` resolves to
/// `https://media.example.com:8443/seerr/api/v1/status` instead of dropping
/// `/seerr`).
abstract final class SeerrApiPaths {
  /// Public server version and update metadata endpoint.
  static const String status = 'api/v1/status';

  /// Public initialization and login capability settings endpoint.
  static const String publicSettings = 'api/v1/settings/public';

  /// Linked Jellyfin account authentication endpoint.
  static const String authJellyfin = 'api/v1/auth/jellyfin';

  /// Local Seerr account authentication endpoint.
  static const String authLocal = 'api/v1/auth/local';

  /// Authenticated user profile and session validity endpoint.
  static const String authMe = 'api/v1/auth/me';

  /// Server-side session revocation endpoint.
  static const String authLogout = 'api/v1/auth/logout';

  /// Paginated movie discovery endpoint supporting TMDB sort & filter queries.
  static const String discoverMovies = 'api/v1/discover/movies';

  /// Paginated TV series discovery endpoint supporting TMDB sort & filter
  /// queries.
  static const String discoverTv = 'api/v1/discover/tv';

  /// Paginated mixed trending movies & TV series discovery endpoint.
  static const String discoverTrending = 'api/v1/discover/trending';

  /// Paginated full-text Seerr search endpoint across movies and TV series.
  static const String search = 'api/v1/search';

  /// Localized movie genre catalog endpoint.
  static const String genresMovie = 'api/v1/genres/movie';

  /// Localized TV series genre catalog endpoint.
  static const String genresTv = 'api/v1/genres/tv';
}

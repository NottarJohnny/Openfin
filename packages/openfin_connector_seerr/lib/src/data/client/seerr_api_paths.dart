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

  /// Paginated upcoming movies discovery endpoint.
  static const String discoverMoviesUpcoming =
      'api/v1/discover/movies/upcoming';

  /// Paginated upcoming TV series discovery endpoint.
  static const String discoverTvUpcoming = 'api/v1/discover/tv/upcoming';

  /// Paginated full-text Seerr search endpoint across movies and TV series.
  static const String search = 'api/v1/search';

  /// Localized movie genre catalog endpoint.
  static const String genresMovie = 'api/v1/genres/movie';

  /// Localized TV series genre catalog endpoint.
  static const String genresTv = 'api/v1/genres/tv';

  /// Relative path for fetching full movie details (`GET api/v1/movie/{id}`).
  static String movieDetail(int tmdbId) => 'api/v1/movie/$tmdbId';

  /// Relative path for fetching TMDB-seeded movie recommendations
  /// (`GET api/v1/movie/{id}/recommendations`).
  static String movieRecommendations(int tmdbId) =>
      'api/v1/movie/$tmdbId/recommendations';

  /// Relative path for fetching full TV series details (`GET api/v1/tv/{id}`).
  static String tvDetail(int tmdbId) => 'api/v1/tv/$tmdbId';

  /// Relative path for fetching TMDB-seeded TV series recommendations
  /// (`GET api/v1/tv/{id}/recommendations`).
  static String tvRecommendations(int tmdbId) =>
      'api/v1/tv/$tmdbId/recommendations';

  /// Relative path for fetching episodes of a specific TV season
  /// (`GET api/v1/tv/{id}/season/{seasonNumber}`).
  static String tvSeasonDetail(int tmdbId, int seasonNumber) =>
      'api/v1/tv/$tmdbId/season/$seasonNumber';

  /// Radarr server summaries endpoint (`GET api/v1/service/radarr`).
  static const String radarrServers = 'api/v1/service/radarr';

  /// Relative path for a single Radarr server's profiles and root folders
  /// (`GET api/v1/service/radarr/{serverId}`).
  static String radarrServerDetail(int serverId) =>
      'api/v1/service/radarr/$serverId';

  /// Sonarr server summaries endpoint (`GET api/v1/service/sonarr`).
  static const String sonarrServers = 'api/v1/service/sonarr';

  /// Relative path for a single Sonarr server's profiles and root folders
  /// (`GET api/v1/service/sonarr/{serverId}`).
  static String sonarrServerDetail(int serverId) =>
      'api/v1/service/sonarr/$serverId';

  /// Media request submission endpoint (`POST api/v1/request`).
  static const String request = 'api/v1/request';

  /// Relative path for cancelling or inspecting a specific media request
  /// (`DELETE api/v1/request/{requestId}`).
  static String requestById(int requestId) => 'api/v1/request/$requestId';

  /// Relative path for deleting a Seerr media record
  /// (`DELETE api/v1/media/{mediaId}`).
  static String mediaById(int mediaId) => 'api/v1/media/$mediaId';

  /// Relative path for deleting underlying Radarr/Sonarr media files
  /// (`DELETE api/v1/media/{mediaId}/file`).
  static String mediaFilesById(int mediaId) => 'api/v1/media/$mediaId/file';

  /// Seerr issue creation endpoint (`POST api/v1/issue`).
  static const String issue = 'api/v1/issue';

  /// Native Seerr Watchlist creation endpoint (`POST api/v1/watchlist`).
  static const String watchlist = 'api/v1/watchlist';

  /// Relative path for removing a title from the signed-in user's native Seerr
  /// Watchlist (`DELETE api/v1/watchlist/{tmdbId}`).
  static String watchlistByTmdbId(int tmdbId) => 'api/v1/watchlist/$tmdbId';

  /// Relative path for fetching a specific user's native Seerr Watchlist
  /// (`GET api/v1/user/{userId}/watchlist`).
  static String userWatchlist(int userId) => 'api/v1/user/$userId/watchlist';

  /// Relative path for fetching requests strictly scoped to a specific Seerr
  /// user (`GET api/v1/user/{userId}/requests`).
  static String userRequests(int userId) => 'api/v1/user/$userId/requests';
}

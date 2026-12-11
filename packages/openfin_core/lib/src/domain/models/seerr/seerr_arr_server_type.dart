/// Target *arr service type queried through Seerr's `/api/v1/service/...`
/// endpoints to populate quality profiles, servers, and root folders.
enum SeerrArrServerType {
  /// Radarr movie server (`/api/v1/service/radarr`).
  radarr,

  /// Sonarr TV series server (`/api/v1/service/sonarr`).
  sonarr,
}

# `openfin_connector_seerr`

Pure-Dart `dio` HTTP client connector implementing Openfin's `SeerrConnectionService`, `SeerrCatalogueService`, and `SeerrMediaDetailService` contracts against Seerr, Jellyseerr, and Overseerr v1 REST APIs over mandatory HTTPS (`https://`).

## Responsibility
- Normalizes and validates user-entered HTTPS server URLs (supporting custom ports and reverse-proxy subpaths) while rejecting cleartext `http://` before any network I/O.
- Probes Seerr server status (`GET api/v1/status`) and public authentication capabilities (`GET api/v1/settings/public`) in parallel, sharing a pooled `IOHttpClientAdapter` (`SeerrPooledHttpClientAdapterFactory`) with keep-alive socket reuse and `'DIRECT'` loopback proxy bypass.
- Authenticates users via linked Jellyfin accounts (`POST api/v1/auth/jellyfin`) or local Seerr accounts (`POST api/v1/auth/local`), extracting the `connect.sid` session cookie into passwordless `SeerrSessionCredentials`.
- Validates persisted sessions (`GET api/v1/auth/me` + `GET api/v1/status` in parallel with `401`/`403` precedence) and performs best-effort server sign-out (`POST api/v1/auth/logout`), mapping all HTTP, TLS, timeout, and payload failures into typed `BaseResult` errors.
- Implements `SeerrCatalogueService` (`DioSeerrCatalogueService`) for paginated Movies/TV discovery (`GET api/v1/discover/movies`, `GET api/v1/discover/tv`) with core TMDB sort/filter query building, mixed Trending (`GET api/v1/discover/trending`), Upcoming Movies/TV (`GET api/v1/discover/{movies|tv}/upcoming`), TMDB-seeded Recommendations (`GET api/v1/{movie|tv}/{id}/recommendations`), native User Watchlist (`GET api/v1/user/{id}/watchlist`, `POST api/v1/watchlist`, `DELETE api/v1/watchlist/{tmdbId}`), strictly user-scoped Requests (`GET api/v1/user/{id}/requests` using OpenAPI-compliant `take`/`skip` parameters without `sort`, bounded-concurrency metadata hydration resilient to per-item `FormatException`/`TypeError`/empty-title responses, and newest-first deduplication), scoped Search (`GET api/v1/search` with strict RFC 3986 percent-encoding — `%20` spaces and all 18 reserved characters encoded — for Seerr `express-openapi-validator` compatibility), and localized Genres (`GET api/v1/genres/movie`, `GET api/v1/genres/tv`).
- Implements `SeerrMediaDetailService` (`DioSeerrMediaDetailService`) for Movie/TV detail (`GET api/v1/movie/{id}`, `GET api/v1/tv/{id}` with per-season availability merge, `Specials` sorted last, and normalized `MediaCredits` mapping from `createdBy`, `networks`, `productionCompanies`, and `credits.{crew,cast}` with `w185`/image-proxy portrait URL resolution), season episodes (`GET api/v1/tv/{id}/season/{seasonNumber}`), Radarr/Sonarr server configs & quality profiles (`GET api/v1/service/{radarr|sonarr}` with graceful `403` permission mapping), request submission/cancellation (`POST`/`DELETE api/v1/request`), ordered admin media & file deletion (`DELETE api/v1/media/{id}/file` before `DELETE api/v1/media/{id}`), and removal-request issue creation (`POST api/v1/issue`).

## Public API Surface
Exported exclusively through `package:openfin_connector_seerr/openfin_connector_seerr.dart`:
- `DioSeerrCatalogueService`
- `DioSeerrConnectionService`
- `DioSeerrMediaDetailService`
- `SeerrHttpClientConfig`
- `SeerrPooledHttpClientAdapterFactory`

## Modules & Feature Flags
- Pure data/transport connector package; does not register UI modules or feature flags directly.

## Allowed Dependencies & Invariants
- **Allowed internal Openfin dependencies**: `openfin_core` only.
- **Pure-Dart & Transport invariants**: Zero Flutter SDK imports; zero WireGuard or `openfin_tunnel_wireguard` imports; validates wire base URLs via `OpenfinServerUrlValidator.tryNormalizeWireBaseUrl` (accepting canonical `https://` Web URLs and verified `http://127.0.0.1:<port>/t/<64-hex-token>/seerr` capability-bridge URLs while strictly rejecting arbitrary cleartext `http://` URLs on raw OS sockets, `ADR-0005` / `ADR-0013`), and resolves self-hosted `/imageproxy/` & `/avatarproxy/` artwork paths against the active wire base URL; raw user passwords are never persisted or logged; all API paths are strictly relative (`api/v1/...`) so reverse-proxy subpaths and loopback bridge prefixes are preserved.

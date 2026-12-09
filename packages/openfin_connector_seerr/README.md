# `openfin_connector_seerr`

Pure-Dart `dio` HTTP client connector implementing Openfin's `SeerrConnectionService` contract against Seerr, Jellyseerr, and Overseerr v1 REST APIs over mandatory HTTPS (`https://`).

## Responsibility
- Normalizes and validates user-entered HTTPS server URLs (supporting custom ports and reverse-proxy subpaths) while rejecting cleartext `http://` before any network I/O.
- Probes Seerr server status (`GET api/v1/status`) and public authentication capabilities (`GET api/v1/settings/public`).
- Authenticates users via linked Jellyfin accounts (`POST api/v1/auth/jellyfin`) or local Seerr accounts (`POST api/v1/auth/local`), extracting the `connect.sid` session cookie into passwordless `SeerrSessionCredentials`.
- Validates persisted sessions (`GET api/v1/auth/me`) and performs best-effort server sign-out (`POST api/v1/auth/logout`), mapping all HTTP, TLS, timeout, and payload failures into typed `BaseResult` errors.
- Implements `SeerrCatalogueService` (`DioSeerrCatalogueService`) for paginated Movies/TV discovery (`GET api/v1/discover/movies`, `GET api/v1/discover/tv`) with core TMDB sort/filter query building, mixed Trending (`GET api/v1/discover/trending`), scoped Search (`GET api/v1/search`), and localized Genres (`GET api/v1/genres/movie`, `GET api/v1/genres/tv`).

## Public API Surface
Exported exclusively through `package:openfin_connector_seerr/openfin_connector_seerr.dart`:
- `DioSeerrCatalogueService`
- `DioSeerrConnectionService`
- `SeerrHttpClientConfig`

## Modules & Feature Flags
- Pure data/transport connector package; does not register UI modules or feature flags directly.

## Allowed Dependencies & Invariants
- **Allowed internal Openfin dependencies**: `openfin_core` only.
- **Pure-Dart & Transport invariants**: Zero Flutter SDK imports; zero cleartext `http://` transport; raw user passwords are never persisted or logged; all API paths are strictly relative (`api/v1/...`) so reverse-proxy subpaths are preserved.

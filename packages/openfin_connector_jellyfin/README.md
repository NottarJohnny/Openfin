# `openfin_connector_jellyfin`

Pure-Dart `dio` HTTP client connector implementing Openfin's `JellyfinConnectionService`, `JellyfinMoviesService`, and `JellyfinSeriesService` contracts against Jellyfin REST APIs over mandatory HTTPS (`https://`).

## Responsibility
- Normalizes and validates user-entered HTTPS server URLs (supporting custom ports and reverse-proxy subpaths) while rejecting cleartext `http://` before any network I/O.
- Probes Jellyfin public server info (`GET System/Info/Public`) to verify reachability, valid Jellyfin identity, and completed initial setup (`StartupWizardCompleted: true`).
- Authenticates users via `POST Users/AuthenticateByName` with sanitized `MediaBrowser` `Authorization` client metadata (`Client="Openfin"`, `Device`, stable `DeviceId`, `Version`), returning passwordless `JellyfinSessionCredentials` with only the server-issued `AccessToken`.
- Validates persisted sessions (`GET Users/Me` first for fast `401`/`403` handling, followed by `GET System/Info/Public`) and performs best-effort server sign-out (`POST Sessions/Logout`), mapping all HTTP, TLS, timeout, and payload failures into typed `BaseResult` errors.
- Fetches movie libraries (`GET Users/{userId}/Views` filtered to `CollectionType == 'movies'`), movie genres (`GET Genres`), and paginated movies (`GET Users/{userId}/Items` combining library scope, search, sort, genre, release-year range via `MinPremiereDate`/`MaxPremiereDate`, minimum community rating via `MinCommunityRating`, watched status, and favorites) with reverse-proxy-safe optimized poster URLs (`Items/{itemId}/Images/Primary`).
- Fetches TV series libraries (`GET Users/{userId}/Views` filtered to `CollectionType == 'tvshows'`), TV series genres (`GET Genres` with `IncludeItemTypes=Series`), and paginated TV series (`GET Users/{userId}/Items` with `IncludeItemTypes=Series`, premiere-year range via `MinPremiereDate`/`MaxPremiereDate`, minimum community rating via `MinCommunityRating`, status/end-year normalization, and unplayed episode counts).

## Public API Surface
Exported exclusively through `package:openfin_connector_jellyfin/openfin_connector_jellyfin.dart`:
- `DioJellyfinConnectionService`
- `DioJellyfinMoviesService`
- `DioJellyfinSeriesService`
- `JellyfinHttpClientConfig`

## Modules & Feature Flags
- Pure data/transport connector package; does not register UI modules or feature flags directly.

## Allowed Dependencies & Invariants
- **Allowed internal Openfin dependencies**: `openfin_core` only.
- **Pure-Dart & Transport invariants**: Zero Flutter SDK imports; zero cleartext `http://` transport; raw user passwords are never persisted or logged; all API paths are strictly relative (no leading `/`) so reverse-proxy subpaths are preserved; `MediaBrowser` authorization header values strip quotes, CR/LF, and ASCII control characters and omit `Token` on unauthenticated requests.

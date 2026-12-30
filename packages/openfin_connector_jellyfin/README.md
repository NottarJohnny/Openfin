# `openfin_connector_jellyfin`

Pure-Dart `dio` HTTP client connector implementing Openfin's `JellyfinConnectionService`, `JellyfinMoviesService`, `JellyfinSeriesService`, `JellyfinMediaDetailService`, `JellyfinPlaybackService`, and `JellyfinRecommendationSeedService` contracts against Jellyfin REST APIs over mandatory HTTPS (`https://`).

## Responsibility
- Normalizes and validates user-entered HTTPS server URLs (supporting custom ports and reverse-proxy subpaths) while rejecting cleartext `http://` before any network I/O.
- Probes Jellyfin public server info (`GET System/Info/Public`) to verify reachability, valid Jellyfin identity, and completed initial setup (`StartupWizardCompleted: true`).
- Authenticates users via `POST Users/AuthenticateByName` or passwordless **Quick Connect** (`GET QuickConnect/Enabled`, `POST QuickConnect/Initiate`, `GET QuickConnect/Connect?secret=...`, `POST Users/AuthenticateWithQuickConnect`) with sanitized `MediaBrowser` `Authorization` client metadata (`Client="Openfin"`, `Device`, stable `DeviceId`, `Version`), returning passwordless `JellyfinSessionCredentials` with only the server-issued `AccessToken` while keeping Quick Connect `Secret` values redacted and memory-only.
- Validates persisted sessions by querying `GET Users/Me` and `GET System/Info/Public` in parallel (preserving `401`/`403` auth failure precedence), shares a pooled `IOHttpClientAdapter` (`JellyfinPooledHttpClientAdapterFactory`) with keep-alive socket reuse and `'DIRECT'` loopback proxy bypass, and performs best-effort server sign-out (`POST Sessions/Logout`), mapping all HTTP, TLS, timeout, and payload failures into typed `BaseResult` errors.
- Fetches movie libraries (`GET Users/{userId}/Views` filtered to `CollectionType == 'movies'`), movie genres (`GET Genres`), and paginated movies (`GET Users/{userId}/Items` combining library scope, search, sort, genre, release-year range via `MinPremiereDate`/`MaxPremiereDate`, minimum community rating via `MinCommunityRating`, watched status, and favorites) with reverse-proxy-safe optimized poster URLs (`Items/{itemId}/Images/Primary`).
- Fetches TV series libraries (`GET Users/{userId}/Views` filtered to `CollectionType == 'tvshows'`), TV series genres (`GET Genres` with `IncludeItemTypes=Series`), and paginated TV series (`GET Users/{userId}/Items` with `IncludeItemTypes=Series`, premiere-year range via `MinPremiereDate`/`MaxPremiereDate`, minimum community rating via `MinCommunityRating`, status/end-year normalization, and unplayed episode counts).
- Fetches full Movie/Series detail records (`GET Users/{userId}/Items/{itemId}` with technical `MediaStreams`, physical `MediaSources`, `People` & `Studios` credits/cast hydration with subpath-safe person portrait URL resolution via `JellyfinImageUrlBuilder.buildPersonPortraitUrl`, `LocalTrailerCount`, and `RemoteTrailers` parsing), read-only server-hosted Local Trailers (`GET Users/{userId}/Items/{itemId}/LocalTrailers` with zero playback reporting), seasons (`GET Shows/{seriesId}/Seasons` with `Specials` sorted last), season episodes (`GET Shows/{seriesId}/Episodes` including `MediaSources`), NextUp episodes (`GET Shows/NextUp` including `MediaSources`), favorite/played mutations (`POST`/`DELETE Users/{userId}/FavoriteItems/{itemId}` and `PlayedItems/{itemId}`), and TMDB/IMDb external-ID cross-link lookups (`AnyProviderIdEquals`).
- Negotiates Direct Play, Direct Stream, and dynamic HLS transcoding streams via `POST Items/{itemId}/PlaybackInfo` with profile-aware `DeviceProfile` builders (`JellyfinLibmpvDeviceProfileBuilder` for local `libmpv`, `JellyfinCastDeviceProfileBuilder` for Google Cast `CC1AD845` and Apple AirPlay) supporting explicit bitrate (`MaxStreamingBitrate`) and vertical resolution (`CodecProfiles` `Height`) ceilings, ensures same-origin HTTPS `api_key` authentication on HLS transcoding URLs, reports playback start/progress/stopped lifecycle events (`POST Sessions/Playing*`), queries Intro/Outro/Recap `MediaSegments` (`GET MediaSegments/{itemId}` with silent `404`/`501` degradation), and resolves cross-season adjacent (previous and next) episodes while strictly isolating Specials (`S00`) and skipping unreleased items.
- Extracts deduplicated TMDB recommendation seeds (`DioJellyfinRecommendationSeedService`) from recently played movies and series (`Filters=IsPlayed`, `SortBy=DatePlayed`) with automatic favorites fallback (`Filters=IsFavorite`).

## Public API Surface
Exported exclusively through `package:openfin_connector_jellyfin/openfin_connector_jellyfin.dart`:
- `DioJellyfinConnectionService`
- `DioJellyfinMediaDetailService`
- `DioJellyfinMoviesService`
- `DioJellyfinPlaybackService`
- `DioJellyfinRecommendationSeedService`
- `DioJellyfinSeriesService`
- `JellyfinHttpClientConfig`
- `JellyfinPooledHttpClientAdapterFactory`

## Modules & Feature Flags
- Pure data/transport connector package; does not register UI modules or feature flags directly.

## Allowed Dependencies & Invariants
- **Allowed internal Openfin dependencies**: `openfin_core` only.
- **Pure-Dart & Transport invariants**: Zero Flutter SDK imports; zero WireGuard or `openfin_tunnel_wireguard` imports; validates wire base URLs via `OpenfinServerUrlValidator.tryNormalizeWireBaseUrl` (accepting canonical `https://` Web URLs and verified `http://127.0.0.1:<port>/t/<64-hex-token>/jellyfin` capability-bridge URLs while strictly rejecting arbitrary cleartext `http://` URLs on raw OS sockets, `ADR-0005` / `ADR-0013`); raw user passwords are never persisted or logged; all API paths are strictly relative (no leading `/`) so reverse-proxy subpaths and loopback bridge prefixes are preserved; `MediaBrowser` authorization header values strip quotes, CR/LF, and ASCII control characters and omit `Token` on unauthenticated requests.

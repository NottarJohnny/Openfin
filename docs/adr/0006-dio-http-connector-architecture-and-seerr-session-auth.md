# ADR 0006 — Dio HTTP Connector Architecture & Seerr Session Authentication

- **Status**: Accepted
- **Date**: 2026-12-09
- **Issue**: [#9](https://github.com/NottarJohnny/Openfin/issues/9)

---

## Context

Openfin follows a **Client-Direct** architecture where mobile, TV, desktop, and web shells communicate directly with user-hosted **Seerr** (also compatible with **Jellyseerr** and **Overseerr** v1 API) and **Jellyfin** servers without an intermediate Openfin backend.

With ADR 0005 (`#5`) establishing the encrypted `ServerCredentialsVaultService` and mandatory HTTPS (`https://`) URL validation in `openfin_core`, Phase 2 requires a concrete, reusable HTTP connector pattern starting with `openfin_connector_seerr` (`#9`) and later reused by `openfin_connector_jellyfin` (`#8`).

Key architectural constraints:
1. **Strict Package Isolation**: `openfin_core` and `feature_*` packages must remain completely decoupled from HTTP transport libraries; only `openfin_connector_*` packages may depend on an HTTP client, and only `apps/*` composition roots may bind concrete connectors to Riverpod service providers.
2. **Reverse-Proxy Subpath Safety**: Self-hosted Seerr instances frequently run behind reverse proxies with custom ports and subpaths (for example `https://media.example.com:8443/seerr`). Naive leading-slash paths (`/api/v1/status`) drop the `/seerr` subpath under RFC 3986 URI resolution.
3. **Passwordless Cookie Persistence**: Seerr user authentication (`POST /api/v1/auth/jellyfin` and `POST /api/v1/auth/local`) issues an `HttpOnly` `connect.sid` session cookie. Openfin must capture that cookie into `SeerrSessionCredentials`, persist it strictly in `ServerCredentialsVaultService`, and never persist or log raw user passwords.
4. **Deterministic Unit Testing**: Connector tests must verify request building, header handling, cookie extraction, DTO mapping, and HTTP/TLS/timeout error translation with zero live network I/O.

---

## Decision

1. **Standardize on `dio` (`^5.8.0`) for `openfin_connector_*` Packages**:
   - `packages/openfin_connector_seerr` is a pure-Dart package depending exclusively on `openfin_core`, `dio`, and `meta`.
   - `SeerrDioClientFactory` constructs bounded-timeout `Dio` instances (`connectTimeout`, `sendTimeout`, `receiveTimeout`) with an injectable `HttpClientAdapter` hook so unit tests stub full HTTP responses, headers, and transport exceptions deterministically without real sockets.
   - `openfin_connector_jellyfin` (`#8`) will adopt the same `Dio` factory, relative-path, DTO/mapper, and error-mapper conventions.

2. **Mandatory HTTPS Normalization & Reverse-Proxy Subpath Resolution**:
   - `OpenfinServerUrlValidator.tryNormalizeUserInputUrl` in `openfin_core` prepends `https://` when a user omits the scheme (avoiding Dart's `Uri.tryParse('host:5055/seerr')` scheme trap), strips trailing slashes, and still strictly rejects explicit cleartext `http://`, non-HTTPS schemes, embedded `user:pass@`, `?query`, and `#fragment`.
   - `SeerrDioClientFactory` appends a single trailing `/` to `BaseOptions.baseUrl`, and `SeerrApiPaths` defines strictly relative paths with **no leading `/`** (`api/v1/status`, `api/v1/settings/public`, `api/v1/auth/jellyfin`, `api/v1/auth/local`, `api/v1/auth/me`, `api/v1/auth/logout`), guaranteeing reverse-proxy subpaths are always preserved.

3. **Pre-Flight Capability Probing & `connect.sid` Cookie Extraction**:
   - `DioSeerrConnectionService.authenticate` probes `GET api/v1/status` and `GET api/v1/settings/public` prior to submitting user credentials so uninitialized servers (`initialized: false`), disabled local login (`localLogin: false`), or non-Jellyfin servers (`mediaServerType != 2` when using Jellyfin login) fail fast with localized, actionable errors.
   - `SeerrCookieExtractor` scans multi-header `Set-Cookie` lists case-insensitively, strips cookie attributes, extracts canonical `connect.sid=<value>`, and rejects HTTP `200` sign-in responses lacking a usable cookie.
   - Subsequent authenticated calls (`GET api/v1/auth/me`, `POST api/v1/auth/logout`) attach the stored `connect.sid=<value>` via the `Cookie` request header directly from `ServerCredentialsVaultService` without maintaining a separate unencrypted cookie jar on disk.

4. **Typed Error Classification & Monotonic Session Epoch**:
   - `SeerrDioErrorMapper` translates transport and HTTP failures into `BaseResult` statuses and `OpenfinErrorCodes`:
     - Login `401`/`403` → `ResultStatus.unauthorized` + `OPENFIN_SEERR_INVALID_CREDENTIALS`
     - Authenticated `401` → `ResultStatus.unauthorized` + `OPENFIN_SEERR_SESSION_EXPIRED`
     - Authenticated `403` → `ResultStatus.unauthorized` + `OPENFIN_SEERR_INSUFFICIENT_PERMISSIONS`
     - `badCertificate` / TLS handshake → `ResultStatus.offline` + `OPENFIN_SEERR_TLS_CERTIFICATE_ERROR`
     - Timeouts → `ResultStatus.offline` + `OPENFIN_SEERR_SERVER_TIMEOUT`
     - Connection/DNS/socket errors → `ResultStatus.offline` + `OPENFIN_SEERR_SERVER_UNREACHABLE`
     - `5xx` or malformed JSON → `ResultStatus.failure` + `OPENFIN_SEERR_UNEXPECTED_RESPONSE`
   - `SeerrConnectionNotifier` in `feature_settings` guards async startup restoration, sign-in, health checks, and disconnect with a monotonically increasing `_sessionEpoch` counter so stale in-flight responses can never overwrite an explicit user sign-out.

---

## Consequences

- **Positive**:
  - Establishes a clean, pure-Dart, testable `dio` connector blueprint reusable for both Seerr (`#9`, `#10`) and Jellyfin (`#8`).
  - Zero raw passwords or unencrypted cookie jars are ever written to disk; all session persistence remains isolated inside `ServerCredentialsVaultService` (`ADR-0005`).
  - Reverse-proxy subpaths and custom ports work reliably out of the box without special-casing per endpoint.
  - `feature_settings` and `openfin_core` remain 100% insulated from `dio`, preserving strict monorepo dependency boundaries.
- **Trade-offs**:
  - Self-hosted Seerr servers must be reachable over valid TLS (`https://`); self-signed certificate bypasses remain intentionally unsupported per `ADR-0005`.
  - Managing the `Cookie` header explicitly rather than delegating to an automatic persistent cookie jar adds a small extraction helper (`SeerrCookieExtractor`), but guarantees secrets exist exclusively inside the OS-encrypted vault.

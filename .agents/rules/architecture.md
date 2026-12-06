# Playfin — Architecture & Monorepo Rules

This document defines the mandatory structural, dependency, and contract rules for the Playfin Flutter/Melos monorepo.

---

## 1. Monorepo Directory Layout

```text
playfin/
├── melos.yaml                          # Monorepo orchestration
├── pubspec.yaml                        # Dart workspace root
├── analysis_options.yaml               # Shared strict analyzer rules
├── AGENTS.md                           # Global orchestration & rules index
├── .agents/                            # Workspace rules and multi-agent skills
├── assets/branding/                    # Multi-platform source brand icon masters (mobile, tv, desktop, web)
├── docs/                               # VISION.md, ROADMAP.md, and docs/adr/
├── packages/
│   ├── playfin_core/                   # Shared domain contracts, Request/Result, ModuleRegistry, FeatureFlags, EventBus, Storage contracts
│   ├── playfin_design_system/          # Glassmorphism tokens, components, Adaptive Master-Detail, Floating Glass Dock
│   ├── playfin_connector_jellyfin/     # Jellyfin HTTP/API client implementing core media/auth contracts
│   ├── playfin_connector_seerr/        # Seerr HTTP/API client implementing core catalog/request contracts
│   ├── playfin_player/                 # Abstract player contract + platform adapters (media_kit/libmpv, ExoPlayer)
│   └── features/
│       ├── feature_catalogue/          # Seerr catalog UI module & sub-sections
│       ├── feature_movies/             # Jellyfin movies UI module & sub-sections
│       ├── feature_series/             # Jellyfin series UI module & sub-sections
│       └── feature_settings/           # App settings, server integrations, live feature-flag toggles
└── apps/
    ├── playfin_mobile/                 # Phase 1: iOS & Android composition shell
    ├── playfin_tv/                     # Future: Android TV (D-Pad / 10-foot UI) shell
    ├── playfin_desktop/                # Future: Windows / macOS / Linux shell
    └── playfin_web/                    # Future: Web shell
```

### Architecture Style: Client-Direct
- Playfin communicates **directly** with the user's Jellyfin and Seerr servers from the client packages.
- Do **not** introduce a mandatory intermediate Playfin backend server.
- All server communication lives strictly inside `playfin_connector_*` packages.

### Assets Organization
- **Shared runtime assets** (illustrations, fonts, shared icons, and cross-platform brand marks) **MUST** be centralized in `packages/playfin_design_system/assets/` and consumed via `package: 'playfin_design_system'`.
- **Multi-platform branding masters** (canonical source artwork per platform such as `playfin_icon_mobile.png`, `playfin_icon_tv.png`, `playfin_icon_desktop.png`, `playfin_icon_web.png`) live in root `assets/branding/`.
- **Platform-specific assets** (launcher icons, splash screens, and OS-specific graphics) live inside each platform shell under `apps/playfin_<platform>/assets/`.

---

## 2. Strict Dependency Graph (Unidirectional)

Every package's `pubspec.yaml` **MUST** obey this dependency matrix:

| Package Layer | Allowed Internal Playfin Dependencies | Strictly Forbidden |
| :--- | :--- | :--- |
| `playfin_core` | **None** | Any other Playfin package |
| `playfin_design_system` | **None** (Flutter & UI packages only) | `playfin_core` business models, connectors, features, apps |
| `playfin_connector_*` | `playfin_core` | Other connectors, `playfin_design_system`, `feature_*`, `apps/*` |
| `playfin_player` | `playfin_core` | Connectors, `feature_*`, `apps/*` |
| `feature_*` | `playfin_core`, `playfin_design_system` | **Any other `feature_*`**, concrete `playfin_connector_*` implementations, `apps/*` |
| `apps/*` | Any package (Composition Root only) | Business logic that belongs in `core`, `connectors`, or `features` |

### Hard Isolation Rules
1. **Zero horizontal imports between features**: `feature_movies` MUST NEVER depend on `feature_catalogue` or `feature_series`. Cross-feature interactions happen exclusively via `playfin_core` contracts (UI slots, navigation intents, event bus, shared interfaces).
2. **Barrel-only imports**: External packages MUST only import `package:<pkg>/<pkg>.dart`. Importing `package:<pkg>/src/...` from another package is **strictly forbidden**.
3. **Thin App Shells**: `apps/*` files are strictly composition roots (wiring Riverpod overrides, registering active modules, selecting platform player adapter, configuring OS window/system chrome). Business logic is forbidden inside `apps/*`.

---

## 3. Uniform Internal Package Layering

Every `feature_*` and `connector_*` package MUST follow the same predictable folder structure so humans and AI agents can navigate instantly:

```text
packages/features/feature_<name>/
├── README.md                  # Mandatory short package overview (role, public API, flags, deps)
├── pubspec.yaml
├── lib/
│   ├── feature_<name>.dart    # Single public barrel file (exports public API only)
│   └── src/
│       ├── domain/            # Pure Dart: entities, value objects, requests, repository interfaces, use cases
│       ├── data/              # DTOs, mappers, repository implementations, local/remote data sources
│       ├── presentation/      # Riverpod providers/notifiers, pages, atomic widgets
│       └── module/            # PlayfinModule manifest, FeatureFlag definitions, slot/route registrations
└── test/                      # Mirrors lib/src/ structure
```

### Layer Dependency Rules (Inside a Package)
- `domain/` depends on **nothing** outside Dart stdlib and `playfin_core` domain contracts (no Flutter UI imports, no Dio/HTTP imports).
- `data/` depends on `domain/` (implements domain interfaces, maps DTOs to domain entities).
- `presentation/` depends on `domain/` and `playfin_design_system` (never directly on raw DTOs or HTTP clients).
- `module/` wires the package's `presentation/` and `domain/` into `playfin_core`'s `ModuleRegistry`.

---

## 4. Mandatory Request & Result Contracts (`playfin_core`)

All core services, use cases, and repository contracts **MUST** follow the typed Request / generic Result pattern to eliminate long parameter lists and standardize error, status, and action-type handling across the entire app.

### 4.1 Request Objects (`BaseRequest`)
- **Rule**: Service and use-case methods **MUST NOT** accept sprawling lists of raw parameters. Every operation accepts a single dedicated Request object extending `BaseRequest` (e.g., `GetMoviesRequest`, `AuthenticateJellyfinRequest`, `CreateSeerrRequest`).
- **`BaseRequest`** (abstract class in `playfin_core`):
  - Defines shared request metadata (e.g., `actionType`, optional `correlationId`, optional `serverId` / context metadata).
- **`PaginatedRequest`** (extends `BaseRequest`):
  - Standardized base for paginated list operations (`page` / `offset`, `limit` / `pageSize`, optional `sortBy`, `sortOrder`).

### 4.2 Result Objects (`BaseResult`, `ObjectResult<T>`, `CollectionResult<T>`)
Every core service / repository / use-case method returns a typed result derived from `BaseResult` instead of throwing raw exceptions across package boundaries:

1. **`BaseResult`** *(abstract base class)*:
   - `status`: typed `ResultStatus` enum (e.g., `success`, `failure`, `partialSuccess`, `unauthorized`, `notFound`, `offline`, `cancelled`, `validationError`).
   - `actionType`: typed `ResultActionType` enum (e.g., `fetch`, `create`, `update`, `delete`, `authenticate`, `command`).
   - `error`: nullable structured `PlayfinError?` (error code, user-safe key, technical message, optional cause/stackTrace).
   - Convenience getters: `isSuccess`, `isFailure`, `hasError`.
2. **`ActionResult`** *(concrete subclass of `BaseResult` for operations with no return payload, such as logout or delete)*.
3. **`ObjectResult<T>`** *(extends `BaseResult`)*:
   - Adds a single typed payload: `final T? data;`
   - Provides named constructors/factories: `ObjectResult.success(...)` and `ObjectResult.failure(...)`.
4. **`CollectionResult<T>`** *(extends `BaseResult`)*:
   - Adds a typed collection payload: `final List<T> items;`
   - Optionally includes pagination metadata (`totalCount`, `page`, `pageSize`, `hasMore`).
   - Provides named constructors/factories: `CollectionResult.success(...)` and `CollectionResult.failure(...)`.

### Example Contract Signature
```dart
abstract interface class MovieLibraryService {
  /// Fetches a paginated list of movies from the active Jellyfin server.
  Future<CollectionResult<MovieSummary>> getMovies(GetMoviesRequest request);

  /// Fetches full movie details for the Master-Detail pane.
  Future<ObjectResult<MovieDetail>> getMovieDetail(GetMovieDetailRequest request);
}
```

---

## 5. Architecture Decision Records (ADRs)

Any decision that alters package boundaries, core contracts, third-party dependencies, navigation patterns, or state management MUST be recorded in `docs/adr/NNNN-short-title.md` with:
- **Status** (`Proposed` / `Accepted` / `Superseded`)
- **Context**
- **Decision**
- **Consequences**

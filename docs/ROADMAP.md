# Playfin — Phased Development Roadmap

Playfin is delivered incrementally. Every feature within each phase follows the multi-agent workflow defined in `AGENTS.md` (Issue → Worktree → Draft PR → Functional Analysis → Implementation Plan → Human Approval → Implementation → Tests → Code Review).

---

## Phase 0 — Governance & Monorepo Foundation
- [x] Establish repository rules (`AGENTS.md`, `.agents/rules/*.md`)
- [x] Establish multi-agent workflow skills (`.agents/skills/*/SKILL.md`)
- [x] Author initial `VISION.md`, `ROADMAP.md`, and `ADR-0001`
- [ ] Bootstrap Flutter + Melos workspace (`pubspec.yaml`, `melos.yaml`, `analysis_options.yaml`, CI checks, dependency-boundary verification script)

## Phase 1 — Core Modular Engine & Glass Shell (Mobile)
- `packages/playfin_core`:
  - `BaseRequest`, `PaginatedRequest`, `BaseResult`, `ActionResult`, `ObjectResult<T>`, `CollectionResult<T>`, `PlayfinError`, `ResultStatus`, `ResultActionType`.
  - `PlayfinModule`, `PlayfinSection`, `ModuleRegistry`, `UiSlotId`, `FeatureFlagDefinition`, `FeatureFlagService` (reactive Riverpod + persistent local storage).
  - `ModuleErrorBoundaryWidget` contract & EventBus.
- `packages/playfin_design_system`:
  - Glass tokens (`PlayfinTheme`, `GlassSurfaceWidget`, Reduced Transparency mode, scrims, typography, spacing).
  - `FloatingGlassDockWidget` (driven dynamically by active modules).
  - `AdaptiveMasterDetailScaffold` (`compact`, `medium`, `expanded` breakpoints).
- `apps/playfin_mobile`:
  - Composition root with the 4 placeholder modules (`Catalogue`, `Movies`, `Series`, `Settings`) and live feature-flag toggles in Settings.

## Phase 2 — Server Connectors & Settings Module
- `packages/playfin_connector_jellyfin`:
  - Server discovery/validation, credentials login, Quick Connect flow, secure token storage, health check.
- `packages/playfin_connector_seerr`:
  - Server validation, auth via Jellyfin account, local Seerr account, or API key, secure credential storage, health check.
- `packages/features/feature_settings`:
  - Complete server integration configuration UI, connection diagnostics, live Modules & Feature Flags manager, appearance (Reduced Transparency) & language (EN/FR) switcher.

## Phase 3 — Core Functional Modules (MVP)
- `packages/features/feature_movies`:
  - Jellyfin movie browsing, search, sorting/filtering, Continue Watching section, Master-Detail movie view.
- `packages/features/feature_series`:
  - Jellyfin TV series browsing, Next Up section, Master-Detail with seasons & episodes list.
- `packages/features/feature_catalogue`:
  - Seerr discovery sections (Trending, Popular, Upcoming), search, request submission, request status tracking, and cross-matching against Jellyfin availability (via TMDB/IMDB ID).

## Phase 4 — Video Player Integration
- `packages/playfin_player`:
  - Abstract `PlayfinPlayer` service contract (Request/Result-based) + `media_kit` (`libmpv`) implementation.
  - Glass player HUD overlay, audio & subtitle track selection, Jellyfin playback progress reporting & resume support.

## Phase 5 — Multi-Platform Expansion
- `apps/playfin_tv`: Android TV 10-foot navigation (D-Pad focus, Media3/ExoPlayer adapter option).
- `apps/playfin_desktop`: Windows, macOS, and Linux desktop shell (`libmpv` Direct Play, window vibrancy).
- `apps/playfin_web`: Web application shell (with optional lightweight CORS proxy documentation).

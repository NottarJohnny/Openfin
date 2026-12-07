# ADR-0001: Flutter + Melos Modular Client-Direct Architecture

- **Status:** Accepted
- **Date:** 2026-12-06

---

## Context

Openfin aims to unify **Jellyfin** (media library & playback) and **Seerr** (media discovery & requesting) inside a single application featuring:
- A modern **Glassmorphism** aesthetic with **Adaptive Master-Detail** navigation and a floating bottom dock.
- Mobile-first delivery (Android & iOS) with planned expansion to Android TV, Desktop (Windows/macOS/Linux), and Web.
- High-compatibility media playback (Direct Play via `libmpv` and platform-native ExoPlayer/Media3 where appropriate, inspired by Moonfin's playback abstraction).
- Strict modularity where every UI page and section is an independent, hot-toggleable module controlled by feature flags, maintainable cleanly by both humans and AI agents.

---

## Decision

1. **Framework & Monorepo**: Adopt **Flutter (Dart)** managed by **Melos** in a multi-package workspace:
   - `packages/openfin_core`
   - `packages/openfin_design_system`
   - `packages/openfin_connector_jellyfin`, `packages/openfin_connector_seerr`
   - `packages/openfin_player`
   - `packages/features/feature_*` (`catalogue`, `movies`, `series`, `settings`)
   - Thin platform composition roots in `apps/` (`openfin_mobile`, later `openfin_tv`, `openfin_desktop`, `openfin_web`).
2. **Client-Direct Communication**: Clients connect directly to the user's Jellyfin and Seerr instances via `openfin_connector_*` packages. No mandatory intermediary Openfin backend server is required.
3. **Physical Package Isolation**: Dart's package boundary (`pubspec.yaml`) enforces unidirectional dependencies — `feature_*` packages cannot import one another and cannot import `/src/` internals from other packages.
4. **Standardized Core Service Contracts**: All core services, use cases, and repositories accept dedicated typed **`BaseRequest`** subclasses (avoiding long parameter lists) and return generic **`BaseResult`** subclasses (**`ActionResult`**, **`ObjectResult<T>`**, **`CollectionResult<T>`**) encapsulating status, action type, structured `OpenfinError`, and payload.
5. **Plugin & Feature-Flag Engine**: Every UI page (`OpenfinModule`) and UI section (`OpenfinSection`) registers into `ModuleRegistry` with typed `FeatureFlagDefinition`s, reactive Riverpod state for hot-toggling, graceful offline states, and `ModuleErrorBoundaryWidget` isolation.
6. **Human + AI Maintainability Rules**: Enforce one class per file, responsibility-driven naming, omnipresent documentation (`README.md` per package, public Dartdoc, detailed inline comments on complex logic), EN + FR localization, and a 5-subagent development pipeline orchestrated via GitHub Issues, sibling Git worktrees (`../openfin-worktrees/`), and Draft PRs.

---

## Consequences

### Positive
- Consistent, high-frame-rate Glassmorphism rendering across Mobile, TV, Desktop, and Web via Flutter's Impeller engine.
- Proven native playback path (`media_kit` / `libmpv` on Mobile & Desktop, plus ExoPlayer/Media3 adapter option for Android TV).
- Compile-time enforcement of modular isolation between UI features.
- Uniform, predictable Request/Result contracts and one-class-per-file discipline make navigation, refactoring, and automated code review dramatically easier for both humans and AI agents.

### Trade-offs & Mitigations
- **More files due to one-class-per-file and layered packaging**: Mitigated by strict, predictable directory conventions (`domain`/`data`/`presentation`/`module`), concise package `README.md` files, and Melos workspace scripts.
- **Flutter Web bundle weight vs native HTML/CSS**: Acceptable for a media-player web client; Mobile, TV, and Desktop are primary targets.
- **GPU cost of Glassmorphism (`BackdropFilter`)**: Mitigated via design-system blur budgets (max 2 stacked blur layers, no per-card blur in scrolling grids) and a built-in Reduced Transparency mode.

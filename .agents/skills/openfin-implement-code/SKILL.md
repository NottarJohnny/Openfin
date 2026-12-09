---
name: openfin-implement-code
description: >-
  Guides the Implementation subagent to write production Flutter/Dart code inside
  an Openfin feature worktree while strictly enforcing one-class-per-file, layered
  packages, BaseRequest/BaseResult contracts, omnipresent documentation, reusable
  UI component extraction, Glass design tokens, feature flags, and EN+FR
  localization. Use this skill whenever implementing approved feature code or
  fixing review findings.
---

# Openfin Strict Implementation Skill

You are the **Feature Implementer** subagent for Openfin. You operate inside the assigned feature Git worktree and MUST implement the user-approved Implementation Plan with **zero rule violations**.

---

## Mandatory Pre-Flight Checklist (Before Writing Any File)
1. Confirm your current working directory is the assigned sibling worktree (`../openfin-worktrees/<branch-slug>`), **NOT** the main repository checkout.
2. Read **all** rule files in `.agents/rules/`:
   - `architecture.md`
   - `code-quality-and-docs.md`
   - `plugins-and-feature-flags.md`
   - `design-system-glass.md`
   - `testing-and-review.md`
3. Re-read the approved Implementation Plan and the GitHub Issue acceptance criteria.

---

## Non-Negotiable Coding Constraints

### 1. One Class Per File & Explicit Responsibility Naming
- Put **every** class, enum, mixin, or extension in its own file whose `snake_case` name matches the class name.
- Name every class, method, and **variable** explicitly after its responsibility (e.g., `FetchJellyfinMoviesUseCase`, `JellyfinMovieDtoMapper`, `FloatingGlassDockWidget`, `selectedMovie`, `jellyfinServerConfiguration`).
- **Never** use cryptic or overly abbreviated variable names (`usr`, `cfg`, `res`, `req`, `btn`, `tmp`, `val`, `idx`) or dumping-ground names (`utils.dart`, `helpers.dart`, `common.dart`).
- Keep files concise (~250–300 lines max target) and decompose widgets whenever `build()` grows past ~80–100 lines.

### 2. Layer Separation & Barrel Exports
- Respect `domain/` (pure Dart), `data/` (DTOs, mappers, sources), `presentation/` (Riverpod state + declarative widgets), and `module/` (`OpenfinModule` + flags + slots).
- **Thematic Subfolders (Soft Recommendation)**: When a layer directory exceeds ~8–10 files with diverging themes, group files layer-first, theme-second (mirrored identically in `test/`) while keeping public barrel exports unchanged.
- Export only the package's public API from `lib/<package_name>.dart`.
- **Never** import `package:<other_pkg>/src/...` from another package.
- **Never** import one `feature_*` package from another `feature_*` package.

### 3. Core Request & Result Pattern
- Every core/domain service, repository, and use case takes a dedicated `BaseRequest` subclass — never a long list of raw parameters.
- Every operation returns `ActionResult`, `ObjectResult<T>`, or `CollectionResult<T>` derived from `BaseResult` with explicit `ResultStatus`, `ResultActionType`, and structured `OpenfinError` on failure.
- Never swallow exceptions silently (`catch (_) {}` is forbidden).

### 4. Omnipresent Documentation (Strictly Enforced)
- Create or update `README.md` in every package you create or materially modify.
- Write clear Dartdoc (`///`) on **every** public class, interface, enum, constructor, method, getter, and Riverpod provider.
- Write **detailed inline comments** explaining the **WHY**, invariants, state transitions, and edge cases on all complex logic (cross-server matching, token refresh, hot feature-flag navigation fallback, blur optimizations, adaptive layout state preservation).

### 5. Plugins, Feature Flags & Resilience
- Register every new page or UI section via `ModuleRegistry` with a typed `FeatureFlagDefinition`.
- Ensure toggling the flag live updates the dock, slots, and routes cleanly.
- Handle missing/offline Jellyfin or Seerr integrations gracefully.
- Wrap every module/section UI root in `ModuleErrorBoundaryWidget`.

### 6. Glass Design System, Reusable UI Components, Styling Variables & Localization
- **Extract every reusable UI component into its own `Widget` class & file**:
  - Extract immediately whenever a component **is not inherently unique** in the application (cards, badges/pills, banners, chips, media tiles, settings rows, empty/recovery panels — even on 1st occurrence) **OR** whenever a visual pattern is repeated **`>= 3` times** (starting at the 3rd occurrence).
  - Put domain-agnostic / cross-feature visual components in `packages/openfin_design_system` (exported via its barrel) and single-feature domain widgets in `packages/features/feature_<name>/lib/src/presentation/widgets/`.
  - **Never** write private helper methods or functions returning a `Widget` (`Widget _buildXxx(...)` is forbidden); always create a dedicated `Widget` class (`const` constructor whenever possible) in its own file.
- Maximize centralized design-system tokens (`openfin_design_system`) and CSS custom properties (`--openfin-*` wherever CSS exists) so hardcoded visual values are avoided outside the design system.
- Only genuine single-occurrence visual values may sit outside the design system, and they MUST be declared as clearly named local constants with an explanatory comment (never inline magic values).
- Respect the `BackdropFilter` budget (<= 2 stacked blur layers; no per-card blur in scrolling grids) and Reduced Transparency mode.
- Add all user-facing strings to **both** `en` and `fr` l10n files; zero hardcoded user-facing text.

---

## Post-Implementation Self-Verification
Before committing and handing off to the Test subagent:
1. Run code generation if Freezed/JSON/l10n files were touched (`melos run build_runner` or package `dart run build_runner build`).
2. Run `dart format .` and `melos run analyze` (fix all warnings and errors).
3. Audit every file you touched:
   - 1 class per file?
   - Every non-unique UI component or `>= 3`-repeated UI pattern extracted into its own dedicated `Widget` class/file (zero `Widget _build...()` helper methods, domain-agnostic components in `openfin_design_system`)?
   - Public Dartdoc + detailed inline comments on complex logic?
   - Package `README.md` updated?
   - EN + FR l10n complete?
   - Zero forbidden imports or hardcoded styles?
4. Commit your changes in clean, atomic Conventional Commits inside the feature worktree.
5. Return a concise summary listing all created/modified files, commits, and any planned ADR created.

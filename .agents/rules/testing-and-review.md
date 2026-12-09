# Openfin — Testing Policy, Definition of Done & Code Review Rules

Openfin uses a **pragmatic and targeted testing strategy** combined with a **strict, automated + agentic Code Review gate**.

---

## 1. Pragmatic & Targeted Testing Policy

Tests are mandatory where regressions are most costly, without forcing brittle boilerplate tests on purely cosmetic layouts:

### Mandatory Unit Tests
1. **`openfin_core`**:
   - `BaseRequest` / `BaseResult` / `ObjectResult<T>` / `CollectionResult<T>` behavior and status/error helpers.
   - `ModuleRegistry` registration, dependency resolution, dock ordering, and slot lookup.
   - `FeatureFlagService` live toggling, parent-child flag cascading, persistence, and `isCoreRequired` protection.
2. **`openfin_connector_jellyfin` & `openfin_connector_seerr`**:
   - Request building, DTO → domain mapping, auth flows (credentials, Quick Connect, API key), pagination, and error mapping into `BaseResult` failures (using mocked/stubbed HTTP responses — zero live network calls in unit tests).
3. **Domain Use Cases & Mappers in `feature_*`**:
   - Non-trivial business logic (e.g., Jellyfin ↔ Seerr TMDB/IMDB cross-matching, state reducers, filters).

### Mandatory Widget Tests
1. **`openfin_design_system`**:
   - `FloatingGlassDockWidget` (dynamic items, active selection, zero-crash on item removal).
   - `AdaptiveMasterDetailScaffold` across `compact`, `medium`, and `expanded` viewport widths.
   - `GlassSurfaceWidget` normal mode vs Reduced Transparency mode.
2. **Module Hot-Toggling & Resilience**:
   - Enabling/disabling a module or section flag live updates the rendered UI cleanly without throwing.
   - `ModuleErrorBoundaryWidget` catches child errors and displays the fallback without crashing sibling widgets.
   - Required-server offline/unconfigured state renders the expected recovery state.

### Test Naming, Documentation & Hygiene
- **File & Suite Naming** (following Dart casing conventions):
  - Mirror `lib/src/...` paths — including any thematic subfolders (e.g., `test/domain/models/preferences/`, `test/components/surfaces/`) — in `test/...` with `<tested_class_snake_case>_test.dart` (e.g., `feature_flag_service_test.dart`, `object_result_test.dart`).
  - Use a matching root test suite group named `<TestedClassName>Test` (e.g., `group('FeatureFlagServiceTest', () { ... })`).
- **Test Method / Case Naming** (concise, camelCase segments separated by `_`):
  - Pattern: `<methodUnderTest>_<expectedResult>` or `<methodUnderTest>_<testedCase>_<expectedResult>` (keep names concise and readable — never overly verbose).
  - Examples:
    - `getMovies_returnsCollectionResult`
    - `getMovies_offlineServer_returnsOfflineResult`
    - `toggleFlag_coreRequired_returnsFailure`
- **Mandatory Per-Test Documentation (`Context` & `Expected result`)**:
  - Every unit and widget test MUST document its test case and expected behavior directly above the test using explicit `Context` and `Expected result` comments:
    ```dart
    // Context: The target module is marked as core-required (Settings).
    // Expected result: Returns a failed ActionResult and keeps the flag enabled.
    test('toggleFlag_coreRequired_returnsFailure', () async {
      // ...
    });
    ```
- Tests MUST be deterministic, isolated, fast, and independent of external network or system clock.

---

## 2. Definition of Done (DoD)

A feature branch is **NOT ready for review** until ALL of the following pass cleanly in the feature worktree:

1. **Formatting**: `dart format --output=none --set-exit-if-changed .` passes with 0 diffs.
2. **Static Analysis**: `melos run analyze` passes with **0 errors and 0 warnings**.
3. **Tests**: `melos run test` passes with **100% green tests** and includes the required targeted tests for all new/modified modules.
4. **Dependency Boundaries**: No `feature_*` depends on another `feature_*`, no external `/src/` imports exist, and `openfin_core` has zero internal Openfin dependencies.
5. **Documentation & Archived Spec**: Every touched package has an up-to-date `README.md`, public APIs have Dartdoc `///`, complex logic has detailed inline comments, ADRs exist for structural changes, and the human-approved Implementation Plan is archived in `specs/<issue-id>-<kebab-slug>.md` at the repository root.
6. **Localization**: All new user-facing strings are present in both `en` and `fr`.

---

## 3. Blocking Code Review Checklist

The Code Review subagent MUST reject (`CHANGES_REQUESTED`) any PR that violates any item below:

- [ ] **Functional Compliance**: Does the diff satisfy every acceptance criterion in the GitHub Issue?
- [ ] **Plan Compliance & Archived Spec (`specs/`)**: Is the human-approved Implementation Plan archived in `specs/<issue-id>-<kebab-slug>.md` at the repository root, and does the implementation match it (or clearly document any agreed deviation)?
- [ ] **One Class Per File**: Does every new/modified class live in its own appropriately named file?
- [ ] **Responsibility-Driven Naming**: Are all class, method, file, and variable names explicit and free of cryptic abbreviations (`usr`, `cfg`, `res`, `tmp`, etc.) or dumping-ground names (`Utils`/`Helper`/`Manager`)?
- [ ] **Documentation Quality**: Are package `README.md`, public Dartdoc (`///`), and detailed inline comments on complex logic present and accurate?
- [ ] **Layered Architecture & Isolation**: Strict `domain`/`data`/`presentation`/`module` separation, barrel-only exports, zero cross-feature imports?
- [ ] **Core Request/Result Contracts**: Do services/use cases use typed `BaseRequest` objects and return `BaseResult` / `ObjectResult<T>` / `CollectionResult<T>`?
- [ ] **Plugins & Feature Flags**: Are all new UI pages/sections registered via `ModuleRegistry`, hot-toggleable, offline-safe, and wrapped in `ModuleErrorBoundary`?
- [ ] **Reusable UI Components (`>= 3` & Non-Unique Vocation)**: Is every UI pattern that is not inherently unique in the app—or that appears **3 or more times (`>= 3`)**—extracted into a dedicated `Widget` class in its own file (zero `Widget _build...()` helper methods), placed in `openfin_design_system` when domain-agnostic and in `feature_<name>/lib/src/presentation/widgets/` when feature-specific?
- [ ] **Glass Design System, Variables & l10n**: Are styling values maximized in design-system tokens / CSS variables (only justified single-occurrence named local constants outside it), blur budget respected, Adaptive Master-Detail used, and EN + FR translations complete?
- [ ] **Tests & DoD**: Required unit/widget tests added and passing, test naming (`<tested_class>_test.dart` & `<method>_[<case>_]<expectedResult>`) and `Context` / `Expected result` comments respected, `dart format` & `analyze` clean?

> **Advisory (Non-Blocking):** Thematic subfolder organization within a layer directory (`~8–10+` files with diverging themes, layer-first, theme-second; see `architecture.md` §3) is a **soft recommendation** — record as a non-blocking suggestion unless a directory has devolved into an obvious unorganized dumping ground.

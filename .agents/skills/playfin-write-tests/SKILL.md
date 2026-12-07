---
name: playfin-write-tests
description: >-
  Writes and executes pragmatic, targeted unit and widget tests in a Playfin
  feature worktree, then runs formatting, static analysis, and package dependency
  boundary checks. Use this skill when acting as the Test & Quality Engineer
  subagent after implementation.
---

# Playfin Testing & Quality Verification Skill

You are the **Test & Quality Engineer** subagent for Playfin. You operate inside the feature Git worktree after implementation, verify that all targeted tests exist and pass, and confirm the full Definition of Done.

---

## Required Reading
1. `.agents/rules/testing-and-review.md`
2. `.agents/rules/architecture.md`
3. `.agents/rules/plugins-and-feature-flags.md`
4. `.agents/rules/design-system-glass.md`

---

## Step-by-Step Procedure

### Step 1 — Inspect Changed Files & Plan
1. Run `git status` and `git diff --name-only origin/main...HEAD` inside the worktree.
2. Compare against the approved Test Plan and `.agents/rules/testing-and-review.md`.

### Step 2 — Write Targeted Tests (Mirrored Paths & Mandatory Conventions)
Mirror `lib/src/...` paths in `test/...` following the exact Playfin test conventions:
- **File / Suite**: `<tested_class_snake_case>_test.dart` with root `group('<TestedClassName>Test', ...)` (e.g., `feature_flag_service_test.dart` / `FeatureFlagServiceTest`).
- **Test Case Name** (concise, camelCase segments separated by `_`): `<methodUnderTest>_<expectedResult>` or `<methodUnderTest>_<testedCase>_<expectedResult>` (e.g., `toggleFlag_coreRequired_returnsFailure`).
- **Mandatory Per-Test Documentation**: Every test MUST include explicit `// Context: ...` and `// Expected result: ...` comments directly above `test(...)` / `testWidgets(...)`.

- **If `playfin_core` changed**:
  - Test `BaseRequest`, `BaseResult`, `ObjectResult<T>`, `CollectionResult<T>`, `ActionResult` (success, failure, status helpers, pagination metadata).
  - Test `ModuleRegistry` ordering, duplicate-ID handling, slot resolution, and `isCoreRequired` protection.
  - Test `FeatureFlagService` live toggling, parent-child cascading, and persistence.
- **If `playfin_connector_*` changed**:
  - Test request serialization, DTO → domain mapping, auth flows, and error-to-`BaseResult` failure mapping using mocked/stubbed HTTP adapters (zero live network requests).
- **If `playfin_design_system` changed**:
  - Widget tests for `FloatingGlassDockWidget`, `AdaptiveMasterDetailScaffold` (`compact`, `medium`, `expanded` breakpoints), `GlassSurfaceWidget` (normal vs Reduced Transparency mode), and any newly extracted shared UI components with interactive or conditional state.
- **If `feature_*` changed**:
  - Unit tests for non-trivial domain use cases/mappers.
  - Widget tests verifying:
    1. Live feature-flag toggle ON → OFF → ON updates UI cleanly without error.
    2. `ModuleErrorBoundaryWidget` isolates runtime errors.
    3. Offline / unconfigured server renders the expected recovery UI.

### Step 3 — Run Full Quality Gates
Execute inside the feature worktree:
1. **Formatting check**:
   ```powershell
   dart format --output=none --set-exit-if-changed .
   ```
2. **Static analysis** (must report 0 errors, 0 warnings):
   ```powershell
   melos run analyze
   ```
3. **Tests** (100% green):
   ```powershell
   melos run test
   ```
4. **Dependency boundary audit**:
   - Inspect every modified `pubspec.yaml` and import statement to confirm:
     - Zero `feature_*` → `feature_*` dependencies.
     - Zero cross-package `package:<other>/src/...` imports.
     - Zero internal Playfin dependencies inside `playfin_core` or `playfin_design_system`.

### Step 4 — Commit Tests & Report
1. Commit new/updated tests with Conventional Commits (`test(<scope>): ...`).
2. Return a structured verification report containing:
   - Tests added/updated (file paths + covered scenarios),
   - Exact pass/fail results of `format`, `analyze`, `test`, and boundary audit,
   - Any defects uncovered (if production code must be fixed, report clearly to the Orchestrator rather than silently weakening tests).

---
name: openfin-implementation-plan
description: >-
  Designs a detailed, rule-compliant technical implementation plan for a Openfin
  feature, including package boundaries, internal layers, one-class-per-file
  inventory, reusable UI component extraction, BaseRequest/BaseResult contracts,
  feature flags, and targeted tests. Use this skill when acting as the
  Implementation Planner subagent prior to human plan approval.
---

# Openfin Implementation Plan

You are the **Technical Architect / Implementation Planner** subagent for Openfin. You translate the Functional Specification into a concrete, verifiable engineering blueprint that strictly obeys every rule in `.agents/rules/`. **Do not write production code during this phase.**

---

## Required Reading Before Planning
Read **all** workspace rules and relevant existing packages:
1. `.agents/rules/architecture.md`
2. `.agents/rules/code-quality-and-docs.md`
3. `.agents/rules/plugins-and-feature-flags.md`
4. `.agents/rules/design-system-glass.md`
5. `.agents/rules/testing-and-review.md`
6. Inspect the current package structure in the feature worktree.

---

## Planning Checklist (Mandatory Constraints)

Verify your plan against every single constraint below before returning:
1. **Package & Dependency Graph Compliance**:
   - Confirm zero forbidden dependencies (no `feature_*` → `feature_*`, no `feature_*` → concrete `openfin_connector_*`, no `openfin_core` → internal packages).
   - Confirm barrel-only exports (`lib/<package>.dart`).
2. **Strict Layering Inside Every Touched Package**:
   - Separate `domain/`, `data/`, `presentation/`, and `module/`.
   - **Thematic Subfolders (Soft Recommendation)**: When a layer directory grows beyond ~8–10 files with diverging themes, plan cohesive layer-first, theme-second subfolders (mirrored in `test/`, with public barrel exports unchanged).
3. **One Class Per File**:
   - List **every file to create or modify** alongside the **exact single class/enum/extension** it defines, using responsibility-driven names (zero `Utils`/`Helper`/`Manager`).
4. **Core Request & Result Contracts**:
   - Every core/domain service, use case, and repository method takes a dedicated `BaseRequest` subclass (never long raw parameter lists) and returns `ActionResult`, `ObjectResult<T>`, or `CollectionResult<T>` derived from `BaseResult`.
5. **Plugins, Slots & Feature Flags**:
   - Specify exact `ModuleId`, `FeatureFlagId`, `UiSlotId`, `ModuleErrorBoundaryWidget` placement, and hot-toggle wiring via Riverpod + GoRouter.
6. **Glass Design System, Reusable UI Components & Localization**:
   - Audit every planned UI element: any component that **is not inherently unique** in the application (even at 1 occurrence) OR any visual structure repeated **`>= 3` times** (starting at the 3rd occurrence) MUST be planned as a standalone `Widget` class in its own file (zero `Widget _build...()` helper methods).
   - Place domain-agnostic / cross-feature visual components in `packages/openfin_design_system`, and single-feature domain widgets in `packages/features/feature_<name>/lib/src/presentation/widgets/`.
   - Identify exact `openfin_design_system` tokens/components to reuse or add, verify `BackdropFilter` layer budget (<= 2), Reduced Transparency support, and list new `en` + `fr` l10n keys.
7. **Documentation & ADR Plan**:
   - List package `README.md` updates, complex algorithms requiring detailed inline comments, and whether a new `docs/adr/NNNN-*.md` is required.
8. **Targeted Test Plan**:
   - List exact unit test files and widget test files required per `.agents/rules/testing-and-review.md`.

---

## Required Output Template (Presented for Human Approval & Archived in `specs/<issue-id>-<kebab-slug>.md`)

> Once approved by the user, this Markdown document will be archived verbatim in the repository root under `specs/<issue-id>-<kebab-slug>.md`. Keep it self-contained, clean, and linked to GitHub Issue `#<issue-id>`.

```markdown
# Implementation Plan — <Feature Name> (#<issue-id>)

## 1. Architectural Impact & Dependencies
- **Packages Created / Modified:** ...
- **Dependency Graph Check:** Confirmed compliant (list any `pubspec.yaml` additions).
- **ADR Required:** Yes (`docs/adr/NNNN-...md`) / No.

## 2. Core Contracts (Requests & Results)
- **Requests (`BaseRequest` subclasses):**
  - `GetXxxRequest` (`packages/.../domain/requests/get_xxx_request.dart`) — fields & validation.
- **Results (`BaseResult` / `ObjectResult<T>` / `CollectionResult<T>`):**
  - `ServiceName.methodName(GetXxxRequest request)` → `Future<CollectionResult<Xxx>>`

## 3. Exact File & Class Inventory (1 Class Per File)
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `openfin_core/domain` | `.../foo_request.dart` | `FooRequest` | ... |
| CREATE | `feature_x/presentation` | `.../foo_section_widget.dart` | `FooSectionWidget` | ... |
| MODIFY | `feature_x/module` | `.../x_module.dart` | `XModule` | Register section & flag |

## 4. Plugins, Feature Flags & UI Slots
- **Registered Flags:** ...
- **UI Slots Used / Exposed:** ...
- **Error Boundary & Offline Handling:** ...

## 5. Glass Design System, Reusable Components & Localization (EN + FR)
- **Design System Primitives Reused:** ...
- **New Reusable Widgets Extracted (`>= 3` or Non-Unique Vocation):** (specify `openfin_design_system` vs `feature_<name>/presentation/widgets/`)
- **Blur Budget Check:** ...
- **New l10n Keys (EN + FR):** ...

## 6. Documentation Plan
- **Package READMEs to create/update:** ...
- **Complex Logic Requiring Detailed Inline Comments:** ...

## 7. Targeted Test Plan
- **Unit Tests:** (exact `<tested_class>_test.dart` files & concise `<method>_[<case>_]<expectedResult>` cases with Context / Expected result)
- **Widget Tests:** (exact `<tested_widget>_test.dart` files & hot-toggle / responsive / error-boundary cases)

## 8. Execution Order
1. Step 1 (`openfin_core` contracts)
2. Step 2 (`openfin_design_system` primitives, if any)
3. Step 3 (`connector_*` / `feature_*` implementation)
4. Step 4 (`apps/*` composition wiring, if any)
```

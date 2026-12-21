# Openfin — Project Governance & Orchestrator Guide

Openfin is a modern, modular **Jellyfin + Seerr** media client built with **Flutter (Dart)** in a **Melos monorepo** (Client-Direct architecture, mobile-first, scaling to Android TV, Desktop, and Web).

Its defining pillars are:
- **Modern Glassmorphism UI** with an **Adaptive Master-Detail** layout and a **floating bottom glass dock** (`Catalogue`, `Library`, `Settings`).
- **Plugin & Feature-Flag Architecture**: every UI page and UI section is an independent, hot-toggleable module registered dynamically at runtime.
- **Strict Maintainability (Human + AI)**: uniform layered packages, **one class per file**, **mandatory extraction of reusable UI components** (`>= 3` occurrences or non-unique vocation), responsibility-driven naming, omnipresent documentation, and typed `BaseRequest` / `BaseResult` contracts.

---

## 1. Modular Rules Index

All contributors (human and AI) **MUST** follow the detailed rules in `.agents/rules/`:

| Rule File | Scope |
| :--- | :--- |
| [architecture.md](./.agents/rules/architecture.md) | Melos monorepo structure, strict dependency graph, internal package layers, `BaseRequest` & `BaseResult` contracts |
| [code-quality-and-docs.md](./.agents/rules/code-quality-and-docs.md) | **One class per file**, explicit naming, mandatory documentation everywhere, strict Dart/Riverpod/Freezed standards |
| [plugins-and-feature-flags.md](./.agents/rules/plugins-and-feature-flags.md) | `OpenfinModule` & `OpenfinSection` contracts, `ModuleRegistry`, UI slots, hot-toggleable flags, `ModuleErrorBoundary` |
| [design-system-glass.md](./.agents/rules/design-system-glass.md) | Glassmorphism tokens, **reusable UI component extraction (`>= 3` or non-unique)**, `BackdropFilter` budget, Adaptive Master-Detail, floating dock, EN + FR `l10n` |
| [testing-and-review.md](./.agents/rules/testing-and-review.md) | Pragmatic targeted testing policy, Definition of Done, blocking Code Review checklist |

Project context documents:
- [docs/VISION.md](./docs/VISION.md) — Product vision and UX principles
- [docs/ROADMAP.md](./docs/ROADMAP.md) — Phased implementation roadmap
- [docs/BUILD.md](./docs/BUILD.md) — Full application build (including native WireGuard engine) and device deployment guide
- [docs/adr/](./docs/adr/) — Architecture Decision Records
- [specs/](./specs/) — Archived human-approved Implementation Plans (`specs/<issue-id>-<kebab-slug>.md`)

---

## 2. Multi-Agent Development Pipeline (Orchestrator Role)

The primary agent acts as the **Orchestrator**. For every new feature or significant change, the Orchestrator **MUST** activate the [`openfin-feature-orchestrator`](./.agents/skills/openfin-feature-orchestrator/SKILL.md) skill and coordinate the following specialized subagents:

1. **Brainstorm & Alignment** (Orchestrator + User): clarify goals, scope, edge cases, and feature flags.
2. **Upstream Tracking & Isolation** (Orchestrator — **before detailed analysis**):
   - Create a GitHub **Issue** (`gh issue create`).
   - Create a dedicated **Git Worktree** in the sibling directory `../openfin-worktrees/<branch-slug>` on branch `feat/<issue-id>-<slug>` (or `fix/...`, `chore/...`).
   - Push the branch and open a linked **Draft Pull Request** (`Closes #<issue-id>`).
3. **Subagent 1 — Functional Analysis** ([`openfin-functional-analysis`](./.agents/skills/openfin-functional-analysis/SKILL.md)): writes the detailed functional specification and acceptance criteria based on the brainstorm and updates the GitHub Issue.
4. **Subagent 2 — Implementation Plan** ([`openfin-implementation-plan`](./.agents/skills/openfin-implementation-plan/SKILL.md)): designs the exact package, layer, file, class (1 class/file), Request/Result, feature-flag, and test plan.
5. **Human Approval Gate & Plan Archiving (Mandatory)**: the Orchestrator presents the Implementation Plan to the user and **waits for explicit approval** before writing code. Immediately upon approval (and before Step 6), the Orchestrator **MUST** archive and commit the approved plan in the repository root under `specs/<issue-id>-<kebab-slug>.md` inside the feature worktree.
6. **Subagent 3 — Implementation** ([`openfin-implement-code`](./.agents/skills/openfin-implement-code/SKILL.md)): implements the approved plan inside the feature worktree while strictly enforcing all repository rules.
7. **Subagent 4 — Tests & Quality** ([`openfin-write-tests`](./.agents/skills/openfin-write-tests/SKILL.md)): writes and runs targeted tests, formatting, static analysis, and dependency-boundary checks.
8. **Subagent 5 — Code Review** ([`openfin-code-review`](./.agents/skills/openfin-code-review/SKILL.md)): audits the full diff against the Issue, Plan, and every rule file. Loops back to Implementation/Tests until verdict is `APPROVED`.
9. **Handoff** (Orchestrator): pushes final commits, posts the verification summary on the PR, marks the PR **Ready for Review**, and never auto-merges without explicit user confirmation.

---

## 3. Language & Git Conventions

- **Code, file names, identifiers, Dartdoc, technical docs, and commit messages**: **English**.
- **User interface (`l10n`)**: **Multilingual from day one (English + French)**; zero hardcoded user-facing text.
- **Commits**: Conventional Commits (`feat(movies): ...`, `fix(seerr): ...`, `refactor(core): ...`, `docs(adr): ...`, `test(core): ...`, `chore(rules): ...`).
- **Branches**: `<type>/<issue-id>-<kebab-slug>` (e.g., `feat/12-floating-glass-dock`).
- **Worktrees**: Always created in `../openfin-worktrees/<branch-slug>` (never inside the main repository tree).

---

## 4. Standard Workspace Commands & Full App Builds

```bash
melos bootstrap                                   # Link packages and fetch dependencies
melos run format:check                            # Verify dart format across all packages
melos run verify:boundaries                       # Enforce package dependency boundaries & barrel-only imports
melos run analyze                                 # Run dart analyze (0 warnings, 0 errors required)
melos run test                                    # Execute unit and widget tests
```

### Full Mobile Build & Device Deployment (`openfin-build-deploy`)
- Whenever building or deploying `apps/openfin_mobile` (especially from a fresh clone or sibling Git worktree), agents **MUST** activate the [`openfin-build-deploy`](./.agents/skills/openfin-build-deploy/SKILL.md) skill and follow [docs/BUILD.md](./docs/BUILD.md).
- **Mandatory prerequisite:** Compile the gitignored userspace WireGuard native library (`tool/build_wireguard_native.ps1 -Target android` on Windows, or `./tool/build_wireguard_native.sh android|ios` on macOS/Linux) **before** running `flutter build` / `flutter run`, otherwise WireGuard VPN transport will report that it is not built for the target platform.

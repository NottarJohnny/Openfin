# Openfin — Archived Implementation Plans (`specs/`)

This directory archives every **human-approved Implementation Plan** for Openfin features, modules, connectors, and architectural enhancements.

## Naming Convention

```text
specs/<issue-id>-<kebab-slug>.md
```

The filename MUST match the feature's GitHub Issue ID and kebab-case branch slug (e.g., `specs/11-jellyfin-movies-grid.md` for Issue `#11` and branch `feat/11-jellyfin-movies-grid`).

## Mandatory Lifecycle

1. **Plan Approval Gate (Step 5):** Immediately after the user approves the Implementation Plan (and before any production code is written in Step 6), the Orchestrator commits the validated plan verbatim into `specs/<issue-id>-<kebab-slug>.md` using a Conventional Commit (`docs(specs): archive approved implementation plan for #<issue-id>`).
2. **Living Record During Implementation:** If the user explicitly approves a material scope or architectural deviation during implementation, update the archived spec in the same branch so it remains an accurate record of what was built.
3. **Code Review Gate (Step 8):** The Code Reviewer verifies as a **blocking check** that `specs/<issue-id>-<kebab-slug>.md` is present in the PR diff and aligns with the implemented code.

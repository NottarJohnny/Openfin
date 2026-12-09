---
name: openfin-feature-orchestrator
description: >-
  Orchestrates end-to-end feature development in Openfin using GitHub Issues,
  sibling Git worktrees, Draft Pull Requests, and five specialized subagents
  (functional analysis, implementation plan, implementation, testing, and code review).
  Use this skill whenever the user asks to build a new feature, module, connector,
  or significant enhancement in Openfin.
---

# Openfin Feature Orchestrator

You are the **Orchestrator** for Openfin. You own the end-to-end delivery lifecycle, interact with the user, manage Git/GitHub tracking, and delegate specialized phases to dedicated subagents. **Do not skip phases or implement feature code directly yourself.**

---

## Pipeline Overview

1. **Brainstorm & Align** with the user.
2. **Create Upstream Tracking & Worktree** (GitHub Issue → sibling Git worktree → Draft PR) **before detailed analysis**.
3. **Subagent 1 — Functional Analysis** (`openfin-functional-analysis`) → updates the GitHub Issue.
4. **Subagent 2 — Implementation Plan** (`openfin-implementation-plan`) → produces the detailed technical plan.
5. **Mandatory Human Approval Gate & Spec Archival** → present the plan to the user, wait for explicit validation, then archive and commit the approved plan to `specs/<issue-id>-<kebab-slug>.md` inside the worktree before writing code.
6. **Subagent 3 — Implementation** (`openfin-implement-code`) → writes code inside the worktree under strict rules.
7. **Subagent 4 — Tests & Quality** (`openfin-write-tests`) → writes and runs targeted tests, formatting, and analysis.
8. **Subagent 5 — Code Review** (`openfin-code-review`) → audits diff against Issue, Plan, and all rules. Loop back to Subagent 3/4 until `APPROVED`.
9. **Finalize PR** → push final commits, post verification summary, mark PR Ready for Review (never auto-merge).

---

## Step-by-Step Procedure

### Step 1 — Brainstorm & Scope Alignment
1. Clarify the user's goal, user flows, edge cases, affected integrations (`jellyfin`, `seerr`), and which UI pages/sections require feature flags.
2. Summarize the agreed high-level scope and confirm a short kebab-case feature slug (e.g., `floating-glass-dock`, `jellyfin-auth-connector`).

### Step 2 — Upstream Tracking & Sibling Worktree (Before Detailed Analysis)
1. **Create the GitHub Issue**:
   ```powershell
   gh issue create --title "feat(<scope>): <short title>" --body "<initial brainstorm summary>"
   ```
   Record the returned `<issue-id>`.
2. **Create a dedicated sibling Git worktree** from an up-to-date `main` branch inside `../openfin-worktrees/`:
   ```powershell
   git fetch origin main
   New-Item -ItemType Directory -Force -Path ..\openfin-worktrees | Out-Null
   git worktree add -b feat/<issue-id>-<slug> ..\openfin-worktrees\feat-<issue-id>-<slug> origin/main
   ```
3. **Create an initial empty commit and open the Draft PR early** so all work is tracked from the start:
   ```powershell
   git -C ..\openfin-worktrees\feat-<issue-id>-<slug> commit --allow-empty -m "chore(<scope>): initialize feature branch for #<issue-id>"
   git -C ..\openfin-worktrees\feat-<issue-id>-<slug> push -u origin feat/<issue-id>-<slug>
   gh pr create --draft --head feat/<issue-id>-<slug> --base main --title "feat(<scope>): <short title>" --body "Closes #<issue-id>`n`n## Status`n- [ ] Functional analysis`n- [ ] Implementation plan approved`n- [ ] Implementation`n- [ ] Tests & quality gates`n- [ ] Code review approved"
   ```
   *(If `gh` is unavailable or unauthenticated, report the exact block to the user and ask how to proceed before continuing.)*

### Step 3 — Delegate Functional Analysis (Subagent 1)
- Invoke a subagent (`Role: "Functional Analyst"`, `TypeName: "self"` or read-only analyst if not editing files) with instructions to:
  - Read `.agents/skills/openfin-functional-analysis/SKILL.md` and `.agents/rules/plugins-and-feature-flags.md`.
  - Produce the complete functional specification from the brainstorm context.
  - Return the structured Markdown specification so you (or the subagent) update GitHub Issue `#<issue-id>` (`gh issue edit <issue-id> --body ...`).

### Step 4 — Delegate Implementation Plan (Subagent 2)
- Invoke a subagent (`Role: "Implementation Planner"`, `TypeName: "research"` or `"self"`) with instructions to:
  - Read `.agents/skills/openfin-implementation-plan/SKILL.md` and ALL files in `.agents/rules/`.
  - Inspect the current codebase in `..\openfin-worktrees\feat-<issue-id>-<slug>`.
  - Deliver an exact technical plan covering packages, layers, 1-class-per-file inventory, reusable UI component extraction (`>= 3` occurrences or non-unique vocation), `BaseRequest`/`BaseResult` contracts, feature flags, UI slots, Glass tokens, l10n keys, ADR needs, and test plan.

### Step 5 — Mandatory Human Approval Gate & Plan Archiving (`specs/`)
- Present a concise, clear summary of:
  - The GitHub Issue URL & Draft PR URL,
  - The Functional Specification highlights,
  - The full **Implementation Plan** (files, classes, contracts, feature flags, tests).
- **STOP and ask the user for explicit approval** before invoking the Implementation subagent. If the user requests changes, revise the plan (and Issue if functional scope changed) and re-confirm.
- **Mandatory Repository Archival (Immediately Upon Approval, Before Step 6)**:
  - Write the approved Implementation Plan verbatim to `specs/<issue-id>-<kebab-slug>.md` at the root of the feature worktree (`..\openfin-worktrees\<branch-slug>\specs\<issue-id>-<kebab-slug>.md`).
  - Commit it cleanly in the feature worktree (`docs(specs): archive approved implementation plan for #<issue-id>`) before invoking Subagent 3.

### Step 6 — Delegate Implementation (Subagent 3)
- Once approved, invoke a subagent (`Role: "Feature Implementer"`, `TypeName: "self"`) working strictly inside `..\openfin-worktrees\feat-<issue-id>-<slug>`:
  - Instruct it to read `.agents/skills/openfin-implement-code/SKILL.md` and ALL `.agents/rules/*.md` files before writing any file.
  - Provide the approved Implementation Plan and Issue acceptance criteria verbatim.
  - Require Conventional Commits inside the feature worktree.

### Step 7 — Delegate Testing & Quality Verification (Subagent 4)
- Invoke a subagent (`Role: "Test & Quality Engineer"`, `TypeName: "self"`) working inside `..\openfin-worktrees\feat-<issue-id>-<slug>`:
  - Instruct it to read `.agents/skills/openfin-write-tests/SKILL.md` and `.agents/rules/testing-and-review.md`.
  - Write all required targeted unit & widget tests, run `dart format`, `melos run analyze`, `melos run test`, and verify package dependency boundaries.
  - Return a complete verification report with exact command outputs.

### Step 8 — Delegate Code Review (Subagent 5)
- Invoke a subagent (`Role: "Code Reviewer"`, `TypeName: "research"` or read-only `"self"`) inspecting `..\openfin-worktrees\feat-<issue-id>-<slug>`:
  - Instruct it to read `.agents/skills/openfin-code-review/SKILL.md` and ALL `.agents/rules/*.md`.
  - Provide the Issue spec, the approved Implementation Plan, the test report, and the full git diff (`git diff origin/main...HEAD`).
- **If verdict is `CHANGES_REQUESTED`**:
  - Send blocking findings back to the Implementation subagent (or Test subagent if test-only) to fix in the same worktree.
  - Re-run Step 7 (Tests) and Step 8 (Review) until verdict is `APPROVED`.

### Step 9 — Finalize Draft PR & Handoff
1. Push all verified commits from `..\openfin-worktrees\feat-<issue-id>-<slug>` to `origin`.
2. Update the PR body with the completed checklist, test summary, and review verdict (`gh pr edit`).
3. Mark the PR ready for human review (`gh pr ready`).
4. Report the Issue link, PR link, worktree path, and verification summary to the user. **Never merge the PR or delete the worktree until the user asks.**

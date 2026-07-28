---
description: Build one task from the current open change. TDD for software, acceptance-driven for generic. Reviews and documents once per feature.
argument-hint: [change-id/task-id-optional]
allowed-tools: Read, Write, Edit, Bash, Grep, Glob, Task, AskUserQuestion, TodoWrite
---

# /do-it:build — Build one task

A single iteration of the loop. Reads `.do-it/specs/` (current truth) and `.do-it/changes/` (open proposals), picks the next unchecked task in the next open change, builds it under appropriate discipline, and — when that task completes a feature — reviews, documents, and archives the whole change.

This command does **one task per invocation** by design. The same logic runs autonomously when `/do-it:ralph` is active.

## Process

Read the skill file at `${CLAUDE_PLUGIN_ROOT}/skills/build-loop/SKILL.md` and follow the iteration contract defined there.

**Argument**: `$1` (optional) — a specific `change-id/task-id` to build (e.g. `2026-05-26-add-oauth/T2`). If omitted, pick the next unchecked task from the earliest open change.

## Prerequisites

- `.do-it/specs/` exists with at least `_meta.json` and `prd.md` (run `/do-it:prd` first, or `/do-it:map` for brownfield).
- If no open change exists in `.do-it/changes/`, the skill will propose one from the PRD before building.

## Discipline

Per task, mechanically — no LLM reviewers, no token cost:

- **Software projects** — Iron Law (failing test first, watch it fail, minimal implementation, watch it pass). `typecheck_cmd`, `lint_cmd`, `test_cmd`, and `scripts/security-check.sh` must all be green before the box is checked. Commit per task. **One branch per change**: before a change's first task, create the change's branch off the current HEAD — resolve the name with `scripts/branch-name.sh <change-id>` from `_meta.json.branch_template` (default `feat/{feature}-{slug}`; `branch_per_change`, default on) and commit all its tasks there; the branch is left for you to merge unless `auto_merge` is set.
- **Generic projects** — produce the artifact section by section, validate against the change's acceptance criteria.
- **Both** — fresh subagent per task to keep context clean. No "should I continue?" pauses.

Once per feature (`review_cadence` / `wiki_cadence`, both default `per-feature`): the UI-first gate, the review, the docs pass, the retrospective, the archive.

## Outcome

After one task completes:

- `tasks.md` checked, with a short outcome note.
- One line appended to `.do-it/progress.md`.
- `AGENTS.md` updated only for discoveries meeting the admission threshold (cost >1 attempt to discover, or applies to ≥2 future tasks; ≤2 lines, dated) — see `skills/retrospect/references/agents-md-template.md`.
- `.do-it/loop-memo.md` refreshed.
- For software: commit `feat: [{change-id}/{task-id}] {Task Title}`.

If the task was the **last unchecked task in its change**, the feature completes:

- The **feature review** runs — two subagents in parallel over the whole change. REVISE → `/do-it:iterate` then re-review; REJECT → only the blocking tasks reopen.
- On PASS: the delta `spec.md` is merged into `.do-it/specs/<domain>/spec.md`, the change folder moves to `.do-it/changes/archive/<YYYY-MM-DD>-<id>/`, and the **wiki pass** + **retrospective** run as subagents.

If the task completes the change's UI work, the **UI-first gate** runs instead: a mechanical self-check plus real UI verification (argent for mobile, Playwright for web, per `ui_verify`) before any backend task starts.

## Next step

Tell the user: "Built {change-id}/{task-id}. Next: /do-it:build for {next-task}."

At a gate: "UI-first gate on {change-id}: {passed|your eyes needed on {routes}}."

If a feature was reviewed and archived: "Archived {change-id} — review PASS, {N} tasks. {M} open changes remain."

If all changes are done and all specs satisfied, emit `<promise>COMPLETE</promise>`.

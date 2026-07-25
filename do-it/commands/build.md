---
description: Build one task from the current open change. TDD for software, acceptance-driven for generic. Ingests result into docs/.
argument-hint: [change-id/task-id-optional]
allowed-tools: Read, Write, Edit, Bash, Grep, Glob, Task, AskUserQuestion, TodoWrite
---

# /do-it:build — Build one task

A single iteration of the loop. Reads `.do-it/specs/` (current truth) and `.do-it/changes/` (open proposals), picks the next unchecked task in the next open change, builds it under appropriate discipline, runs the docs/ Ingest, archives the change if all tasks are done.

This command does **one task per invocation** by design. The same logic runs autonomously when `/do-it:ralph` is active.

## Process

Read the skill file at `${CLAUDE_PLUGIN_ROOT}/skills/build-loop/SKILL.md` and follow the iteration contract defined there.

**Argument**: `$1` (optional) — a specific `change-id/task-id` to build (e.g. `2026-05-26-add-oauth/T2`). If omitted, pick the next unchecked task from the earliest open change.

## Prerequisites

- `.do-it/specs/` exists with at least `_meta.json` and `prd.md` (run `/do-it:prd` first, or `/do-it:map` for brownfield).
- If no open change exists in `.do-it/changes/`, the skill will propose one from the PRD before building.

## Discipline

The skill enforces:

- **Software projects** — Iron Law (failing test first, watch it fail, minimal implementation, watch it pass). Run typecheck/lint/tests. Commit per task. **One branch per change**: before a change's first task, create the change's branch off the current HEAD — resolve the name with `scripts/branch-name.sh <change-id>` from `_meta.json.branch_template` (default `feat/{feature}-{slug}`; `branch_per_change`, default on) and commit all its tasks there; the branch is left for you to merge unless `auto_merge` is set.
- **Generic projects** — produce the artifact section by section, validate against the change's acceptance criteria.
- **Both** — fresh subagent per task to keep context clean. No "should I continue?" pauses.

## Outcome

After one task completes:

- `tasks.md` checked, with outcome detail appended.
- `.do-it/progress.md` gets a new block.
- `AGENTS.md` updated only for discoveries meeting the admission threshold (cost >1 attempt to discover, or applies to ≥2 future tasks; ≤2 lines, dated) — see `skills/retrospect/references/agents-md-template.md`.
- `docs/` Ingest runs (LLM Wiki): updates affected entity pages, appends `docs/log.md`.
- For software: commit `feat: [{change-id}/{task-id}] {Task Title}`.

If the task was the **last unchecked task in its change**, the change is archived:
- `.do-it/changes/<id>/specs/<domain>/spec.md` (the delta) is merged into `.do-it/specs/<domain>/spec.md`.
- The change folder moves to `.do-it/changes/archive/<YYYY-MM-DD>-<id>/`.

## Next step

Tell the user: "Built {change-id}/{task-id}. Run `/do-it:review` to verify, or `/do-it:build` again for the next task."

If a change was archived, also say: "Archived {change-id}. {N} open changes remain."

If all changes are done and all specs satisfied, emit `<promise>COMPLETE</promise>`.

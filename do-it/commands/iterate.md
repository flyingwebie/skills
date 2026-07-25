---
description: Apply review fixes. Root-cause only — no symptom fixes.
argument-hint: "[change-id/task-id optional]"
allowed-tools: Read, Write, Edit, Bash, Grep, Glob, Task, AskUserQuestion, TodoWrite
---

# /do-it:iterate — Apply review fixes

Run after `/do-it:review` returns **REVISE**. Reads the review notes from `.do-it/progress.md` and fixes them under root‑cause discipline (lifted from superpowers `systematic-debugging`).

For **REJECT** verdicts, don't use `/do-it:iterate` — the task's box is already unchecked in `tasks.md` (with `<!-- last_reject_reason -->` beside it), so the next `/do-it:build` redoes it cleanly with that context. `/do-it:iterate` is specifically for the "good enough but needs these specific fixes" case.

## Process

Read the skill file at `${CLAUDE_PLUGIN_ROOT}/skills/iterate-fix/SKILL.md` and follow the protocol.

**Argument**: `$1` (optional) — `change-id/task-id`. If omitted, iterates on the most recent **REVISE**‑verdict task.

## Discipline

- **No fixes without root cause** — investigate → hypothesize → fix → verify. Patching symptoms is failure.
- **No mocks for tests that caught the bug** — if a test caught the issue, fix the code, don't soften the test.
- **One fix per commit (software)** — keeps `git log` honest.

## Outcome

- Code changes committed (software) as `fix: [{change-id}/{task-id}] {short description}` (per `_meta.json.commit_convention`).
- `progress.md` updated with an `### Iteration — {change-id}/{task-id}` block explaining root cause and fix.
- If a *different* task or change turns out to be blocking, iteration stops: the dependency is recorded as a follow-up task in the relevant `tasks.md` (or a new change folder) and noted in that change's `proposal.md`.

## Next step

Tell the user: "Iteration complete. Run `/do-it:review {change-id}/{task-id}` to re‑verify, then `/do-it:build` for the next task."

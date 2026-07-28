---
description: Apply review fixes. Root-cause only — no symptom fixes.
argument-hint: "[change-id/task-id optional]"
allowed-tools: Read, Write, Edit, Bash, Grep, Glob, Task, AskUserQuestion, TodoWrite
---

# /do-it:iterate — Apply review fixes

Run after a review returns **REVISE**, or after a task's mechanical gate goes red (tests, typecheck, lint, or the credential scan). Reads the review notes from `.do-it/progress.md` — or the failing command's real output — and fixes the cause under root‑cause discipline (lifted from superpowers `systematic-debugging`).

A feature-scope REVISE names **Blocking tasks**. Fix only those; touching the rest of the feature invalidates the parts of the review that passed.

For **REJECT** verdicts, don't use `/do-it:iterate` — the blocking tasks are already unchecked in `tasks.md` (with `<!-- last_reject_reason -->` beside them), so the next `/do-it:build` redoes them cleanly with that context. `/do-it:iterate` is specifically for the "good enough but needs these specific fixes" case.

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

Tell the user: "Iteration complete. Run `/do-it:review {change-id}` to re‑verify the feature, then `/do-it:build` for the next task." (After a red-gate fix rather than a REVISE, the re-verification is just the gates re-running green — say that instead.)

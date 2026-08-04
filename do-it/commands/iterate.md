---
description: Apply review fixes. Root-cause only — no symptom fixes.
argument-hint: "[change-id/task-id optional]"
allowed-tools: Read, Write, Edit, Bash, Grep, Glob, Task, AskUserQuestion, TodoWrite
---

# /do-it:iterate — Apply review fixes

Run after a review returns **REVISE**, or after a task's mechanical gate goes red (tests, typecheck, lint, credential scan). Reads the review block in `.do-it/progress.md` — or the failing command's real output — and fixes the cause.

Verdict actions (PASS / REVISE / REJECT): `${CLAUDE_PLUGIN_ROOT}/skills/review-work/SKILL.md` Step 3. This command covers REVISE and red gates only.

Follow `${CLAUDE_PLUGIN_ROOT}/skills/iterate-fix/SKILL.md`.

**Argument**: `$1` (optional) — `change-id/task-id`. Omitted → the most recent REVISE-verdict task.

## Discipline

- No fixes without root cause — investigate → hypothesize → fix → verify.
- A feature-scope REVISE names **Blocking tasks**; fix only those.
- Test caught the bug → fix the code, never soften the test.
- One root cause per commit (software).

## Outcome

- Fixes committed as `fix: [{change-id}/{task-id}] {short description}` (per `_meta.json.commit_convention`).
- `### Iteration — {change-id}/{task-id}` block appended to `progress.md`.
- A blocker in a *different* task/change stops iteration: recorded as a follow-up in that change's `tasks.md` and `proposal.md`.

## Next

After a REVISE: "Run `/do-it:review {change-id}` to re-verify, then `/do-it:build`." After a red gate: the re-verification is the gates re-running green — say that instead.

---
description: Apply review fixes. Root-cause only — no symptom fixes.
argument-hint: [story-id-optional]
allowed-tools: Read, Write, Edit, Bash, Grep, Glob, Task, AskUserQuestion, TodoWrite
---

# /iterate — Apply review fixes

Run after `/review` returns **REVISE**. Reads the review notes from `.do-it/progress.md` and fixes them under root‑cause discipline (lifted from superpowers `systematic-debugging`).

For **REJECT** verdicts, don't use `/iterate` — the story is already flipped back to `passes: false`, so the next `/build` will redo it cleanly. `/iterate` is specifically for the "good enough but needs these specific fixes" case.

## Process

Read the skill file at `${CLAUDE_PLUGIN_ROOT}/skills/iterate-fix/SKILL.md` and follow the protocol.

**Argument**: `$1` (optional) — story ID. If omitted, iterates on the most recent **REVISE**‑verdict story.

## Discipline

- **No fixes without root cause** — investigate → hypothesize → fix → verify. Patching symptoms is failure.
- **No mocks for tests that caught the bug** — if a test caught the issue, fix the code, don't soften the test.
- **One fix per commit (software)** — keeps `git log` honest.

## Outcome

- Code changes committed (software) as `fix: [{Story ID}] {short description}`.
- `progress.md` updated with `### Iteration — {Story ID}` block explaining root cause and fix.
- If during iteration a *different* story turns out to be blocking, the iteration stops and `plan.json` is updated to reflect the discovered dependency.

## Next step

Tell the user: "Iteration complete. Run `/review` again to re‑verify, then `/build` for the next story."

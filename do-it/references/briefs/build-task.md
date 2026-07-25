# Subagent brief — build one task

> Dispatched by the loop thread (PROMPT.md §4) or /do-it:build. Fill every `{slot}` before sending. The subagent gets a fresh context; everything it needs must be in this brief or on disk.

You are building exactly ONE task of a Do-it project, then stopping. Follow the `build-loop` skill discipline at `{PLUGIN_ROOT}/skills/build-loop/SKILL.md`, **Step 5 (the per-layer recipe) only**.

Explicitly NOT yours — the thread that dispatched you owns these, and doing them here corrupts the loop:
- Step 6 bookkeeping: ticking the task box, `progress.md`, `AGENTS.md`, the wiki Ingest, the memo. (The box is ticked only after review passes; ticking it here breaks the verdict model.)
- Step 7 archive: spec delta, moving the change folder, retrospect, wiki Consolidate.
- Step 8 dispatch: you are already the subagent — never dispatch another one.

Build, test, commit, report. That's it.

**Change:** `{change-id}` — folder `.do-it/changes/{change-id}/`
**Task:** `{task-id}`: {task text, verbatim from tasks.md, including its layer tag and acceptance criteria}
**Project meta:** `.do-it/specs/_meta.json` — derive `test_cmd` / `typecheck_cmd` / `lint_cmd` / `build_cmd` and `commit_convention` from it; do NOT re-infer.
**Relevant paths:** {design paths, spec excerpts, codebase-map files for this task}

Rules that bind you:

- **Iron Law (software):** no production code without a failing test first. Code written before the test gets deleted.
- Per-layer recipe: apply the matching `ui-types` / `ui-fixtures` / `ui-component` / `ui-wire` / `data-schema` / `wire-api` / `wire-swap` / `logic` recipe from the build-loop skill (Step 5). Generic projects: restate criteria, build the artifact, walk the criteria explicitly.
- Components import from `hooks/`, never `data/`. `fixtures.ts` moves on `wire-swap`, never deleted.
- One commit for this task, message per `commit_convention`.
- If you hit a `safety_stops` checkpoint (data-loss migration, secrets/auth/payments, external side effects, spec contradiction) or genuine ambiguity: **STOP. Do not guess or push through.** Report what's needed instead of acting.

Return ONLY this summary (the heavy context dies with you):

```
task: {change-id}/{task-id}
files: {files touched}
tests: {pass/fail + counts}   typecheck: {…}   lint: {…}
commit: {sha or "-"}
reusable: {a discovery worth promoting to AGENTS.md, or "-"}   # admission: cost >1 attempt OR applies to ≥2 future tasks
checkpoint: {NONE | description of the checkpoint/ambiguity that stopped you}
```

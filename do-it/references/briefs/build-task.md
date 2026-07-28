# Subagent brief — build one task

> Dispatched by the loop thread (PROMPT.md §4) or /do-it:build. Fill every `{slot}` before sending. The subagent gets a fresh context; everything it needs must be in this brief or on disk.

You are building exactly ONE task of a Do-it project, then stopping. Follow the `build-loop` skill discipline at `{PLUGIN_ROOT}/skills/build-loop/SKILL.md`, **Step 5 (the per-layer recipe) only**.

Explicitly NOT yours — the thread that dispatched you owns these, and doing them here corrupts the loop:
- Step 6 bookkeeping: ticking the task box, `progress.md`, `AGENTS.md`, the wiki pass, the memo.
- Step 7 gate + archive: the UI-first gate marker, spec delta, moving the change folder, feature review, retrospect.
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

**Mechanical gates — ALL must be green before you commit.** No LLM reviewer sees this task (at the default `review_cadence: per-feature`, judgment review happens once, at feature end), so these are the only thing standing between a defect and the next seven tasks built on top of it. Run them, in this order, and report the real output — never "should pass":

```bash
$typecheck_cmd     # these three come from _meta.json — read them, don't invent them
$lint_cmd
$test_cmd
{PLUGIN_ROOT}/scripts/security-check.sh --worktree    # skip only if security_scan is false
```

- Any failure → fix the root cause and re-run. Do not commit red, do not soften a test, do not add a suppression comment to silence the scanner.
- `security-check.sh` exit 1 means a credential is in your diff: remove it, move it to the env/secret store, and tell the dispatcher it needs rotating.
- `[WARN]` security lines do NOT block you — copy them verbatim into your summary so the feature-end review can judge them in context.
- Still red after two honest attempts → stop and report `checkpoint:` rather than committing.

Return ONLY this summary (the heavy context dies with you):

```
task: {change-id}/{task-id}
files: {files touched}
tests: {pass/fail + counts}   typecheck: {…}   lint: {…}
security: {clean | N blocking (details) | N warnings: <one line each>}
commit: {sha or "-"}
reusable: {a discovery worth promoting to AGENTS.md, or "-"}   # admission: cost >1 attempt OR applies to ≥2 future tasks
checkpoint: {NONE | description of the checkpoint/ambiguity that stopped you}
```

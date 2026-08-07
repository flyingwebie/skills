---
name: loop-runner
description: >
  Set up and explain Do-it's autonomous drivers — /do-it:loop (Claude Code's
  native loop, deterministic stop via scripts/loop-guard.sh) and /do-it:ralph
  (the legacy in-session Stop hook that re-feeds the iteration contract).
  Preflight, settings resolution, and stop semantics for both.
  Adapted from anthropics/claude-code's ralph-wiggum plugin over snarktank/ralph's
  prompt-as-program discipline.
version: 0.6.0
---

# Loop Runner — autonomous loop setup

Interactive commands are for steering. An autonomous loop is for **walking away**.

## Two drivers, one discipline

| | **`/do-it:loop`** (recommended) | **`/do-it:ralph`** (legacy) |
|---|---|---|
| Driver | Claude Code's native loop | bundled Stop hook (`hooks/stop-hook.sh`) |
| State | `.do-it/loop-state` (owned by `scripts/loop-guard.sh`) | `.claude/do-it-ralph.local.md` |
| Stop condition | **guard exit code** — 0 working / 10 complete / 20 stop. Deterministic, read off disk. | literal-token grep of the transcript for the COMPLETE / PAUSE promise tags |
| Ceiling + breaker | in the guard | in the hook |
| Re-fed per iteration | ~30-line prompt | the iteration contract (`scripts/PROMPT.md`) |
| Requires | the native `loop` skill | nothing beyond the plugin |

Both drive the same `build-loop` and `review-work` discipline, write the same `progress.md`, memo, and `loop.log`, and light the same status line. Optional wiki/retrospective maintenance follows effective `knowledge_maintenance`. `/do-it:status`, `scripts/loop-metrics.sh`, and manual `/do-it:retrospect` read either driver identically.

**Prefer `/do-it:loop`:** a stop condition should be a deterministic check, not a model's sense of doneness, and the smaller re-fed prompt costs far less per iteration. Fall back to `/do-it:ralph` when the native loop is unavailable. **Never run both at once** — two drivers, contradictory stop logic, one project.

Both fan out: each iteration dispatches a **band** of build subagents in one message (`${CLAUDE_PLUGIN_ROOT}/references/parallel-loop.md`).

`/do-it:loop` uses Steps 1–2 only, then hands off to the native loop. Steps 3–5 are the Ralph driver.

## Step 1 — Preflight (both drivers)

Refuse to start, naming exactly what is missing, unless:

- `.do-it/specs/_meta.json` exists and parses with required identity. `meta-config.sh validate` exit 0 (current) or 6 (valid legacy/drift) may run; other exits route to `/do-it:config`;
- there is something to iterate over — an open change, an unstarted PRD feature, or a UI project missing archived `F0-foundation`;
- (software) `branch_name` exists as a git branch, or the user approved creating it;
- no unresolved `### Decision needed` / `### Needs grill` block is open in `progress.md`.

## Step 2 — Resolve settings

Max iterations: `$1` → `_meta.json.max_iterations_default` → **20**. Refuse > 100. `0` = unlimited (warn: the breaker and blocked states become the only automatic stops).

Ask once with `AskUserQuestion` for any **absent** key and persist the answer to `_meta.json`; use present keys silently: `review_mode`, `safety_stops`, `ui_verify`, `subagent_concurrency` (band width, default 4 — above 1 requires `use_worktrees: true`).

## Step 3 — Materialize the contract (Ralph only)

Read `${CLAUDE_PLUGIN_ROOT}/skills/loop-runner/scripts/PROMPT.md` and substitute from `_meta.json` and the repo:

`{PROJECT_NAME}` · `{PROJECT_TYPE}` · `{BRANCH_NAME}` · `{CWD}` (absolute project root) · `{PLUGIN_ROOT}` (the **literal absolute path** of this plugin).

`{PLUGIN_ROOT}` matters most: the contract body is re-fed as plain text on later iterations, where `${CLAUDE_PLUGIN_ROOT}` would not resolve. Every skill, brief, and script pointer in the contract depends on that substitution.

## Step 4 — Write the state file (Ralph only)

`.claude/do-it-ralph.local.md` (create `.claude/` if absent):

```markdown
---
active: true
iteration: 1
max_iterations: <resolved>
completion_promise: "COMPLETE"
pause_promise: "PAUSE"
no_progress_limit: <_meta.json.no_progress_limit, default 3>
last_state_hash: ""
stall_count: 0
started_at: "<UTC ISO-8601>"
project: "<PROJECT_NAME>"
branch: "<BRANCH_NAME or empty>"
---

<the substituted contract>
```

This file is the **only** thing the hook reads. Keep the frontmatter keys exactly as named — `stop-hook.sh` greps `iteration:`, `max_iterations:`, `completion_promise:`, `pause_promise:`, and owns the breaker fields.

**Resuming a disarmed loop:** a fail-safe pause leaves the file with `paused: true` and the hook stays silent while it is set. On `/do-it:ralph` with an existing state file, treat it as a resume — clear `paused`, **keep `iteration` where it was**, reset `stall_count: 0`, and say you are resuming at iteration N.

## Step 5 — Brief the user, then begin

**Never print a literal promise tag in user-facing text** — not here, not in a status line, not when explaining the loop. The hook scans your last messages for that exact string; a tag printed for illustration is indistinguishable from a real stop signal and ends the loop on iteration 1. Name the tokens in prose ("the COMPLETE token").

````
Ralph loop active — iteration 1 of {MAX_ITERATIONS}, band width {N}.

It runs in THIS session. After each turn the Stop hook feeds the same contract
back and I work the next band. I stop automatically when:
  • every spec is satisfied      → the COMPLETE token
  • something needs you          → the PAUSE token (failed gate, REJECT, safety
    checkpoint, or review_mode: manual at a UI gate)
  • the iteration ceiling is hit → {MAX_ITERATIONS}

You'll see the shell running after the first iteration; F0 builds the shared
component foundation before F1. Every UI task adds a screenshot. Every task gets
a failing test first, typecheck/lint/tests, and a credential scan. Product review
runs per feature; knowledge maintenance follows the project config.

Cancel with /do-it:cancel-ralph. Watch .do-it/loop-memo.md (now),
.do-it/progress.md (history), .do-it/preview/ (screenshots). A no-progress
breaker stops the loop after {no_progress_limit} unchanged iterations.
````

Then start iteration 1 immediately. When the turn ends, the hook takes over.

## The hook, in one paragraph

On every Stop event `hooks/stop-hook.sh` exits silently if the state file is absent; stops at the ceiling; runs the no-progress breaker (repo-content hash, `stall_count`, `no_progress_limit`); scans assistant messages after the last genuine user prompt for the newest promise token (COMPLETE or PAUSE → remove the state file and exit); otherwise bumps the iteration, appends a `loop.log` line, and re-feeds the contract. Every transcript/parse failure routes to a fail-safe pause that **keeps** the state file. The script is the specification — read it there, not here.

## Stop signal contract

`build-loop` and `review-work` emit the COMPLETE token only when required F0 foundation is archived, every spec requirement is implemented, and no open changes remain; PAUSE means a human is genuinely needed. The hook does not compute either; it pattern-matches the literal tag.

**The prompt is the program.** Treat changes to `scripts/PROMPT.md` as code changes — diff them, review them, test on a low-iteration run first.

## Anti-patterns

- ❌ Hand-rolling an external runner (`doit.sh`, `claude --print`, a `while` wrapper) when the native loop is unavailable. Use `/do-it:ralph`.
- ❌ Running `/do-it:loop` and `/do-it:ralph` on one project at once.
- ❌ Hand-editing `.do-it/loop-state` or the Ralph state file's frontmatter.
- ❌ Removing the iteration ceiling, or editing the contract to drop the stop-token requirement.
- ❌ Emitting a promise token to escape the loop when the statement isn't true.

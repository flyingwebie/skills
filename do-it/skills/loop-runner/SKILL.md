---
name: loop-runner
description: >
  Set up and explain Do-it's autonomous drivers — /do-it:loop (Claude Code's
  native loop, deterministic stop via scripts/loop-guard.sh) and /do-it:ralph
  (the legacy in-session Stop hook that re-feeds the iteration contract).
  Preflight, settings resolution, and stop semantics for both.
  Adapted from anthropics/claude-code's ralph-wiggum plugin (the in-session
  Stop-hook loop) over snarktank/ralph's prompt-as-program discipline.
version: 0.4.0
---

# Loop Runner — autonomous loop setup

The interactive commands (`/do-it:build`, `/do-it:review`, `/do-it:iterate`) are great for steering. An autonomous loop is for **walking away**.

## Two drivers, one discipline

| | **`/do-it:loop`** (recommended, v0.10) | **`/do-it:ralph`** (legacy) |
|---|---|---|
| Driver | Claude Code's native loop primitive | bundled Stop hook (`hooks/stop-hook.sh`) |
| State | `.do-it/loop-state` (owned by `scripts/loop-guard.sh`) | `.claude/do-it-ralph.local.md` |
| Stop condition | **`loop-guard.sh` exit code** — 0 working / 10 complete / 20 stop. Deterministic, read off disk. | `<promise>COMPLETE</promise>` / `<promise>PAUSE</promise>` literal-token grep of the transcript |
| Ceiling + breaker | in the guard script | in the hook |
| Re-fed each iteration | ~20-line prompt pointing at the skills | the ~130-line iteration contract |
| Requires | the native `loop` skill | nothing beyond the plugin |

Both drive the **same** `build-loop` / `review-work` / `llm-wiki` discipline, write the same `progress.md`, `loop-memo.md`, and `loop.log`, and light the same status line. `/do-it:status`, `scripts/loop-metrics.sh`, and `/do-it:retrospect` read either identically.

**Prefer `/do-it:loop`.** Per [Getting started with loops](https://claude.com/blog/getting-started-with-loops), a stop condition should be a deterministic check, not a model's sense of doneness — and the smaller re-fed prompt costs far less per iteration. Fall back to `/do-it:ralph` when the native loop isn't available in the environment. **Never run both at once**: two drivers with contradictory stop logic on one project.

The rest of this skill documents the **Ralph/Stop-hook** driver. `/do-it:loop` uses Steps 1–2 below (preflight, settings) and then hands off to the native loop — it does not write a state file or materialize the contract.

## The Ralph driver (Stop hook)

It runs **inside the current Claude Code session**: a bundled Stop hook intercepts the session's exit and feeds the same iteration contract back, so the model keeps building task-by-task until it emits a stop token or hits the iteration ceiling.

This is **not** an external bash loop and **not** `claude --print`. Everything happens in-session. The loop is driven by:

- `hooks/hooks.json` + `hooks/stop-hook.sh` — the bundled Stop hook (ships with the plugin).
- `.claude/do-it-ralph.local.md` — the **state file** that activates the hook. While it exists, the loop is live; when it's removed, the session exits normally.

## What this skill does

1. Verifies the project is ready for the loop.
2. Writes `.claude/do-it-ralph.local.md` — YAML frontmatter (iteration counter, ceiling, stop tokens) followed by the substituted iteration contract as the body.
3. Hands control to the loop: the calling command begins iteration 1, and the Stop hook drives every iteration after that.

The contract template lives at this skill's `scripts/PROMPT.md`. The runner that used to live here (`scripts/doit.sh`) is **gone** — the Stop hook replaces it.

## Process

### Step 1: Preflight

Check that the project is ready. Refuse to start the loop if any of these are missing:

- `.do-it/specs/_meta.json` exists and parses (has `project_type`, `project_name`).
- There is something to iterate over: at least one open change in `.do-it/changes/` (excluding `archive/`), **or** a clean post-`grill` bootstrap state (the contract's bootstrap step will create change folders on iteration 1).
- For software projects: the `branch_name` from `_meta.json` exists as a git branch, or the user has explicitly approved creating it.
- No open PRD questions block the currently-pending work.

If any check fails, list what's missing and how to fix it. Don't proceed.

### Step 2: Resolve max iterations

Order of precedence: `$1` argument → `_meta.json.max_iterations_default` → **20**. Refuse values > 100 (sanity ceiling). `0` means unlimited (opt-in; warn the user it has no automatic stop other than a token).

### Step 3: Materialize the contract

Read `${CLAUDE_PLUGIN_ROOT}/skills/loop-runner/scripts/PROMPT.md` and substitute, reading values from `_meta.json` and the repo:

- `{PROJECT_NAME}`
- `{PROJECT_TYPE}` — `software` or `generic`
- `{BRANCH_NAME}` — for software projects
- `{CWD}` — the absolute path of the project root
- `{PLUGIN_ROOT}` — the **literal absolute path** of this plugin's root (the resolved value of `${CLAUDE_PLUGIN_ROOT}`). The contract body is re-fed as plain text on later iterations, where the env var would not resolve — every skill/brief/script pointer in the contract depends on this substitution.

### Step 4: Write the state file

Write `.claude/do-it-ralph.local.md` (create `.claude/` if absent):

```markdown
---
active: true
iteration: 1
max_iterations: <resolved>
completion_promise: "COMPLETE"
pause_promise: "PAUSE"
no_progress_limit: <from _meta.json.no_progress_limit, default 3>
last_state_hash: ""
stall_count: 0
started_at: "<UTC ISO-8601>"
project: "<PROJECT_NAME>"
branch: "<BRANCH_NAME or empty>"
---

<the substituted PROMPT.md contract>
```

This file is the **only** thing the hook reads. Frontmatter keys must stay exactly as named — `stop-hook.sh` greps for `iteration:`, `max_iterations:`, `completion_promise:`, `pause_promise:`, and owns the breaker fields (`no_progress_limit`, `last_state_hash`, `stall_count` — it appends them itself to state files from older versions).

**Resuming a disarmed loop:** a fail-safe pause leaves the state file in place with `paused: true`, and the hook stays silent while that flag is set (so it can't hijack an unrelated turn). When `/do-it:ralph` runs and a state file already exists, treat it as a resume: set `paused: false` (or drop the key), keep `iteration` where it was — do not reset the counter — reset `stall_count: 0`, and tell the user you're resuming at iteration N rather than starting fresh.

### Step 5: Brief the user, then begin

**Never print a literal `<promise>` tag in user-facing text** — not here, not in a status line, not when explaining the loop. The hook scans your last messages for that exact tag; a tag printed for illustration is indistinguishable from a real stop signal and will end the loop on iteration 1. Name the tokens in prose ("the COMPLETE token") instead.

Tell the user:

````
Ralph loop active — iteration 1 of {MAX_ITERATIONS}.

It runs in THIS session. After each turn, the Stop hook feeds the same contract
back and I work the next task. I stop automatically when:
  • every spec is satisfied      → I emit the COMPLETE token
  • something needs you          → I emit the PAUSE token (a failed gate, a
    REJECT, a safety checkpoint, or review_mode: manual at a UI gate)
  • the iteration ceiling is hit → {MAX_ITERATIONS}

Cadence: every task gets a failing test first, a full typecheck/lint/test run,
and a credential scan. Review and the docs/ pass run once per FEATURE, not per
task — that's what keeps this fast. At each UI-first gate I check the build and
then actually drive the app ({ui_verify}) before any backend work starts.

Cancel any time with /do-it:cancel-ralph (or delete .claude/do-it-ralph.local.md).
Watch progress in .do-it/progress.md (history), .do-it/loop-memo.md (what I'm
doing right now), and .do-it/loop.log (per-iteration metrics). A no-progress
breaker stops the loop if the repo doesn't change for {no_progress_limit}
consecutive iterations. Context accumulates across iterations; for very long
runs, cancel, /clear, and re-run /do-it:ralph — the memo gets me back up to
speed.
````

Then **start iteration 1 immediately** — read the on-disk context, pick the next task, build it under the `build-loop` discipline, verify its mechanical gates, and continue to the next task. When the turn ends, the hook takes over.

### Step 6: Do not hand-roll an external loop

The old external runner (`doit.sh` + `claude --print`) is removed. Don't re-introduce it, and don't shell out to `claude` from inside the session. The Stop hook is the loop.

## How the hook works (for users who want to know)

On every Stop event, `hooks/stop-hook.sh`:

1. Returns immediately (normal exit) if `.claude/do-it-ralph.local.md` is absent.
2. Stops the loop if `iteration >= max_iterations` (max > 0).
3. **No-progress breaker:** hashes the repo state (git HEAD + status; `.do-it/changes`+`specs` mtimes as a non-git fallback). Unchanged hash increments `stall_count`; at `no_progress_limit` (default 3) it stops the loop and points at the memo's "Tried & failed".
4. Reads the transcript's assistant messages **after the last genuine user prompt** (tool results don't count) and extracts the newest promise token across the last 3. (This is why user-facing text must never contain a literal tag — see Step 5.)
   - matches `completion_promise` (`COMPLETE`) → remove state file, exit; project done.
   - matches `pause_promise` (`PAUSE`) → remove state file, exit; the human acts (look at the UI, `/do-it:grill`, resolve a decision) and resumes with `/do-it:ralph`.
5. Otherwise: bump `iteration`, persist the breaker fields, append a metrics line to `.do-it/loop.log`, and emit `{"decision":"block","reason":"<contract>"}` to re-feed the contract.

Every transcript/parse failure routes to a fail-safe pause that KEEPS the state file (resume with `/do-it:ralph`).

Key properties:

- **In-session.** No separate process; the model keeps its tools and permissions. Carry knowledge forward by **writing to disk** (`progress.md`, `AGENTS.md`, `docs/`, git) — context may be compacted between iterations.
- **Builds continuously; the hook is a backstop.** The contract has the model build task after task **within the same turn** (each in a fresh `Task` subagent so context stays lean) — it does not stop after one task. The Stop hook only re-feeds the contract if a turn is cut short, and it **fails safe**: on a transient transcript/parse hiccup it keeps the state file and pauses (resume with `/do-it:ralph`) instead of deleting it and silently killing the loop.
- **Runs unattended; the human checkpoint is `/do-it:grill`.** `_meta.json` keys (read fresh each iteration, so you can change them mid-run): `review_mode` (`auto` = the loop runs the UI-first gate itself — self-check plus the `ui_verify` driver — and continues; `manual` = pause at each gate), `safety_stops` (`true` = pause before destructive/irreversible actions; `false` = stop only for grill/complete/max), `autonomy_level` (how ambiguity routes to grill), and the v0.10 cadence keys `review_cadence` / `wiki_cadence` / `ui_verify` / `security_scan`. On a pause the model writes a `### Decision needed` / `### Needs grill` block to `progress.md` and asks; you act and resume.
- **Two clean exits.** `COMPLETE` (done) and `PAUSE` (gate) are distinct, so the loop can stop *for a human* without lying that it's finished. This is an improvement over the old single-token external loop, which couldn't halt at a gate.
- **Hard ceiling.** `max_iterations` is the backstop. No `while true` unless the user explicitly sets `0`.
- **Ungame-able stop.** Literal-string promise match. The model can't pattern-match its way out.

## Optional hardening

The no-progress circuit breaker and per-iteration metrics **ship by default since v0.9.0** (see "How the hook works"); tune the breaker with `_meta.json.no_progress_limit`.

Still optional, on request:

- Archive `.do-it/progress.md` + the active change to `.do-it/archive/YYYY-MM-DD-{branch}/` when `branch_name` changes between runs — useful for branch-heavy work.

## Stop signal contract

The `build-loop` and `review-work` skills are responsible for emitting `<promise>COMPLETE</promise>` when (and only when) every requirement in `.do-it/specs/` is implemented and no open changes remain, and `<promise>PAUSE</promise>` when a human is genuinely needed — a failed gate, a REJECT, a safety checkpoint, or `review_mode: manual` at a UI gate. The hook doesn't compute either — it pattern-matches the literal tag. The loop's discipline is entirely encoded in the contract.

This means **the prompt is the program**. Treat changes to `scripts/PROMPT.md` (and the materialized state-file body) as code changes — diff them, review them, test on a low-iteration run first.

## Anti-patterns

- ❌ Re-introducing an external `doit.sh` / `claude --print` runner, or hand-rolling a `while` wrapper when the native loop is unavailable. Use `/do-it:ralph` instead.
- ❌ Running `/do-it:loop` and `/do-it:ralph` on the same project at once.
- ❌ Hand-editing `.do-it/loop-state`. The guard owns it; `/do-it:loop stop` clears it.
- ❌ Starting the loop with no `.do-it/specs/` and no open changes — it has nothing to iterate over.
- ❌ Hand-editing `.claude/do-it-ralph.local.md` frontmatter (corrupts the counter; the hook will bail).
- ❌ Removing the iteration ceiling.
- ❌ Editing the contract to drop the stop-token requirement.
- ❌ Emitting `<promise>COMPLETE</promise>` or `<promise>PAUSE</promise>` to escape the loop when the statement isn't true.

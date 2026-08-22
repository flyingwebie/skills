---
name: loop-runner
description: >
  Set up and explain Do-it's autonomous drivers — /do-it:loop (Claude Code's
  native loop, deterministic stop via scripts/loop-guard.sh) and /do-it:ralph
  (the legacy in-session Stop hook that re-feeds the iteration contract).
  Preflight, settings resolution, the stop report, and stop semantics for both.
  Adapted from anthropics/claude-code's ralph-wiggum plugin over snarktank/ralph's
  prompt-as-program discipline.
version: 0.7.0
---

# Loop Runner — autonomous loop setup

An interactive command steers. An autonomous loop lets you walk away.

Write everything this skill produces in the house voice: `${CLAUDE_PLUGIN_ROOT}/references/voice.md`.

## Two drivers, one discipline

| | **`/do-it:loop`** (recommended) | **`/do-it:ralph`** (legacy) |
|---|---|---|
| Driver | Claude Code's native loop | bundled Stop hook (`hooks/stop-hook.sh`) |
| State | `.do-it/loop-state` (owned by `scripts/loop-guard.sh`) | `.claude/do-it-ralph.local.md` |
| Stop condition | **the guard exit code** — 0 working, 10 complete, 20 stop. The guard reads the disk. | a literal-token grep of the transcript for the COMPLETE or PAUSE promise tag |
| Ceiling and breaker | in the guard | in the hook |
| Re-fed each iteration | a 30-line prompt | the iteration contract (`scripts/PROMPT.md`) |
| Needs | the native `loop` skill | nothing more than the plugin |

Both drive the same `build-loop` and `review-work` discipline. Both write the same `progress.md`, the same memo,
and the same `loop.log`. Both light the same status line. Optional wiki work and retrospective work follow the
effective `knowledge_maintenance`. `/do-it:status`, `scripts/loop-metrics.sh`, and a manual `/do-it:retrospect`
read either driver the same way.

**Prefer `/do-it:loop`.** A stop condition must be a deterministic check, not a model's sense of doneness. The
smaller re-fed prompt also costs much less each iteration. Fall back to `/do-it:ralph` when the native loop is
absent. **Never run both at once** — two drivers, two stop rules, one project.

Both fan out. Each iteration dispatches a **band** of build subagents in one message
(`${CLAUDE_PLUGIN_ROOT}/references/parallel-loop.md`).

`/do-it:loop` uses Steps 1 and 2 only, and then hands off to the native loop. Steps 3 to 5 belong to the Ralph
driver. **The Stop report below belongs to both.**

## Stop report — MANDATORY, both drivers

A loop that stops without a reason is a loop the user cannot clear. Print one of these two blocks **before any
other text**, every time the loop ends.

### Template 1 — the guard stopped the loop

Use it on guard exit 10 and on guard exit 20.

```
The guard returns exit {exit_code} ({state}).

reason={the guard's reason= line, exactly}
next={the guard's next= line, exactly}
```

### Template 2 — the loop thread stopped the loop

Use it when the guard did not decide. Four cases reach it:

- a red gate twice on one task
- a report that says REJECT
- a `checkpoint:` slot that is not `NONE`
- `review_mode: manual` at a green gate

```
The loop stopped. The guard did not stop it. The loop thread did.

reason={one sentence that names the cause}
next={the command that clears it}
```

### Rules

1. Print the block first. Do not open with a summary.
2. Copy the guard's two lines character for character. Do not shorten them. Do not put them in your own words.
3. Do not continue the work after the block.
4. With template 2, write the `### Decision needed` block or the `### Needs grill` block to
   `.do-it/progress.md` **before** you print. The guard then agrees on the next run, and the loop stays stopped
   until a human appends `### Resolved — …`.
5. Say the exit code and the `stop_class` the guard printed. Never guess either one.
6. On exit 10, print template 1 and then one short list of what shipped.

The guard prints `exit_code=` and `stop_class=` beside `reason=` and `next=`, so the block needs no arithmetic
and no memory. Read the four lines and print them.

`stop_class` values: `blocked` · `rejected` · `empty` · `ceiling` · `stalled` · `none`

## Step 1 — Preflight (both drivers)

Refuse to start, and name exactly what is missing, unless all of these are true:

- `.do-it/specs/_meta.json` exists and parses, with the required identity. `meta-config.sh validate` exit 0
  (current) or exit 6 (valid legacy drift) may run. Any other exit goes to `/do-it:config`.
- The loop has work: an open change, an unstarted PRD feature, or a UI project with no archived `F0-foundation`.
- (software) `branch_name` exists as a git branch, or the user approved a new one.
- No `### Decision needed` block and no `### Needs grill` block is open in `progress.md`.

## Step 2 — Resolve settings

Max iterations: `$1`, then `_meta.json.max_iterations_default`, then **20**. Refuse a value over 100. A `0` means
no ceiling. Warn that the breaker and the blocked states then become the only automatic stops.

Ask once with `AskUserQuestion` for any **absent** key, and write the answer to `_meta.json`. Use a key that is
already present without a word: `review_mode`, `safety_stops`, `ui_verify`, `subagent_concurrency` (the band
width, default 4; above 1 it needs `use_worktrees: true`).

## Step 3 — Materialize the contract (Ralph only)

Read `${CLAUDE_PLUGIN_ROOT}/skills/loop-runner/scripts/PROMPT.md` and substitute from `_meta.json` and the repo:

`{PROJECT_NAME}` · `{PROJECT_TYPE}` · `{BRANCH_NAME}` · `{CWD}` (the absolute project root) · `{PLUGIN_ROOT}`
(the **literal absolute path** of this plugin).

`{PLUGIN_ROOT}` matters most. A later iteration re-feeds the contract body as plain text, where
`${CLAUDE_PLUGIN_ROOT}` does not resolve. Every skill pointer, brief pointer, and script pointer in the contract
depends on that substitution.

## Step 4 — Write the state file (Ralph only)

`.claude/do-it-ralph.local.md`. Create `.claude/` when it is absent.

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

This file is the **only** thing the hook reads. Keep the frontmatter keys exactly as they are here.
`stop-hook.sh` greps `iteration:`, `max_iterations:`, `completion_promise:`, and `pause_promise:`, and it owns
the breaker fields.

**To resume a disarmed loop:** a fail-safe pause writes `paused: true` to the file. The hook stays quiet while
that key stays there. On `/do-it:ralph` with an existing state file, treat the run as a resume. Clear `paused`.
**Keep `iteration` at its current value.** Set `stall_count: 0`. Say that you resume at iteration N.

## Step 5 — Brief the user, then begin

**Never print a literal promise tag in user-facing text.** Not here, not in a status line, and not when you
explain the loop. The hook scans your last messages for that exact string. A tag you print as an example looks
the same as a real stop signal. It ends the loop on iteration 1. Name a token in prose instead. Write "the
COMPLETE token".

````
Ralph loop active — iteration 1 of {MAX_ITERATIONS}, band width {N}.

It runs in THIS session. After each turn the Stop hook feeds the same contract
back and I work the next band. I stop automatically when:
  • every spec is satisfied      → the COMPLETE token
  • something needs you          → the PAUSE token (a failed gate, a REJECT, a
    safety checkpoint, or review_mode: manual at a UI gate)
  • the iteration ceiling is hit → {MAX_ITERATIONS}

Every stop prints the reason and the next command. You never get a silent stop.

You see the shell run after the first iteration; F0 builds the shared component
foundation before F1. Every UI task adds a screenshot. Every task gets a failing
test first, then typecheck, lint, tests, and a credential scan. Product review
runs once per feature; knowledge maintenance follows the project config.

Cancel with /do-it:cancel-ralph. Watch .do-it/loop-memo.md (now),
.do-it/progress.md (history), .do-it/preview/ (screenshots). A no-progress
breaker stops the loop after {no_progress_limit} unchanged iterations.
````

Then start iteration 1 at once. The hook takes over when the turn ends.

## The hook, in one paragraph

On every Stop event `hooks/stop-hook.sh` does this. It exits quietly when the state file is absent. It stops at
the ceiling. It runs the no-progress breaker (a repo-content hash, `stall_count`, `no_progress_limit`). It scans
the assistant messages after the last real user prompt for the newest promise token. On COMPLETE or on PAUSE it
removes the state file and exits. If none of that applies, it bumps the iteration, appends a `loop.log` line,
and re-feeds the contract. A transcript failure or a parse failure goes to a fail-safe pause that **keeps** the
state file. Each path prints a stop report. The script is the specification — read it there, not here.

## Stop signal contract

`build-loop` and `review-work` emit the COMPLETE token under three conditions only. Do-it archived the required
F0 foundation. The code implements every spec requirement. No change is open. PAUSE means a human is genuinely
needed. The hook computes neither one. It matches the literal tag.

**The prompt is the program.** Treat a change to `scripts/PROMPT.md` as a code change. Diff it, review it, and
test it on a low-iteration run first.

## Anti-patterns

- ❌ A stop with no reason line. Both templates above are mandatory.
- ❌ A reason line in your own words. Copy the guard's line exactly.
- ❌ A hand-rolled external runner (`doit.sh`, `claude --print`, a `while` wrapper) when the native loop is
  absent. Use `/do-it:ralph`.
- ❌ `/do-it:loop` and `/do-it:ralph` on one project at once.
- ❌ A hand-edit of `.do-it/loop-state` or of the Ralph state file frontmatter.
- ❌ A run with no iteration ceiling, or a contract edited to drop the stop-token rule.
- ❌ A promise token emitted to escape the loop when the statement is not true.

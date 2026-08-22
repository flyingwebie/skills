---
description: Run Do-it autonomously until the MVP is done. Native loop, deterministic stop condition, parallel subagent bands.
argument-hint: "[max-iterations | interval e.g. 10m | stop]"
allowed-tools: Read, Write, Edit, Bash, Grep, Glob, Task, Skill, AskUserQuestion, TodoWrite
---

# /do-it:loop — autonomous build

It builds band after band, and feature after feature, until every PRD feature ships. It stops earlier only when
something genuinely needs you. This is the **recommended** driver.

- **The stop is deterministic, not a judgment.** `scripts/loop-guard.sh` reads the real state off the disk and
  returns an exit code. The loop obeys it. A model that "feels done" is not a stop condition.
- **Every stop says why.** The guard prints `exit_code`, `stop_class`, `reason`, and `next`. The loop prints
  them to you before it ends. You never get a silent stop.
- **The checks are scripts, not memories.** The guard, `security-check.sh`, and the per-task gates all run as
  scripts.
- **It is parallel by default.** Each iteration dispatches a *band* of build subagents in one message
  (`references/parallel-loop.md`).
- **Foundation first.** F0 puts the shell on screen in iteration 1, and it finishes the shared primitives
  before F1.

## Arguments

| `$1` | Meaning |
|---|---|
| *(none)* | Self-paced. It runs as fast as the work allows. Use this to build. |
| an integer, e.g. `40` | Self-paced, with an iteration ceiling of 40 (default 20). A band counts as one iteration, so the ceiling goes further under fan-out. Do not raise it by reflex. |
| an interval, e.g. `10m` | Only to *wait* for something external (CI, a review, a deploy). To build, it only adds idle time. |
| `stop` | End the run: clear `.do-it/loop-state`, tear down the preview, cancel the loop. |

## Process

### Step 0 — the `stop` short-circuit

When `$1` is `stop` or `cancel`, do these four things and then exit. Nothing below runs.

1. Run `${CLAUDE_PLUGIN_ROOT}/scripts/loop-guard.sh stop`.
2. Tear down the warm preview with `/do-it:preview stop` · the dev server · the simulator · `.do-it/preview.json`.
3. End the active loop with `ScheduleWakeup` and `stop: true`, when one runs.
4. Confirm in one line.

### Step 1 — Preflight

Follow `${CLAUDE_PLUGIN_ROOT}/skills/loop-runner/SKILL.md` Step 1. Refuse to start, and name exactly what is
missing, when any of these is true:

- `_meta.json` is absent, or invalid, or it lacks the required identity or base branch. Run
  `meta-config.sh validate`. Exit 6 is valid legacy drift and may proceed. Any other non-zero exit goes to
  `/do-it:config`.
- The loop has no work · no open change · no unstarted PRD feature · no required F0 foundation work.
- (software) The base branch does not exist, and the user did not approve a new one.
- A `### Decision needed` block or a `### Needs grill` block is open in `progress.md`.

Then confirm the ground truth. Do not infer it.

```bash
${CLAUDE_PLUGIN_ROOT}/scripts/loop-guard.sh status --root .
```

Exit 20 means do not start. Print the stop report — template 1 in
`${CLAUDE_PLUGIN_ROOT}/skills/loop-runner/SKILL.md` § Stop report.

### Step 2 — Resolve the settings (ask when missing, then persist to `_meta.json`)

When a key is **absent**, ask once with `AskUserQuestion`. Write the answer back. When a key is present, use it
and say nothing. Never ask the user about a key they have never heard of.

- `review_mode` — at the UI gate: check and continue (`auto`), or pause for your eyes (`manual`).
- `safety_stops` — pause before a destructive or irreversible action (`true` recommended).
- `ui_verify` — only when the project has a UI **and** `platforms` does not resolve to one driver.
- `subagent_concurrency` — the band width (default 4). Above 1 it needs `use_worktrees: true`. Enable it and say
  so once, or fall back to a band of 1.

### Step 3 — Arm the guard

```bash
${CLAUDE_PLUGIN_ROOT}/scripts/loop-guard.sh start --max <resolved-max> --root .
```

Resolve `<max>` from `$1` when it is a bare integer, then from `_meta.json.max_iterations_default`, then **20**.
Refuse a value over 100. A `0` means no ceiling. Warn that the no-progress breaker and the blocked states then
become the only automatic stops.

### Step 4 — Hand the work to the native loop

Invoke the **`loop`** skill with the prompt below. Substitute `{PLUGIN_ROOT}` with this plugin's **resolved
absolute path** — a re-fed prompt cannot expand `${CLAUDE_PLUGIN_ROOT}`. Pass no interval unless `$1` was one.

````text
Do-it autonomous iteration. The disk is the source of truth. Context may compact
between iterations, so carry nothing forward in memory.

1. Read `.do-it/loop-memo.md` first when it exists. It digests what earlier
   iterations did, tried, and ruled out.

2. Run the guard and obey its exit code. The guard decides, not you:

       {PLUGIN_ROOT}/scripts/loop-guard.sh check --root .

   • exit 10 (state=complete) → print the STOP REPORT below, then one short list
     of what shipped, then STOP the loop. Do not keep looping "to be sure".
   • exit 20 (state=stop)     → print the STOP REPORT below, then STOP the loop.
     A human decides what happens next.
   • exit 0  (state=working)  → do one BAND of work, below. A band is 1 task, or
     N tasks in parallel.

   THE STOP REPORT IS MANDATORY. Print it before any other text, in this shape,
   with the guard's own lines copied character for character:

       The guard returns exit {exit_code} ({state}).

       reason={the guard's reason= line}
       next={the guard's next= line}

   The guard prints exit_code=, stop_class=, reason= and next= on its own. Read
   them. Never paraphrase them, never summarize them, and never guess a code.

3. The unit of work is whatever the guard's `next=` line names:
   • `/do-it:build` → follow `{PLUGIN_ROOT}/skills/build-loop/SKILL.md`.
     Select the band (Step 3) and dispatch one subagent per task with ALL Task
     calls IN ONE MESSAGE so they run in parallel — separate messages serialize
     them. Band width = `_meta.json.subagent_concurrency` (default 4, max 5);
     above 1 it needs `use_worktrees: true`. Rules and barriers:
     `{PLUGIN_ROOT}/references/parallel-loop.md`.
     Await the whole band, then apply every report before you start the next one.
     The mechanical gates (typecheck, lint, tests, `scripts/security-check.sh`)
     must be green before you check any box. Run the UI gate when it fires
     (`{PLUGIN_ROOT}/references/ui-verification.md`).
     Stop after `tasks_per_turn` tasks (default 5) for context hygiene.
   • `/do-it:review <change-id>` → follow `{PLUGIN_ROOT}/skills/review-work/SKILL.md`:
     two subagents in parallel over the whole feature. Apply the verdict. On PASS,
     merge the delta and archive. Run the wiki pass and the retrospective in one
     message only when the effective `knowledge_maintenance` enables them.
   • anything else → do that.

4. Keep the preview warm. F0 `ui-shell` starts it. Every `ui-foundation`,
   `ui-component` and `ui-wire` task screenshots against it. Never boot a second
   one. Never tear it down between tasks.

5. Apply every report in the band, then update `.do-it/loop-memo.md` once
   (`{PLUGIN_ROOT}/references/loop-memo-template.md`). Refresh it again before a
   turn end and before a PAUSE.

6. When YOU stop the loop and the guard did not — a red gate twice on one task, a
   report that says REJECT, a `checkpoint:` slot that is not NONE, or
   `review_mode: manual` at a green gate — first write the `### Decision needed`
   block or the `### Needs grill` block to `.do-it/progress.md` in plain
   sentences, and then print:

       The loop stopped. The guard did not stop it. The loop thread did.

       reason={one sentence that names the cause}
       next={the command that clears it}

   The guard keeps the loop stopped until a human appends '### Resolved — …'.

Write every artifact in the house voice: `{PLUGIN_ROOT}/references/voice.md`.
Never soften a test, never bypass a gate, never commit a credential, and never
claim a completion the guard did not report.
````

### Step 5 — Brief the user, then begin

```
Do-it loop active — ceiling {MAX}, self-paced, band width {N}.

Each iteration: the guard reads the project state, then I build a band of tasks in
parallel (or I review, or I pass a UI gate). I stop automatically when:
  • F0 (when required) and every PRD feature shipped       → complete
  • a REJECT, an open decision, or a stall breaker trips    → stop
  • the iteration ceiling is hit                            → {MAX}

Every stop prints the guard's exit code, the reason, and the command that clears
it. You never get a silent stop.

You see the shell run after the first iteration; F0 establishes the shared
components before F1. Every UI task adds a screenshot. Every task still gets a
failing test first, then typecheck, lint, tests, and a credential scan. Product
review runs once per feature; knowledge maintenance follows the config.

Stop any time with /do-it:loop stop. Watch .do-it/loop-memo.md (what I do now),
.do-it/progress.md (history), .do-it/preview/ (screenshots).
```

Then run iteration 1 at once.

## When the native loop is absent

Do not hand-roll a substitute. No `while` wrapper, and no shell out to `claude`. Say so once and offer the
alternative:

> This Claude Code does not expose the native loop. `/do-it:ralph` does the same job with the plugin's bundled
> Stop hook — do you want me to start that instead?

## Which driver

| | `/do-it:loop` (recommended) | `/do-it:ralph` (legacy) |
|---|---|---|
| Driver | Claude Code's native loop | bundled Stop hook + `.claude/do-it-ralph.local.md` |
| Stop condition | a `loop-guard.sh` exit code — deterministic | a `<promise>` literal-token grep |
| Stop report | template 1, from the guard's own lines | template 1 or 2, from the hook's output |
| Re-fed each iteration | a 30-line prompt | the iteration contract |
| Breaker and ceiling | in the guard script | in the hook |

Both drive the same product build discipline and the same review discipline. Both write the same `progress.md`,
the same memo, and the same `loop.log`. Optional knowledge work follows the config. Do not run both at once.

## Longer horizons

- **Always on:** the loop dies with your machine. For work that must outlive it, use a scheduled cloud run
  (`/schedule`).
- **Unattended:** set the session's permission mode before you walk away, and keep `safety_stops: true`.
- **Very long runs:** stop, `/clear`, and run again. The memo restores the position in one read.

## Anti-patterns

- ❌ A stop with no reason line. The stop report is mandatory.
- ❌ A reason line in your own words. Copy the guard's line exactly.
- ❌ An interval used to build. An interval is for a wait on an external system.
- ❌ A band dispatched across several messages. One message, N `Task` calls.
- ❌ Fan-out without worktrees — one tree, two committers, a corrupt index.
- ❌ A claim of completion without the guard's word for it.
- ❌ A re-run straight after `state=stop`, with the cause still there.
- ❌ `/do-it:loop` and `/do-it:ralph` on one project at once.

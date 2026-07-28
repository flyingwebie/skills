---
description: Run Do-it autonomously until the MVP is done. Uses Claude Code's native loop with a deterministic stop condition.
argument-hint: "[max-iterations | interval e.g. 10m | stop]"
allowed-tools: Read, Write, Edit, Bash, Grep, Glob, Task, Skill, AskUserQuestion, TodoWrite
---

# /do-it:loop — autonomous build, on the native loop

Builds the project task after task, feature after feature, until every PRD feature has shipped — or until something genuinely needs you.

This is the **recommended** autonomous driver. It runs on Claude Code's own loop primitive rather than the plugin's bundled Stop hook, following the guidance in [Getting started with loops](https://claude.com/blog/getting-started-with-loops):

- **Deterministic stop criteria, not model judgment.** `scripts/loop-guard.sh` reads the project's real state off disk and returns an exit code. The loop obeys the exit code. A model that "feels done" is not a stop condition.
- **Verification is encoded, not recalled.** The guard, `security-check.sh`, and the per-task mechanical gates are scripts. The model runs them; it doesn't reproduce their judgment from memory.
- **Start simple.** The re-fed prompt is ~20 lines pointing at the guard and the `build-loop` skill — not a 130-line contract re-read every iteration.
- **Clear boundaries.** A max-iteration ceiling, a no-progress breaker, and explicit blocked states, all owned by the guard.

`/do-it:ralph` still works and is unchanged — see "Which driver" below.

## Arguments

| `$1` | Meaning |
|---|---|
| *(none)* | **Self-paced.** The loop decides when to continue; it runs as fast as the work allows. This is what you want for building. |
| a bare integer, e.g. `40` | Self-paced, with the iteration ceiling set to 40 (default 20, from `_meta.json.max_iterations_default`). |
| an interval, e.g. `10m`, `30s`, `1h` | **Interval mode.** Only useful when the loop is *waiting* on something outside itself — CI, a review, a deploy. Don't use it for building: it just adds idle time between tasks. |
| `stop` | End the run now: clears `.do-it/loop-state` and cancels the loop. |

## Process

### Step 0: `stop` short-circuit

If `$1` is `stop` or `cancel`: run `${CLAUDE_PLUGIN_ROOT}/scripts/loop-guard.sh stop`, end the active loop (`ScheduleWakeup` with `stop: true` if a dynamic loop is running), confirm in one line, and exit. Nothing below runs.

### Step 1: Preflight

Follow the preflight in `${CLAUDE_PLUGIN_ROOT}/skills/loop-runner/SKILL.md` Step 1. Refuse to start and say exactly what's missing if:

- `.do-it/specs/_meta.json` doesn't exist or doesn't parse (needs `project_type`, `project_name`),
- there's nothing to iterate over — no open change **and** no PRD feature without a change folder,
- (software) the base branch doesn't exist and the user hasn't approved creating it,
- an open `### Decision needed` / `### Needs grill` block is unresolved in `progress.md`.

Then confirm the ground truth by running the guard once — don't infer it:

```bash
${CLAUDE_PLUGIN_ROOT}/scripts/loop-guard.sh status --root .
```

Exit 20 means don't start. Report `reason=` and `next=` verbatim.

### Step 2: Resolve settings (ask-if-missing, persist to `_meta.json`)

Same keys and same rule as `/do-it:ralph` Step 2 — if a key is **absent**, ask once with `AskUserQuestion` and write the answer back to `_meta.json`; if present, use it silently. Never interrogate the user about keys they've never heard of; everything unlisted takes its documented default.

- `review_mode` — at the UI-first gate, verify and continue (`auto`), or pause for your eyes (`manual`).
- `safety_stops` — pause before destructive/irreversible actions (`true` recommended).
- `ui_verify` — only when the project has UI **and** `platforms` doesn't resolve to a single driver.

### Step 3: Arm the guard

```bash
${CLAUDE_PLUGIN_ROOT}/scripts/loop-guard.sh start --max <resolved-max> --root .
```

Resolve `<max>` from `$1` if it's a bare integer, else `_meta.json.max_iterations_default`, else **20**. Refuse values over 100. `0` means no ceiling — warn that the no-progress breaker and the blocked states become the only automatic stops.

### Step 4: Hand the work to the native loop

Invoke the **`loop`** skill with the iteration prompt below, substituting `{PLUGIN_ROOT}` with the **resolved absolute path** of this plugin (skills and scripts referenced inside a re-fed prompt cannot expand `${CLAUDE_PLUGIN_ROOT}`). Pass no interval unless `$1` was one.

````text
Do-it autonomous iteration. Disk is the source of truth — context may be compacted
between iterations, so carry nothing forward in memory.

1. Read `.do-it/loop-memo.md` first if it exists. It is the digest of what earlier
   iterations did, tried, and ruled out.

2. Run the guard and obey its exit code — it decides, not you:

       {PLUGIN_ROOT}/scripts/loop-guard.sh check --root .

   • exit 10 (state=complete) → report the summary and STOP the loop. Say what
     shipped. Do not keep looping "to be sure".
   • exit 20 (state=stop)     → report `reason=` and `next=` verbatim and STOP the
     loop. Blocked, stalled, or at the ceiling — a human decides what happens next.
   • exit 0  (state=working)  → do exactly one unit of work, below.

3. The unit of work is whatever the guard's `next=` line names:
   • `/do-it:build`  → follow `{PLUGIN_ROOT}/skills/build-loop/SKILL.md`. Build tasks
     back-to-back in this turn — the mechanical gates (typecheck, lint, tests,
     `scripts/security-check.sh`) must be green before any box is checked. Run the
     UI-first gate when it fires (`{PLUGIN_ROOT}/references/ui-verification.md`).
     Stop after `tasks_per_turn` tasks (`_meta.json`, default 5) for context hygiene.
   • `/do-it:review <change-id>` → follow `{PLUGIN_ROOT}/skills/review-work/SKILL.md`:
     two subagents in parallel over the whole feature. Apply the verdict. On PASS,
     archive and run the wiki pass + retrospective.
   • anything else → do that.

4. Update `.do-it/loop-memo.md` before the turn ends
   (`{PLUGIN_ROOT}/references/loop-memo-template.md`, rolling overwrite, ≤80 lines).
   A turn that ends without a current memo is incomplete.

Never soften a test, bypass a gate, commit a credential, or claim completion the
guard did not report. If you are genuinely blocked, write a `### Decision needed`
or `### Needs grill` block to `.do-it/progress.md` and stop the loop — the guard
will keep it stopped until a human clears it.
````

### Step 5: Brief the user, then begin

```
Do-it loop active — ceiling {MAX}, self-paced.

Each iteration: the guard reads project state, then I build (or review, or pass a
UI gate). I stop automatically when:
  • every PRD feature has shipped and no changes are open   → complete
  • a REJECT, an open decision, or a stall breaker trips     → stop, with the reason
  • the iteration ceiling is hit                             → {MAX}

Every task still gets a failing test first, typecheck/lint/tests, and a credential
scan. Review and docs run once per feature.

Stop any time with /do-it:loop stop. Watch .do-it/loop-memo.md (what I'm doing now),
.do-it/progress.md (history), .do-it/loop.log (per-iteration metrics).
```

Then run iteration 1 immediately.

## If the native loop isn't available

Some environments don't have the `loop` skill. Don't hand-roll a substitute — no `while` wrappers, no shelling out to `claude`. Say so once and offer the alternative:

> This Claude Code doesn't expose the native loop. `/do-it:ralph` does the same job with the plugin's bundled Stop hook — want me to start that instead?

## Which driver

| | `/do-it:loop` (recommended) | `/do-it:ralph` (legacy) |
|---|---|---|
| Driver | Claude Code's native loop | bundled Stop hook + `.claude/do-it-ralph.local.md` |
| Stop condition | `loop-guard.sh` exit code — deterministic | `<promise>` literal-token grep of the transcript |
| Re-fed each iteration | ~20-line prompt | ~130-line contract |
| Breaker / ceiling | in the guard script | in the hook |
| Needs the native loop | yes | no |

Both drive the same `build-loop` / `review-work` / `llm-wiki` discipline and write the same `progress.md`, memo, and `loop.log`, so `/do-it:status` and `/do-it:retrospect` read either identically. Don't run both at once.

## Longer horizons

- **Always-on:** the loop runs on your machine and dies with it. For work that should continue when your laptop is shut, move it to a scheduled cloud run (`/schedule`) — good for overnight builds and for polling something external.
- **Unattended:** an autonomous run that keeps stopping on permission prompts isn't autonomous. Set the session's permission mode before walking away, and keep `safety_stops: true` so genuinely destructive actions still pause.
- **Very long runs:** context accumulates. Stop, `/clear`, and `/do-it:loop` again — the memo restores position in one read.

## Anti-patterns

- ❌ Using an interval to build. Intervals are for waiting on external systems; between tasks they only add idle time.
- ❌ Deciding you're done without the guard saying so. `state=complete` is the only completion signal.
- ❌ Re-running the loop straight after a `state=stop` without fixing the cause. It will stop again for the same reason, having spent an iteration to tell you so.
- ❌ Running `/do-it:loop` and `/do-it:ralph` at the same time. Two drivers, one project, contradictory stop logic.
- ❌ Setting the ceiling to `0` on a project you haven't watched loop before.
- ❌ Editing `.do-it/loop-state` by hand. The guard owns it; `/do-it:loop stop` clears it.

---
description: Run Do-it autonomously until the MVP is done. Native loop, deterministic stop condition, parallel subagent bands.
argument-hint: "[max-iterations | interval e.g. 10m | stop]"
allowed-tools: Read, Write, Edit, Bash, Grep, Glob, Task, Skill, AskUserQuestion, TodoWrite
---

# /do-it:loop — autonomous build

Builds band after band, feature after feature, until every PRD feature has shipped — or until something genuinely needs you. This is the **recommended** driver.

- **Deterministic stop, not model judgment.** `scripts/loop-guard.sh` reads real state off disk and returns an exit code. The loop obeys it. A model that "feels done" is not a stop condition.
- **Verification is encoded.** The guard, `security-check.sh`, and the per-task gates are scripts the model runs, not judgments it recalls.
- **Parallel by default.** Each iteration dispatches a *band* of build subagents in one message (`references/parallel-loop.md`).
- **Foundation first.** F0 puts the shell on screen in iteration 1 and finishes shared primitives before F1.

## Arguments

| `$1` | Meaning |
|---|---|
| *(none)* | Self-paced. Runs as fast as the work allows. This is what you want for building. |
| integer, e.g. `40` | Self-paced, iteration ceiling 40 (default 20). A band counts as one iteration, so the ceiling goes further under fan-out — don't raise it reflexively. |
| interval, e.g. `10m` | Only for *waiting* on something external (CI, review, deploy). For building it just adds idle time. |
| `stop` | End the run: clear `.do-it/loop-state`, tear down the preview, cancel the loop. |

## Process

### Step 0 — `stop` short-circuit

`$1` is `stop`/`cancel` → run `${CLAUDE_PLUGIN_ROOT}/scripts/loop-guard.sh stop`, tear down the warm preview (`/do-it:preview stop` — dev server, simulator, `.do-it/preview.json`), end the active loop (`ScheduleWakeup` with `stop: true` if one is running), confirm in one line, exit. Nothing below runs.

### Step 1 — Preflight

Follow `${CLAUDE_PLUGIN_ROOT}/skills/loop-runner/SKILL.md` Step 1. Refuse to start, naming exactly what is missing, if:

- `_meta.json` is absent, invalid, or missing required identity/base branch. Run `meta-config.sh validate`; exit 6 is valid legacy drift and may proceed, other nonzero exits route to `/do-it:config`;
- there is nothing to iterate over — no open change, no unstarted PRD feature, and no required F0 foundation work;
- (software) the base branch does not exist and the user has not approved creating it;
- an unresolved `### Decision needed` / `### Needs grill` block is open in `progress.md`.

Then confirm ground truth — don't infer it:

```bash
${CLAUDE_PLUGIN_ROOT}/scripts/loop-guard.sh status --root .
```

Exit 20 → do not start. Report `reason=` and `next=` verbatim.

### Step 2 — Resolve settings (ask-if-missing, persist to `_meta.json`)

If a key is **absent**, ask once with `AskUserQuestion` and write the answer back. If present, use it silently. Never interrogate the user about keys they have never heard of.

- `review_mode` — at the UI gate: verify and continue (`auto`), or pause for your eyes (`manual`).
- `safety_stops` — pause before destructive/irreversible actions (`true` recommended).
- `ui_verify` — only when the project has UI **and** `platforms` doesn't resolve to a single driver.
- `subagent_concurrency` — band width (default 4). Above 1 it requires `use_worktrees: true`; enable it and say so once, or fall back to a band of 1.

### Step 3 — Arm the guard

```bash
${CLAUDE_PLUGIN_ROOT}/scripts/loop-guard.sh start --max <resolved-max> --root .
```

Resolve `<max>` from `$1` if a bare integer, else `_meta.json.max_iterations_default`, else **20**. Refuse values over 100. `0` = no ceiling — warn that the no-progress breaker and blocked states become the only automatic stops.

### Step 4 — Hand the work to the native loop

Invoke the **`loop`** skill with the prompt below, substituting `{PLUGIN_ROOT}` with this plugin's **resolved absolute path** — a re-fed prompt cannot expand `${CLAUDE_PLUGIN_ROOT}`. Pass no interval unless `$1` was one.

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
   • exit 0  (state=working)  → do one BAND of work, below. A band is 1 task or N
     tasks in parallel.

3. The unit of work is whatever the guard's `next=` line names:
   • `/do-it:build` → follow `{PLUGIN_ROOT}/skills/build-loop/SKILL.md`.
     Select the band (Step 3) and dispatch one subagent per task with ALL Task
     calls IN ONE MESSAGE so they run in parallel — separate messages serialize
     them. Band width = `_meta.json.subagent_concurrency` (default 4, max 5);
     above 1 requires `use_worktrees: true`. Rules and barriers:
     `{PLUGIN_ROOT}/references/parallel-loop.md`.
     Await the whole band, then apply every report before starting the next one.
     The mechanical gates (typecheck, lint, tests, `scripts/security-check.sh`)
     must be green before any box is checked. Run the UI gate when it fires
     (`{PLUGIN_ROOT}/references/ui-verification.md`).
     Stop after `tasks_per_turn` tasks (default 5) for context hygiene.
   • `/do-it:review <change-id>` → follow `{PLUGIN_ROOT}/skills/review-work/SKILL.md`:
     two subagents in parallel over the whole feature. Apply the verdict. On PASS,
     merge the delta and archive; run wiki + retrospective in one message only
     when effective `knowledge_maintenance` enables them.
   • anything else → do that.

4. Keep the preview warm. F0 `ui-shell` starts it; every `ui-foundation`,
   `ui-component` and `ui-wire` task screenshots against it. Never boot a second
   one; never tear it down between tasks.

5. Apply every report in the band, then update `.do-it/loop-memo.md` once
   (`{PLUGIN_ROOT}/references/loop-memo-template.md`). Also refresh before a turn
   end or PAUSE.

Write artifacts in the house voice: `{PLUGIN_ROOT}/references/voice.md`. Never soften
a test, bypass a gate, commit a credential, or claim completion the guard did not
report. If genuinely blocked, write a `### Decision needed` or `### Needs grill`
block (plain English, never compressed) to `.do-it/progress.md` and stop the loop —
the guard keeps it stopped until a human appends `### Resolved — …`.
````

### Step 5 — Brief the user, then begin

```
Do-it loop active — ceiling {MAX}, self-paced, band width {N}.

Each iteration: the guard reads project state, then I build a band of tasks in
parallel (or review, or pass a UI gate). I stop automatically when:
  • F0 (when required) and every PRD feature shipped       → complete
  • a REJECT, an open decision, or a stall breaker trips     → stop, with the reason
  • the iteration ceiling is hit                             → {MAX}

You'll see the shell running after the first iteration; F0 establishes shared
components before F1. Every UI task adds a screenshot. Every task still gets a
failing test first, typecheck/lint/tests, and a credential scan. Product review
runs per feature; knowledge maintenance follows config.

Stop any time with /do-it:loop stop. Watch .do-it/loop-memo.md (what I'm doing now),
.do-it/progress.md (history), .do-it/preview/ (screenshots).
```

Then run iteration 1 immediately.

## If the native loop isn't available

Don't hand-roll a substitute — no `while` wrappers, no shelling out to `claude`. Say so once and offer the alternative:

> This Claude Code doesn't expose the native loop. `/do-it:ralph` does the same job with the plugin's bundled Stop hook — want me to start that instead?

## Which driver

| | `/do-it:loop` (recommended) | `/do-it:ralph` (legacy) |
|---|---|---|
| Driver | Claude Code's native loop | bundled Stop hook + `.claude/do-it-ralph.local.md` |
| Stop condition | `loop-guard.sh` exit code — deterministic | `<promise>` literal-token grep |
| Re-fed each iteration | ~30-line prompt | the iteration contract |
| Breaker / ceiling | in the guard script | in the hook |

Both drive the same product build/review discipline and write the same `progress.md`, memo, and `loop.log`. Optional knowledge work follows config. Don't run both at once.

## Longer horizons

- **Always-on:** the loop dies with your machine. For work that should outlive it, use a scheduled cloud run (`/schedule`).
- **Unattended:** set the session's permission mode before walking away, and keep `safety_stops: true`.
- **Very long runs:** stop, `/clear`, and re-run — the memo restores position in one read.

## Anti-patterns

- ❌ Using an interval to build. Intervals are for waiting on external systems.
- ❌ Dispatching a band across several messages. One message, N `Task` calls.
- ❌ Fanning out without worktrees — one tree, two committers, corrupted index.
- ❌ Deciding you're done without the guard saying so.
- ❌ Re-running straight after `state=stop` without fixing the cause.
- ❌ Running `/do-it:loop` and `/do-it:ralph` on one project at once.

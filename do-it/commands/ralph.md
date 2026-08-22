---
description: Start the Stop-hook autonomous loop (legacy driver — prefer /do-it:loop). Builds band by band until done, a gate, or max iterations.
argument-hint: [max-iterations-default-20]
allowed-tools: Read, Write, Edit, Bash, Task, AskUserQuestion
---

# /do-it:ralph — the autonomous loop on the Stop hook

> **Prefer `/do-it:loop`.** It uses Claude Code's native loop. Its stop condition is deterministic: a
> `scripts/loop-guard.sh` exit code, not a token the model chooses to emit. It also re-feeds a much smaller
> prompt.
>
> `/do-it:ralph` has full support. Use it when the native loop is absent here, or when you want the Stop-hook
> behaviour. **Never run both on one project.**
>
> When the `loop` skill exists in this environment, say once: *"`/do-it:loop` is the recommended driver here —
> do you want that instead?"* If they say no, or if it is absent, continue and do not ask again.

It runs **inside this session only**. No external terminal, no `bash doit.sh`, and no `claude --print`. The
bundled Stop hook (`hooks/stop-hook.sh`) catches the session exit. It feeds the same iteration contract back, so
you keep building until you finish the work.

Run this once. Then keep working. The hook keeps the loop going.

## Process

`${CLAUDE_PLUGIN_ROOT}/skills/loop-runner/SKILL.md` owns the preflight, the settings, the contract substitution,
the state-file format, and the **stop report**. In short:

1. **Preflight** (skill Step 1). Refuse to start when anything is missing, and say exactly what.
2. **Resolve the settings** (skill Step 2). Ask once with `AskUserQuestion` for each **absent** key. Write it to
   `_meta.json` with a structured edit that keeps every existing key.
   - `review_mode` — at the UI gate: check and continue (`auto`), or pause for your eyes (`manual`).
   - `safety_stops` — pause before a destructive or irreversible action (`true` recommended).
   - `ui_verify` — only when the project has a UI **and** `platforms` does not resolve to one driver.
   - `subagent_concurrency` — the band width (default 4). Above 1 it needs `use_worktrees: true`.
   - `review_cadence` — ask **only when the user raised speed or cost**. Otherwise take the default in silence.

   Do not ask the user about a key they have never heard of. Any key not listed here takes its default.
3. **Resolve the max iterations** — `$1`, then `_meta.json.max_iterations_default`, then 20. Refuse over 100.
4. **Materialize the contract** (skill Step 3) from `scripts/PROMPT.md`. Substitute `{PROJECT_NAME}`,
   `{PROJECT_TYPE}`, `{BRANCH_NAME}`, `{CWD}`, and `{PLUGIN_ROOT}`. `{PLUGIN_ROOT}` takes the literal absolute
   path, because an environment variable does not resolve in re-fed text. Do **not** substitute the cadence keys
   or the autonomy keys. The contract reads those from `_meta.json` each iteration, so you can change the
   cadence in mid-run.
5. **Write the state file** to `.claude/do-it-ralph.local.md` (skill Step 4). It activates the hook, and the
   hook reads no other file. An existing state file means **resume**: clear `paused`, set `stall_count` to 0,
   and leave `iteration` alone.
6. **Begin iteration 1** at once. The hook takes over when your turn ends.

`$1` (optional) — the max iterations. Never unbounded unless the user sets it to `0`.

## What the hook does at each stop event

1. The state file is absent → a normal exit. The loop is over.
2. `iteration >= max_iterations` (with max over 0) → stop, and remove the state file.
3. The no-progress breaker: the repo-state hash did not change for `no_progress_limit` firings (default 3) →
   stop, and point at the memo.
4. Scan the assistant messages after the last user prompt, and take the **newest** promise token. COMPLETE
   (every spec satisfied) or PAUSE (a gate or a checkpoint) → stop, and remove the state file.
5. None of the above → bump `iteration`, block the stop, and feed the contract back.

**Every one of paths 2 to 4 prints a stop report:** a headline, a `reason=` line, and a `next=` line. That is
the shape `scripts/loop-guard.sh` gives the native driver. Print the matching block yourself whenever you emit
a token. See `skills/loop-runner/SKILL.md` § Stop report and `scripts/PROMPT.md` § Stop report.

**Never print a promise tag as an example.** Not in what you say to the user, and not in a file you write for
them. The hook cannot tell an example from a real signal. One printed tag ends the loop on iteration 1. Always name
them in prose: "the COMPLETE token" and "the PAUSE token".

The only memory across iterations sits **on the disk**. Read `.do-it/loop-memo.md` first, then `_meta.json`, the
open changes, the relevant spec domain, `AGENTS.md`, and the tail of `progress.md`. Context may compact between
iterations, so write down what must survive.

## How far it runs on its own

Each iteration dispatches a **band** of build subagents in one message
(`${CLAUDE_PLUGIN_ROOT}/references/parallel-loop.md`). Each change builds on its own branch. The loop runs
unattended through build → gate → review → archive. `/do-it:grill` is the deliberate human checkpoint.

Three `_meta.json` keys govern when it hands back:

- **`review_mode`** — `auto`: the loop runs the UI gate itself and continues. It stops only on a REJECT.
  `manual`: it pauses at each gate.
- **`safety_stops`** — `true`: it pauses before a destructive or irreversible action, even in `auto`.
- **`autonomy_level`** — `cautious`, `balanced`, or `autonomous`. It sets how real ambiguity routes to grill.

At any pause the model writes a `### Decision needed` block or a `### Needs grill` block to
`.do-it/progress.md`, in plain sentences. It states the question, prints the stop report, and emits the PAUSE
token. You act, append `### Resolved — <the decision>`, and `/do-it:ralph` resumes with that note as context.

## Safety

- **A stop token is sacred.** Emit COMPLETE only when the code implements every requirement in `.do-it/specs/`
  and no change is open. Emit PAUSE only at a real gate or a real checkpoint. Never emit either one to escape
  the loop.
- **A stop always states its reason.** A silent stop leaves the user with no way to clear it.
- **`max_iterations` is a hard cap.** Never edit the state file to remove it.
- **To cancel:** `/do-it:cancel-ralph`, or delete `.claude/do-it-ralph.local.md`.
- **Long runs:** context builds up. After about 25 iterations, cancel, `/clear`, and run again. The memo
  restores the position in one read.

## Next step

Tell the user the loop is live (the briefing in skill Step 5), and then begin to build.

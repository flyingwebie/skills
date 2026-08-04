---
description: Start the Stop-hook autonomous loop (legacy driver — prefer /do-it:loop). Builds band by band until done, a gate, or max iterations.
argument-hint: [max-iterations-default-20]
allowed-tools: Read, Write, Edit, Bash, Task, AskUserQuestion
---

# /do-it:ralph — autonomous loop on the Stop hook

> **Prefer `/do-it:loop`.** It uses Claude Code's native loop with a deterministic stop condition (`scripts/loop-guard.sh` exit code) instead of a token the model chooses to emit, and re-feeds a much smaller prompt.
>
> `/do-it:ralph` is fully supported — use it when the native loop isn't available here, or when you specifically want the Stop-hook behavior. **Never run both on one project.**
>
> If the `loop` skill exists in this environment, say once: *"`/do-it:loop` is the recommended driver here — want that instead?"* If they decline or it's unavailable, continue without asking again.

Runs **entirely inside this session** — no external terminal, no `bash doit.sh`, no `claude --print`. The bundled Stop hook (`hooks/stop-hook.sh`) intercepts the session's exit and feeds the same iteration contract back, so you keep building until done.

Run this once. Then keep working; the hook keeps the loop going.

## Process

Follow `${CLAUDE_PLUGIN_ROOT}/skills/loop-runner/SKILL.md` — it owns preflight, settings resolution, contract substitution, and the state-file format. In short:

1. **Preflight** (skill Step 1). Refuse to start if anything is missing, and say exactly what.
2. **Resolve settings** (skill Step 2), asking once with `AskUserQuestion` for each **absent** key and persisting it to `_meta.json` with a structured edit that preserves every existing key:
   - `review_mode` — at the UI gate, verify and continue (`auto`), or pause for your eyes (`manual`).
   - `safety_stops` — pause before destructive/irreversible actions (`true` recommended).
   - `ui_verify` — only when the project has UI **and** `platforms` doesn't resolve to one driver.
   - `subagent_concurrency` — band width (default 4). Above 1 requires `use_worktrees: true`.
   - `review_cadence` — ask **only if the user raised speed or cost**; otherwise take the default silently.

   Don't interrogate the user about keys they've never heard of; anything unlisted takes its documented default.
3. **Resolve max iterations** — `$1`, else `_meta.json.max_iterations_default`, else 20. Refuse > 100.
4. **Materialize the contract** (skill Step 3) from `scripts/PROMPT.md`, substituting `{PROJECT_NAME}`, `{PROJECT_TYPE}`, `{BRANCH_NAME}`, `{CWD}`, and `{PLUGIN_ROOT}` (the literal absolute path — env vars don't resolve in re-fed text). The cadence and autonomy keys are **not** substituted; the contract re-reads them from `_meta.json` each iteration, so you can change cadence mid-run without restarting.
5. **Write the state file** to `.claude/do-it-ralph.local.md` (skill Step 4) — this is what activates the hook, and the only file it reads. An existing state file means **resume**: clear `paused`, reset `stall_count`, leave `iteration` alone.
6. **Begin iteration 1** immediately. When your turn ends, the hook takes over.

`$1` (optional) — max iterations. Never unbounded unless explicitly set to `0`.

## What the hook does on each stop attempt

1. State file absent → normal exit; the loop is over.
2. `iteration >= max_iterations` (max > 0) → stop, remove the state file.
3. No-progress breaker: repo-state hash unchanged for `no_progress_limit` firings (default 3) → stop, point at the memo.
4. Scan the assistant messages after the last user prompt and take the **newest** promise token: COMPLETE (every spec satisfied) or PAUSE (a gate or checkpoint) → stop and remove the state file.
5. Otherwise → bump `iteration`, block the stop, feed the contract back.

**Never print a promise tag as illustration** in anything you say to the user, or in any file you write for them. The hook cannot tell an example from a real signal, and one printed tag ends the loop on iteration 1. Always refer to them in prose as "the COMPLETE token" / "the PAUSE token".

The only memory across iterations is **on disk**: read `.do-it/loop-memo.md` first, then `_meta.json`, open changes, the relevant spec domain, `AGENTS.md`, and the tail of `progress.md`. Context may be compacted between iterations — write what must survive.

## How far it runs on its own

Each iteration dispatches a **band** of build subagents in one message (`${CLAUDE_PLUGIN_ROOT}/references/parallel-loop.md`); each change builds on its own branch. The loop runs unattended through build → gate → review → archive, and the deliberate human checkpoint is `/do-it:grill`.

Three `_meta.json` keys govern when it hands back:

- **`review_mode`** — `auto`: the loop runs the UI gate itself and continues, stopping only on a REJECT. `manual`: pause at each gate.
- **`safety_stops`** — `true`: pause before destructive/irreversible actions even in `auto`.
- **`autonomy_level`** — `cautious` / `balanced` / `autonomous`: how genuine ambiguity routes to grill.

On any pause the model writes a `### Decision needed` or `### Needs grill` block to `.do-it/progress.md` in plain English, states the question, and emits the PAUSE token. You act, append `### Resolved — <what was decided>`, then `/do-it:ralph` resumes with that note as context.

## Safety

- **Stop tokens are sacred.** COMPLETE only when every requirement in `.do-it/specs/` is implemented and no open changes remain; PAUSE only at a genuine gate or checkpoint. Never emit either to escape the loop.
- **`max_iterations` is a hard cap.** Never edit the state file to remove it.
- **Cancel:** `/do-it:cancel-ralph`, or delete `.claude/do-it-ralph.local.md`.
- **Long runs:** context accumulates. Past ~25 iterations, cancel, `/clear`, and re-run — the memo restores position in one read.

## Next step

Tell the user the loop is live (skill Step 5's briefing), then begin building.

---
description: Start the Stop-hook autonomous loop (legacy driver — prefer /do-it:loop). Works task-by-task until done, a gate, or max iterations.
argument-hint: [max-iterations-default-20]
allowed-tools: Read, Write, Edit, Bash, Task, AskUserQuestion
---

# /ralph — Start the autonomous loop (in-session, Stop-hook driver)

> **Prefer `/do-it:loop`.** Since v0.10 the recommended autonomous driver is Claude Code's native loop with a deterministic stop condition (`scripts/loop-guard.sh`), which re-feeds a ~20-line prompt instead of the ~130-line contract and decides completion from disk state rather than a token the model chooses to emit.
>
> `/do-it:ralph` remains fully supported and unchanged — use it when the native loop isn't available in this environment, or when you specifically want the Stop-hook behavior. **Don't run both on the same project.**
>
> Before starting, if the `loop` skill exists here, say so once: *"`/do-it:loop` is the recommended driver in this environment — want that instead?"* If they say no, or it isn't available, continue below without asking again.

The Ralph loop runs **entirely inside this Claude Code session**. There is no external terminal, no `bash doit.sh`, and no `claude --print`. A bundled **Stop hook** (`hooks/stop-hook.sh`) intercepts the session's exit: while the loop is active it blocks the stop and feeds the **same iteration contract** back to you, so you iterate on the project until it's done.

You run this command **once**. Then you keep working; the hook keeps the loop going.

## Process

Read the skill file at `${CLAUDE_PLUGIN_ROOT}/skills/loop-runner/SKILL.md` and follow the setup protocol. In short:

1. **Preflight.** Refuse to start unless the project is loop-ready (see the skill's checklist: `.do-it/specs/_meta.json` parses, at least one open change or a clean bootstrap state, software branch exists or is approved, no blocking open questions).
2. **Resolve loop settings (ask-if-missing, persist to `_meta.json`).** Read `.do-it/specs/_meta.json`. For each setting below, if the key is **absent**, ask the user with `AskUserQuestion` and **write their choice back to `_meta.json`** so it's never asked again. If `_meta.json` itself doesn't exist, create it (minimally `{}` plus what `/do-it:prd` would set) and ask. If a key is already present, use it silently.

   - **`review_mode`** — *"At the UI-first gate, should Ralph verify the UI itself and continue, or pause for you to look?"* → `auto` (recommended: the loop runs the gate self-check plus the `ui_verify` driver, writes the gate marker when green, and continues) or `manual` (pause at each gate).
   - **`safety_stops`** — *"Should Ralph pause before destructive/irreversible actions (data-loss migrations, history rewrites, secrets/payments)?"* → `true` (recommended) or `false` (stop only for `/do-it:grill`, completion, or max iterations).
   - **`ui_verify`** — only ask when the project has UI (`frontend_first: true` or a UI-bearing `platforms` list) **and** `platforms` doesn't resolve to exactly one driver. *"How should Ralph prove a screen actually renders at the UI-first gate?"* → `argent` (iOS/Android/Electron simulator driver), `playwright` (browser), `manual` (pause so you look), `none` (mechanical checks only). When `platforms` is unambiguous — mobile-only or web-only — write `auto` without asking.
   - **`review_cadence`** — ask **only if the user has raised speed or cost**, otherwise take the default silently. *"Review once per feature (fast, the default) or after every task (slower, catches mistakes earlier)?"* → `per-feature` or `per-task`.

   Persist with a structured edit (e.g. `jq --argjson ... '. + {review_mode:..., safety_stops:...}'`), preserving every existing key. Don't interrogate the user about keys they've never heard of: everything not listed above takes its documented default.
3. **Resolve max iterations.** `$1` if given, else `max_iterations_default` from `_meta.json`, else **20**. Refuse values > 100.
4. **Materialize the contract.** Read the template at `${CLAUDE_PLUGIN_ROOT}/skills/loop-runner/scripts/PROMPT.md`, substitute `{PROJECT_NAME}`, `{PROJECT_TYPE}`, `{BRANCH_NAME}`, `{CWD}`, and `{PLUGIN_ROOT}` (the **literal absolute path** of the plugin root — the contract's skill/brief/script pointers depend on it, since env vars don't resolve in the re-fed text) from `_meta.json` and the repo. (`review_mode`, `safety_stops`, `autonomy_level`, `review_cadence`, `wiki_cadence`, `ui_verify`, and `security_scan` are **not** substituted — the contract reads them fresh from `_meta.json` each iteration, so you can change cadence mid-run without restarting the loop.)
5. **Write the state file** to `.claude/do-it-ralph.local.md` (this is what activates the Stop hook). Frontmatter then the substituted contract as the body:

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

   Create `.claude/` if absent. Do **not** put the contract anywhere else — the hook reads only this file.

   **If the state file already exists, this is a resume, not a fresh start:** clear `paused` (a fail-safe pause sets `paused: true`, which keeps the hook silent), reset `stall_count: 0`, leave `iteration` as it is, and say "resuming at iteration N" — rewriting the frontmatter from scratch would restart the count and re-arm the ceiling.
6. **Begin iteration 1.** Immediately start following the contract you just wrote (read the on-disk context, pick the next task, build it, self-review, apply the verdict). When you finish and the turn ends, the Stop hook re-feeds the contract for iteration 2.

**Argument**: `$1` (optional) — max iterations. Hard ceiling; the loop is never unbounded unless explicitly set to `0`.

## What the hook does each time you try to stop

1. Reads `.claude/do-it-ralph.local.md`. If absent → normal exit (loop is over).
2. If `iteration >= max_iterations` (and max > 0) → stop, remove the state file, tell the user to run `/do-it:review`.
3. Checks the no-progress breaker: an unchanged repo-state hash for `no_progress_limit` consecutive firings (default 3) → stop and point at the memo.
4. Scans the assistant messages after your last user prompt (the last 3) and takes the **newest** promise token found.
   - the COMPLETE token → every spec satisfied: stop and remove the state file.
   - the PAUSE token → a UI-first gate / checkpoint was reached: stop and remove the state file so a human can run `/do-it:review`, then `/do-it:ralph` to resume.
5. Otherwise → bump `iteration`, **block the stop**, and feed the contract back as your next turn.

**Never print a promise tag as illustration** in anything you say to the user — the hook cannot tell an example from a real signal. Refer to them as "the COMPLETE/PAUSE token".

The only memory carried across iterations is what's **on disk** — read `.do-it/loop-memo.md` first (the rolling working memory: what's in flight, what's been tried and failed), then `.do-it/specs/`, `.do-it/changes/`, `.do-it/progress.md`, `AGENTS.md`, `docs/`, and git history. Write what must survive — the conversation context may be compacted between iterations. The Stop hook also keeps `.do-it/loop.log` (per-iteration metrics) and trips a no-progress circuit breaker after `no_progress_limit` (default 3) iterations without a repo change.

## How far it runs on its own

Each build task runs in a **fresh `Task` subagent** (keeps this thread's context lean), and each change is built on **its own branch** — name resolved by `scripts/branch-name.sh` from `branch_template` (default `feat/{feature}-{slug}`), branched off the current HEAD before the change's first task and left for you to merge unless `auto_merge` is set. The loop is designed to run unattended through build → review → iterate, and the **human checkpoint is `/do-it:grill`** — that's the one place it hands back to you by design. Behaviour is set by three `_meta.json` keys (resolved at launch):

- **`review_mode`** — `auto` (default): at the UI-first gate the loop runs the `review-work` discipline itself (same as `/do-it:review`), auto-runs `iterate-fix` on a REVISE verdict, writes the gate-passed marker on PASS, and keeps going. It only stops the loop on a **REJECT** verdict, escalating to `/do-it:grill`. `manual`: it PAUSEs at each gate for you to run `/do-it:review`.
- **`safety_stops`** — `true` (default): the loop still PAUSEs before destructive/irreversible actions (data-loss migrations, history rewrites, secrets/payments/external side effects, spec contradictions) even in `auto` mode. `false`: it stops only for grill, completion, or max iterations.
- **`autonomy_level`** — how ambiguity is handled (`cautious`/`balanced`/`autonomous`): genuine ambiguity routes to `/do-it:grill`; `autonomous` documents an assumption and proceeds.

On any pause the model writes a `### Decision needed` (or `### Needs grill`) block to `.do-it/progress.md`, states the question, and emits `<promise>PAUSE</promise>`; you act, then `/do-it:ralph` resumes with that note as context.

## Safety

- **Stop tokens are sacred.** Emit `<promise>COMPLETE</promise>` only when every requirement in `.do-it/specs/` is implemented and no open changes remain. Emit `<promise>PAUSE</promise>` only at a genuine gate or decision checkpoint. Never emit either to escape the loop.
- **`max_iterations` is a hard cap.** Never edit the state file to remove it.
- **To cancel manually:** `/do-it:cancel-ralph` (or delete `.claude/do-it-ralph.local.md`).
- **Long runs:** context accumulates across in-session iterations. The contract instructs you to `/compact`-equivalent by re-grounding from disk each iteration; for very long autopilot (> ~25 iterations) tell the user they may want to cancel, `/clear`, and re-run `/do-it:ralph` to reset context.

## Next step

Tell the user the loop is live: "Ralph loop active — iteration 1 of N. I'll work task-by-task and stop at the next gate or at completion. Cancel any time with `/do-it:cancel-ralph`." Then begin building.

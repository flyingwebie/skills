---
description: Start the autonomous Ralph loop in this session. Works task-by-task until done, a gate, or max iterations.
argument-hint: [max-iterations-default-20]
allowed-tools: Read, Write, Edit, Bash, Task, AskUserQuestion
---

# /ralph — Start the autonomous loop (in-session)

The Ralph loop runs **entirely inside this Claude Code session**. There is no external terminal, no `bash doit.sh`, and no `claude --print`. A bundled **Stop hook** (`hooks/stop-hook.sh`) intercepts the session's exit: while the loop is active it blocks the stop and feeds the **same iteration contract** back to you, so you iterate on the project until it's done.

You run this command **once**. Then you keep working; the hook keeps the loop going.

## Process

Read the skill file at `${CLAUDE_PLUGIN_ROOT}/skills/loop-runner/SKILL.md` and follow the setup protocol. In short:

1. **Preflight.** Refuse to start unless the project is loop-ready (see the skill's checklist: `.do-it/specs/_meta.json` parses, at least one open change or a clean bootstrap state, software branch exists or is approved, no blocking open questions).
2. **Resolve max iterations.** `$1` if given, else `max_iterations_default` from `_meta.json`, else **20**. Refuse values > 100.
3. **Materialize the contract.** Read the template at `${CLAUDE_PLUGIN_ROOT}/skills/loop-runner/scripts/PROMPT.md`, substitute `{PROJECT_NAME}`, `{PROJECT_TYPE}`, `{BRANCH_NAME}`, `{CWD}` from `_meta.json` and the repo.
4. **Write the state file** to `.claude/do-it-ralph.local.md` (this is what activates the Stop hook). Frontmatter then the substituted contract as the body:

   ```markdown
   ---
   active: true
   iteration: 1
   max_iterations: <resolved>
   completion_promise: "COMPLETE"
   pause_promise: "PAUSE"
   started_at: "<UTC ISO-8601>"
   project: "<PROJECT_NAME>"
   branch: "<BRANCH_NAME or empty>"
   ---

   <the substituted PROMPT.md contract>
   ```

   Create `.claude/` if absent. Do **not** put the contract anywhere else — the hook reads only this file.
5. **Begin iteration 1.** Immediately start following the contract you just wrote (read the on-disk context, pick the next task, build it, self-review, apply the verdict). When you finish and the turn ends, the Stop hook re-feeds the contract for iteration 2.

**Argument**: `$1` (optional) — max iterations. Hard ceiling; the loop is never unbounded unless explicitly set to `0`.

## What the hook does each time you try to stop

1. Reads `.claude/do-it-ralph.local.md`. If absent → normal exit (loop is over).
2. If `iteration >= max_iterations` (and max > 0) → stop, remove the state file, tell the user to run `/do-it:review`.
3. Reads your last message from the transcript and extracts the first `<promise>…</promise>`.
   - `<promise>COMPLETE</promise>` → every spec satisfied: stop and remove the state file.
   - `<promise>PAUSE</promise>` → a UI-first gate / checkpoint was reached: stop and remove the state file so a human can run `/do-it:review`, then `/do-it:ralph` to resume.
4. Otherwise → bump `iteration`, **block the stop**, and feed the contract back as your next turn.

The only memory carried across iterations is what's **on disk**: `.do-it/specs/`, `.do-it/changes/`, `.do-it/progress.md`, `AGENTS.md`, `docs/`, and git history. Write what must survive — the conversation context may be compacted between iterations.

## Staying in the loop for big decisions

Each build task runs in a **fresh `Task` subagent** (keeps this thread's context lean) and the loop **pauses for you** at decision checkpoints — controlled by `_meta.json.autonomy_level` (`cautious` / `balanced` (default) / `autonomous`). Destructive or irreversible actions (data-loss migrations, history rewrites, secrets / payments / external side effects) **always** pause regardless of level; ambiguous requirements pause at `cautious`/`balanced`. On a pause the model writes a `### Decision needed` block to `.do-it/progress.md`, asks the question, and emits `<promise>PAUSE</promise>`; you answer, then `/do-it:ralph` resumes with that note as context.

## Safety

- **Stop tokens are sacred.** Emit `<promise>COMPLETE</promise>` only when every requirement in `.do-it/specs/` is implemented and no open changes remain. Emit `<promise>PAUSE</promise>` only at a genuine gate or decision checkpoint. Never emit either to escape the loop.
- **`max_iterations` is a hard cap.** Never edit the state file to remove it.
- **To cancel manually:** `/do-it:cancel-ralph` (or delete `.claude/do-it-ralph.local.md`).
- **Long runs:** context accumulates across in-session iterations. The contract instructs you to `/compact`-equivalent by re-grounding from disk each iteration; for very long autopilot (> ~25 iterations) tell the user they may want to cancel, `/clear`, and re-run `/do-it:ralph` to reset context.

## Next step

Tell the user the loop is live: "Ralph loop active — iteration 1 of N. I'll work task-by-task and stop at the next gate or at completion. Cancel any time with `/do-it:cancel-ralph`." Then begin building.

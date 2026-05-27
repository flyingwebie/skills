---
description: Hand off to the autonomous Ralph loop. Walks away and works until done or max iterations.
argument-hint: [max-iterations-default-20]
allowed-tools: Read, Write, Edit, Bash, AskUserQuestion
---

# /ralph — Start the autonomous loop

Generates `.do-it/PROMPT.md` and `.do-it/doit.sh` from the templates, then tells the user the exact command to run.

The script is **deliberately external** — it must run outside the Claude session so that each iteration gets a fresh context. That is the whole point of the Ralph pattern.

## Process

Read the skill file at `${CLAUDE_PLUGIN_ROOT}/skills/loop-runner/SKILL.md` and follow the setup protocol.

**Argument**: `$1` (optional) — max iterations. Default: 20. Hard ceiling — the script never runs unbounded.

## What the runner does

For each iteration (up to `MAX_ITERATIONS`):

1. Pipes `.do-it/PROMPT.md` into `claude --dangerously-skip-permissions --print`.
2. Captures the output.
3. Greps for the literal string `<promise>COMPLETE</promise>`. If present, exits 0.
4. Sleeps 2 seconds. Next iteration.
5. If max iterations hit without the stop token, exits 1.

Each invocation is a separate Claude CLI process — fresh context, fresh model state. The only memory carried forward is `.do-it/plan.json`, `.do-it/progress.md`, `AGENTS.md`, and git history.

## Safety

- `--dangerously-skip-permissions` is required for unattended runs. The user is told to review `.do-it/PROMPT.md` and the plan before launching.
- `MAX_ITERATIONS` is a hard cap — never `while true`.
- Branch‑aware: if `plan.json.branchName` changes between runs, the previous `plan.json` + `progress.md` are archived to `.do-it/archive/YYYY-MM-DD-{branch}/`.

## Outcome

The user gets a single shell command they can paste into a terminal:

```bash
bash .do-it/doit.sh 20
```

After it exits, they run `/review` to verify the result.

## Next step

Tell the user the exact command, and that they can monitor progress via `tail -f .do-it/progress.md` in another terminal.

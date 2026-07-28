---
description: Do-it entry point. Routes to the right next step based on current project state.
argument-hint: [optional-action: prd|map|build|review|...]
allowed-tools: Read, Bash, Glob, AskUserQuestion, TodoWrite
---

# /do-it:do — the smart router

You don't need to remember the workflow. Run this first; it figures out where you are and tells you exactly what to do next.

## Process

### Step 0: Offer the live status line (first run only)

Before routing, check whether the Do-it status line is already wired up:

```bash
inst=no
for f in "$HOME/.claude/settings.json" ".claude/settings.json"; do
  [ -f "$f" ] && grep -q 'statusline.sh' "$f" 2>/dev/null && inst=yes
done
echo "statusline_installed=$inst"
```

If `statusline_installed=no`, use `AskUserQuestion` to offer it (once — don't nag if they decline):

> Want the live Do-it status line? It shows context %, time, cost, and — during a Ralph loop — a liveness dot so you can see whether the loop is actually running.
> Options: **Install (recommended)** · Not now

If they accept, run `/do-it:statusline` (user scope — the default, which is what actually works) by following `${CLAUDE_PLUGIN_ROOT}/commands/statusline.md`, then continue to Step 1. If `statusline_installed=yes` or they decline, skip straight to Step 1.

### Step 1: Detect project state

Check, in order:

1. Is there a `.do-it/` directory? → existing Do-it project.
2. Is there a `.planning/codebase/` (GSD) or `docs/superpowers/` (Superpowers) directory? → brownfield with prior state.
3. Is there code in the repo (any `package.json`, `pyproject.toml`, `Cargo.toml`, `go.mod`, etc.) but no Do-it? → brownfield without prior state.
4. Empty or near-empty repo? → greenfield.

### Step 2: Route to the right command

| State | Recommendation |
|---|---|
| Greenfield | Run `/do-it:prd` first. If user provided an argument, pass it through. |
| Brownfield without prior state | Run `/do-it:map` first, then `/do-it:prd` against the map. |
| Brownfield with GSD/Superpowers state | Run `/do-it:map --migrate` to convert prior state, then `/do-it:prd`. |
| Do-it project, no design yet, project_type=software with UI | Run `/do-it:design`. |
| Do-it project, has design, no in-flight change | Run `/do-it:build` to start the next change — or `/do-it:loop` to build the whole thing autonomously. |
| Do-it project, in-flight change, not built yet | Run `/do-it:build` to advance the current change. |
| Do-it project, change at the UI-first gate (all `ui-*` checked, no `<!-- gate-passed -->`) | Run `/do-it:build` — it runs the gate itself (self-check + UI verification). |
| Do-it project, change with every task checked but no review block | Run `/do-it:review` — the feature review before archive. |
| Do-it project, review REVISE verdict | Run `/do-it:iterate`, then `/do-it:review` again. |
| Do-it project, every spec satisfied | Tell the user "All shipped — run `/do-it:prd` to add new scope." |

### Step 3: Argument override

If `$1` is one of `prd | map | grill | design | build | review | iterate | loop | ralph`, **respect the user's choice** instead of routing. They know what they want. Just confirm the prerequisites are met, then run that command.

### Step 4: Present the routing

Use `AskUserQuestion` to confirm before running:

> Project state: {state}.
> Recommended next: `/do-it:{command}`.
> Run it now, or pick a different one?

Options: the recommendation (default) + 2-3 alternatives that make sense for the state. Don't list all 9 commands.

### Step 5: Execute

Once confirmed, invoke the chosen command. (In Claude Code, this means reading and following the target command's instructions, since slash commands are markdown not shell.)

## When NOT to use this

If the user already knows what they want and typed `/do-it:build` directly, they don't need the router. This command is for the moments when:

- They're starting fresh and don't know which command to run first.
- They've stepped away for a week and forgot where they were.
- They've inherited a project mid-flight.

## Anti-patterns

- ❌ Running `/do-it:do` if `/do-it:build` was already explicitly requested. Just do what was asked.
- ❌ Bypassing the routing decision because "I think I know best". Use the state detection.
- ❌ Trying to run multiple commands at once. Pick one. Iteration is the whole point.

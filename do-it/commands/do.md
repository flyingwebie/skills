---
description: Do-it entry point. Routes to the right next step based on current project state.
argument-hint: [optional-action: prd|map|config|design|build|preview|review|...]
allowed-tools: Read, Bash, Glob, AskUserQuestion, TodoWrite
---

# /do-it:do — the smart router

Run this first; it works out where you are and what to do next.

## Step 0 — Offer the status line (first run only)

```bash
inst=no
for f in "$HOME/.claude/settings.json" ".claude/settings.json"; do
  [ -f "$f" ] && grep -q 'statusline.sh' "$f" 2>/dev/null && inst=yes
done
echo "statusline_installed=$inst"
```

`no` → offer it once with `AskUserQuestion` (don't nag if declined):

> Want the live Do-it status line? Shows context %, time, cost, and — during a loop — a liveness dot so you can see whether it's actually running.
> Options: **Install (recommended)** · Not now

Accepted → follow `${CLAUDE_PLUGIN_ROOT}/commands/statusline.md` (user scope), then continue.

## Step 1 — Detect state

1. `.do-it/` exists? → existing Do-it project.
2. `.planning/codebase/` (GSD) or `docs/superpowers/`? → brownfield with prior state.
3. Code but no Do-it (`package.json`, `pyproject.toml`, `Cargo.toml`, `go.mod`, …)? → brownfield.
4. Empty or near-empty? → greenfield.

Also check: does the project have a **runnable app** and is a preview live (`.do-it/preview.json`)?

## Step 2 — Route

| State | Recommendation |
|---|---|
| Greenfield | `/do-it:prd` (pass any argument through). |
| Brownfield, no prior state | `/do-it:map`, then `/do-it:prd` against the map. |
| Brownfield with GSD/Superpowers state | `/do-it:map --migrate`, then `/do-it:prd`. |
| Do-it project, invalid or legacy/drifted metadata | `/do-it:config` to review and safely upgrade `_meta.json`. |
| Do-it project, no foundation design, software with UI | `/do-it:design` — fast path emits tokens, foundation manifest, and contracts. |
| Do-it project, has design, no in-flight change | `/do-it:build` to create/advance F0, or `/do-it:loop` for the whole project. |
| Do-it UI project, F0 not archived | `/do-it:build` — shell first, then shared components before F1. |
| Do-it project, app exists but you want to see it | `/do-it:preview`. |
| Do-it project, in-flight change | `/do-it:build` to advance it. |
| Change at the UI-first gate (all `ui-*` checked, no marker) | `/do-it:build` — it runs the gate itself. |
| Change fully checked, no review block | `/do-it:review`. |
| Review returned REVISE | `/do-it:iterate`, then `/do-it:review` again. |
| Open `### Decision needed` / `### Needs grill` | Answer it, then append `### Resolved — …` to `progress.md`. The loop stays stopped until you do. |
| Every spec satisfied | "All shipped — `/do-it:prd` to add new scope." |

## Step 3 — Argument override

`$1` in `prd | map | config | grill | design | build | preview | review | iterate | loop | ralph` → **respect the user's choice** instead of routing. Confirm prerequisites, then run it.

## Step 4 — Confirm

Use `AskUserQuestion`:

> Project state: {state}. Recommended next: `/do-it:{command}`.

Offer the recommendation plus 2–3 sensible alternatives. Don't list all commands.

## Step 5 — Execute

Read and follow the chosen command's instructions (slash commands are markdown, not shell).

## Anti-patterns

- ❌ Running this when `/do-it:build` was already requested explicitly. Just do what was asked.
- ❌ Bypassing the state detection because you think you know best.
- ❌ Running multiple commands at once. Pick one.

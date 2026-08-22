---
name: do-it
description: Run the Do-it spec-driven MVP workflow in Codex. Use for PRD, brownfield mapping, config migration, grilling, design, preview, building, review, iteration, project status, retrospectives, or autonomous delivery.
version: 0.3.0
---

# Do-it for Codex

The Codex entry point. Pick the workflow from the user's words and from the project state. Read its file completely before you act. The invocation is `$do-it <workflow> [arguments]`, and the rest of the prompt holds the arguments. The paths below are relative to this file, under `../../commands/`.

| The user wants | File |
| --- | --- |
| choose the next step | `do.md` |
| create or update the PRD | `prd.md` |
| map an existing codebase | `map.md` |
| review or upgrade project config | `config.md` |
| challenge a spec or decision | `grill.md` |
| establish UX, UI, and contracts | `design.md` |
| see the app running now | `preview.md` |
| implement the next task | `build.md` |
| review a feature or task | `review.md` |
| fix review findings | `iterate.md` |
| run autonomously | `loop.md` |
| run autonomously with no loop skill available | `ralph.md` (Stop-hook fallback) |
| cancel an autonomous run | `cancel-ralph.md` |
| show project status | `status.md` |
| extract lessons | `retrospect.md` |

How to read a command file in Codex:

- Resolve `${CLAUDE_PLUGIN_ROOT}` and `${PLUGIN_ROOT}` to this plugin's installed root. `@path` means read that file. `$ARGUMENTS` and `$1` come from the user's own words.
- Map `Task` to Codex subagents and `AskUserQuestion` / `TodoWrite` / `WebSearch` to the nearest Codex capability — never weaken a check because a tool name differs.
- Preserve approval boundaries: a legacy `allowed-tools` list is not permission to bypass the Codex sandbox or approval policy.

`$do-it loop` is the primary autonomous driver; use `ralph.md` only when no compatible loop skill exists in the session. `$do-it statusline` is Claude-only — say so and run `$do-it status` instead.

---
description: Read-only project status briefing. Shows features, current change, gates, spec coverage, and the next suggested command.
argument-hint: [next|changes|specs|gates] (default: full briefing)
allowed-tools: Read, Bash, Glob, Grep, TodoWrite
---

# /do-it:status — read-only project briefing

Walks the `.do-it/` artifacts and renders a GSD-style dashboard. **Never writes anything.** Use it any time you've stepped away and need to remember where the project stands.

## Sub-views

| Argument        | What you get                                                              |
| --------------- | ------------------------------------------------------------------------- |
| (none)          | Full briefing — features, current change, gates, specs, recent activity, suggested next command |
| `next`          | One line: what `/do-it:build` would do next, without running it             |
| `changes`       | Pipeline view — every open change + its progress + every archived change   |
| `specs`         | Spec coverage — requirements declared vs implemented per domain            |
| `gates`         | All blockers — UI-first gates, open questions, dependency waits            |

## Process

Read the skill file at `${CLAUDE_PLUGIN_ROOT}/skills/status/SKILL.md` and follow the protocol.

## Prerequisites

`.do-it/` must exist. If it doesn't, output: `No Do-it project here. Run /do-it:prd to start, or /do-it:map for a brownfield project.`

## What it does NOT do

- Does not modify any file.
- Does not run any task.
- Does not advance the loop.
- Does not call any subagent.

It just reads + renders. Cheapest command in the plugin.

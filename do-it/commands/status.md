---
description: Read-only project status briefing. Shows features, current change, gates, spec coverage, and the next suggested command.
argument-hint: [next|changes|specs|gates] (default: full briefing)
allowed-tools: Read, Bash, Glob, Grep, TodoWrite
---

# /do-it:status — read-only project briefing

Renders where the project stands. **Never writes anything** — no files, no tasks, no loop advance, no subagents.

## Process

Read `${CLAUDE_PLUGIN_ROOT}/skills/status/SKILL.md` and follow it. It owns the read list, the derivations, and the briefing template.

## Sub-views

| Argument | Renders |
|---|---|
| (none) | Full briefing |
| `next` | One line: what `/do-it:build` would do next, without running it |
| `changes` | Open changes with progress, plus archived ones |
| `specs` | Requirements declared vs delivered per domain |
| `gates` | UI-first gates, open questions, dependency waits |

## Prerequisites

`.do-it/` must exist. If it does not, output exactly:

`No Do-it project here. Run /do-it:prd to start, or /do-it:map for a brownfield project.`

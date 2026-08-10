---
description: Map an existing codebase with parallel mapper subagents. Migrates GSD/Superpowers/Ralph state if found.
argument-hint: [--fast [--focus tech|arch|quality|concerns]] [--migrate] [--paths p1,p2,...] [--refresh]
allowed-tools: Read, Bash, Glob, Grep, Write, Task, Workflow, AskUserQuestion, TodoWrite
---

# /do-it:map — brownfield codebase mapper

Walk an existing codebase into a structured map at `.do-it/codebase/` (7 files), and optionally migrate prior planning state into Do-it's layout.

## Process

Read `${CLAUDE_PLUGIN_ROOT}/skills/map-codebase/SKILL.md` and follow it. It owns the dispatch contract, output schema, and optional knowledge seed.

Mapper subagents write to disk; the orchestrator receives only paths and line counts, never document contents. That context-hygiene rule is the point of the command.

On a bare `/do-it:map` with the Workflow tool available, the mapping phase runs as `workflows/map-codebase.js` — the return shape is enforced by a schema rather than requested in prose, and `CONCERNS.md` runs on a deeper tier than the manifest-reading focuses. **You get a run id immediately; the full map report arrives when the run completes.** Prior-state detection and every question stay here, before dispatch. Without the tool it is the same four subagents in one message, same output.

## Flags

| Flag | What it does |
|---|---|
| (default) | Full map — 4 subagents dispatched in one message → 7 files |
| `--fast` | Single subagent. Combine with `--focus` to narrow |
| `--focus tech\|arch\|quality\|concerns` | With `--fast`: one focus area only |
| `--migrate` | Convert `.planning/` (GSD), `docs/superpowers/`, or legacy `.do-it/plan.json`; backs the original up to `.do-it/migration-backup/` |
| `--paths p1,p2,...` | Restrict Glob/Grep to these prefixes. Sanitized — rejects `..`, leading `/`, shell metacharacters |
| `--refresh` | Re-map only what changed since the prior map's `last_mapped_commit` |

## Out of scope

Writes no source code, runs no tests, generates no PRD (`/do-it:prd` consumes this map), and decides nothing about what to build.

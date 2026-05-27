---
description: Map an existing codebase with parallel mapper subagents. Migrates GSD/Superpowers/Ralph state if found.
argument-hint: [--fast [--focus tech|arch|quality|concerns]] [--migrate] [--paths p1,p2,...] [--refresh]
allowed-tools: Read, Bash, Glob, Grep, Write, Task, AskUserQuestion, TodoWrite
---

# /do-it:map — brownfield codebase mapper

Walk an existing codebase and produce a structured map at `.do-it/codebase/`. Optionally migrate prior planning state (GSD, Superpowers, Ralph Loop v0.1) into Do-it's layout.

Adapted from [gsd-build/get-shit-done's `map-codebase`](https://github.com/gsd-build/get-shit-done) (4 parallel subagents, 7 output files). The 4-agent dispatch is a context-hygiene trick: agents write to disk; the orchestrator only receives confirmations + line counts, never document contents.

## Flags

| Flag | What it does |
|---|---|
| (default) | Full parallel map — 4 subagents → 7 files. |
| `--fast` | Single subagent, lighter touch. Combine with `--focus` to narrow. |
| `--focus tech\|arch\|quality\|concerns\|tech+arch` | With `--fast`: restrict to one focus area. |
| `--migrate` | Detect and migrate `.planning/` (GSD), `docs/superpowers/`, or legacy `.do-it/plan.json` into the new layout. Auto-backs up the original. |
| `--paths p1,p2,...` | Restrict Glob/Grep to these path prefixes only. Sanitized — rejects `..`, leading `/`, shell metacharacters. |
| `--refresh` | Re-map only files changed since the last map's `last_mapped_commit`. Reads existing `.do-it/codebase/*.md` frontmatter to find the prior commit. |

## Process

Read the skill file at `${CLAUDE_PLUGIN_ROOT}/skills/map-codebase/SKILL.md` and follow the protocol defined there.

### Quick summary

1. **Migration scan first.** If `--migrate` (or default with prior state detected): list what was found, ask the user to confirm migration, then copy prior artifacts into Do-it's layout. Backup original to `.do-it/migration-backup/`.

2. **Preflight.** Check the runtime has the `Task` tool (for parallel subagent dispatch). If not, fall through to sequential single-agent mode with the same focus splits.

3. **Existing map handling.** If `.do-it/codebase/` already exists, prompt: Refresh (re-run from scratch) / Update (only changed paths since last_mapped_commit) / Skip.

4. **Dispatch.**
   - Default: 4 parallel subagents
     - **Tech focus** → `STACK.md` + `INTEGRATIONS.md`
     - **Arch focus** → `ARCHITECTURE.md` + `STRUCTURE.md`
     - **Quality focus** → `CONVENTIONS.md` + `TESTING.md`
     - **Concerns focus** → `CONCERNS.md`
   - `--fast`: 1 subagent with the chosen `--focus`.
   - Each subagent gets a self-contained prompt with the focus, path scope (if any), and a verbatim output template.

5. **Each subagent writes directly to disk.** Returns to the orchestrator only the file paths it wrote + line counts. Orchestrator does NOT read the documents back into context.

6. **Stamp drift markers.** Every generated file gets YAML frontmatter:
   ```yaml
   ---
   last_mapped_commit: <git rev-parse HEAD output>
   last_mapped_at: <ISO timestamp>
   scope: <paths if --paths used, else 'full'>
   ---
   ```
   Future `--refresh` runs use these to detect drift.

7. **Report.**
   ```
   Mapped {N} files into .do-it/codebase/:
   - STACK.md          ({L} lines)
   - INTEGRATIONS.md   ({L} lines)
   - ARCHITECTURE.md   ({L} lines)
   - STRUCTURE.md      ({L} lines)
   - CONVENTIONS.md    ({L} lines)
   - TESTING.md        ({L} lines)
   - CONCERNS.md       ({L} lines)

   Migrated from: {GSD | Superpowers | Ralph v0.1 | none}
   Backup at:     {path | n/a}

   Next: /do-it:prd (PRD against the existing system), or /do-it:do for routing.
   ```

## What this command does NOT do

- ❌ Write code or modify source files. Read-only on the codebase.
- ❌ Run tests. (`/do-it:build` will run tests when it's time.)
- ❌ Generate a PRD. That's `/do-it:prd`'s job — but it'll consume the map you just produced.
- ❌ Decide what to build. Mapping is intel; deciding is human.

## Anti-patterns

- ❌ Running with `--paths ..` or shell-metacharacter paths. Refused at preflight.
- ❌ Reading subagent output back into orchestrator context. The whole point is context hygiene.
- ❌ Skipping `--refresh` and re-mapping the whole codebase every time. Use the drift markers.

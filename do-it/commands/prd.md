---
description: Generate a PRD (interactive). The PRD is the foundation of the whole loop.
argument-hint: [product-url-or-description] [project-name]
allowed-tools: Read, Write, Edit, WebFetch, WebSearch, Bash, Grep, Glob, Task, AskUserQuestion, TodoWrite
---

# /prd — Generate a PRD

Write the Product Requirements Document the rest of the loop builds against.

Given a URL, the skill reads several public surfaces of that origin in one read-only band — landing, pricing, docs, changelog, help — rather than one page, and tags every feature `observed`, `claimed`, or `inferred` so you can correct the inventory before it becomes §7.1.

**Arguments** — both optional; the skill asks for whatever is missing:

- `$1` — URL of an existing product to clone, OR a one-line description of what to build.
- `$2` — Name for the new project.

## Process

Follow `${CLAUDE_PLUGIN_ROOT}/skills/prd-generator/SKILL.md` end to end. Read `${CLAUDE_PLUGIN_ROOT}/skills/prd-generator/references/prd-template.md` before producing the document.

Two things the skill will not let you skip: `project_type` (`software` | `generic`) declared in PRD §1.0, and the 80%-confidence rule — below it, ask rather than guess.

## Output

`.do-it/specs/prd.md` in the **current working directory** — the project the user is in, never the plugin folder or an outputs folder. Create `.do-it/` if it does not exist.

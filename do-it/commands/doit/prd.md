---
description: Generate a PRD (interactive). The PRD is the foundation of the whole loop.
argument-hint: [product-url-or-description] [project-name]
allowed-tools: Read, Write, Edit, WebFetch, WebSearch, Bash, Grep, Glob, Task, AskUserQuestion, TodoWrite
---

# /prd — Generate a PRD

Generate the Product Requirements Document that the rest of the Do-it will build against.

**Arguments (both optional — the skill will ask if missing):**

- `$1` — URL of an existing product to clone, OR a one‑line description of what to build.
- `$2` — Name for the new project.

## Process

Read the skill file at `${CLAUDE_PLUGIN_ROOT}/skills/prd-generator/SKILL.md` and follow the workflow defined there.

Read the PRD template at `${CLAUDE_PLUGIN_ROOT}/skills/prd-generator/references/prd-template.md` before producing the final document.

### Required: declare `project_type` in the PRD

The PRD must declare `project_type` in section 1.0 as one of:

- **`software`** — codebase, app, library, service. `/build` will enforce TDD, run tests/typecheck/lint, commit per story.
- **`generic`** — doc, deck, site, design, content artifact. `/build` will produce the artifact and `/review` will check acceptance criteria from the PRD instead of test gates.

If the user doesn't specify, infer from context and confirm with them before proceeding.

### Output location

Write the PRD to `.do-it/specs/prd.md` in the **current working directory** (the project the user is in), not in the plugin folder or outputs folder. The whole Do-it assumes `.do-it/` lives at the project root.

If `.do-it/` doesn't exist yet, create it.

### Confidence rule

If confidence on any aspect drops below 80%, stop and ask the user specific questions. Do not guess. The PRD is load‑bearing — every later step reads it.

### Next step

After writing the PRD, tell the user: "PRD saved to `.do-it/specs/prd.md`. Next: run `/grill` to challenge it before any code is written."

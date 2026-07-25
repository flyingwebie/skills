---
name: map-codebase
description: >
  Walk an existing codebase with 4 parallel mapper subagents to produce
  .do-it/codebase/ — 7 markdown files covering stack, integrations,
  architecture, structure, conventions, testing, and concerns. Auto-detects
  and migrates state from GSD (.planning/), Superpowers (docs/superpowers/),
  or Ralph Loop v0.1 (.do-it/plan.json). Seeds docs/ (LLM Wiki) from the map
  on brownfield projects with no wiki. Triggered by /do-it:map.
version: 0.2.0
---

# Map Codebase — context-hygiene mapper

Build a structured intelligence file at `.do-it/codebase/` so subsequent commands can read the project without re-discovering it every time.

Adapted from [gsd-build/get-shit-done's `gsd:map-codebase`](https://github.com/gsd-build/get-shit-done) — the parallel-subagent + direct-write pattern is the load-bearing trick. **The orchestrator never reads the documents back into context.** It only receives confirmations + line counts. This is what keeps the main session clean for the work that follows.

## Output schema

Exactly 7 files at `.do-it/codebase/`:

| File | What it covers |
|---|---|
| `STACK.md` | Languages, frameworks, package managers, runtime versions, key dependencies |
| `INTEGRATIONS.md` | External services, APIs, databases, message queues, third-party SDKs |
| `ARCHITECTURE.md` | High-level component boundaries, data flow, request lifecycle, layered diagram (Mermaid) |
| `STRUCTURE.md` | Folder layout, module organization, where things live, naming patterns at the file level |
| `CONVENTIONS.md` | Coding style, naming, formatting, commit message style, branch strategy |
| `TESTING.md` | Test framework, where tests live, fixtures, coverage tooling, CI gates |
| `CONCERNS.md` | Known issues, tech debt, suspicious patterns, security smells, hot spots |

Each file gets YAML frontmatter:

```yaml
---
last_mapped_commit: <git rev-parse HEAD>
last_mapped_at: <ISO timestamp>
scope: full | paths:<comma-list>
focus: tech | arch | quality | concerns | full
---
```

This lets future `--refresh` runs detect drift cheaply.

## Process

### Step 1: Detect prior state (always)

Scan for:

- `.planning/codebase/*.md` → GSD output present.
- `docs/superpowers/specs/*.md` or `docs/superpowers/plans/*.md` → Superpowers output present.
- `.do-it/plan.json` (no `.do-it/specs/` or `.do-it/changes/`) → Ralph Loop v0.1 project.
- `.do-it/specs/` or `.do-it/changes/` already → Current Do-it project (just refreshing the map).

If prior state is found AND user passed `--migrate` (or this is the user's first `/do-it:map` run on a project with prior state):

1. List what was found:
   ```
   Found prior planning state:
   - GSD: .planning/codebase/ ({N} files)
   - Superpowers: docs/superpowers/ ({N} specs, {M} plans)
   - Ralph Loop v0.1: .do-it/plan.json ({S} stories)
   ```
2. Ask the user: "Migrate into Do-it's layout?" (yes/no)
3. If yes:
   - Backup: copy whole prior state to `.do-it/migration-backup/<source>/`
   - Migrate:
     - **GSD** → copy `.planning/codebase/*.md` directly to `.do-it/codebase/`. Keep frontmatter; add `migrated_from: gsd`.
     - **Superpowers** → for each spec in `docs/superpowers/specs/`, parse it and write a domain spec at `.do-it/specs/<inferred-domain>/spec.md` using OpenSpec format. For each active plan in `docs/superpowers/plans/`, create a corresponding change folder at `.do-it/changes/<YYYY-MM-DD-plan-slug>/` with proposal.md and tasks.md.
     - **Ralph v0.1** → for each story in `plan.json`, create `.do-it/changes/<id>/proposal.md` (from title + acceptance) and `tasks.md` (from acceptance). Stories with `passes:true` get archived directly to `.do-it/changes/archive/`. Stories with `passes:false` stay open.
4. Tell the user what was migrated and what wasn't.

If prior state found AND user did NOT pass `--migrate`: warn and stop.

> Prior planning state detected at {paths}. Run `/do-it:map --migrate` to convert, or move/delete that directory first. Refusing to overwrite.

### Step 2: Existing-map handling

If `.do-it/codebase/` already exists with valid frontmatter, prompt (via AskUserQuestion):

- **Refresh** — re-run from scratch, all 7 files regenerated.
- **Update** — only re-map files changed since `last_mapped_commit`.
- **Skip** — keep existing map, exit.

### Step 3: Preflight

- Verify `Task` tool is available. If not, fall through to **sequential mode** — one subagent per focus area in series. Never substitute Explore or browser_subagent.
- Read flags: `--fast`, `--focus`, `--paths`, `--refresh`.
- Sanitize `--paths` values:
  - Reject any path containing `..` (parent traversal).
  - Reject any path with leading `/` (absolute).
  - Reject any path with shell metacharacters: `;` `` ` `` `$` `&` `|` `<` `>`.
  - Resolve all paths relative to repo root.
- Compute git HEAD: `git rev-parse HEAD` (capture for frontmatter).

### Step 4: Build the `PATH_SCOPE_HINT`

If `--paths` was provided:

```
PATH_SCOPE_HINT="Restrict your Glob/Grep operations to these path prefixes only:
- {path1}/
- {path2}/
Files outside these prefixes are OUT OF SCOPE for this mapping run."
```

If `--refresh`:

```
PATH_SCOPE_HINT="Restrict to files changed since commit {last_mapped_commit}.
Use: git diff --name-only {last_mapped_commit}..HEAD
Files unchanged are already correctly mapped; do not re-map them."
```

Otherwise empty.

### Step 5: Dispatch

**Default mode (4 parallel subagents):**

Use the `Task` tool to dispatch all 4 at once. Each subagent's prompt has:

1. The focus assignment (Tech / Arch / Quality / Concerns).
2. The 2 (or 1) output files it owns.
3. The `PATH_SCOPE_HINT`.
4. The exact frontmatter template.
5. The output template for each file.
6. **An explicit instruction: write the files directly to disk, then return ONLY a summary `{files: [...], line_counts: {...}}` — do NOT include the document contents in the response.**

**Fast mode (`--fast` + `--focus`):**

Dispatch a single subagent with one focus. Same direct-write contract.

**Sequential fallback (no Task tool):**

Loop through the 4 focus areas in the orchestrator context. Same output, but lose the parallelism. Acceptable on small codebases.

### Step 6: Stamp drift markers

When each subagent reports back, validate that the frontmatter is present and correct. If a subagent omitted the frontmatter, the orchestrator adds it from the captured `git rev-parse HEAD` + timestamp.

### Step 6b: Seed the wiki (brownfield)

If `docs/index.md` does NOT exist after mapping, bootstrap the LLM Wiki from the map so the first build starts with substance instead of an empty shell:

1. Copy the `${CLAUDE_PLUGIN_ROOT}/references/docs-template/` skeleton (index, log, overview, `entities/` `concepts/` `synthesis/` READMEs) into `docs/`.
2. Fill `docs/overview.md` from `.do-it/codebase/ARCHITECTURE.md` + `STACK.md` (one paragraph + links).
3. Create an entity stub in `docs/entities/` for each top-level module listed in `STRUCTURE.md` (name, one-line role, key paths — stubs, not essays).
4. Stamp every seeded page's frontmatter `last_verified: {date} @ {last_mapped_commit}` and list them all in `docs/index.md`.
5. Append `## [{date}] bootstrap-from-map | docs/ seeded from .do-it/codebase/` to `docs/log.md`.

If `docs/index.md` already exists, skip — the wiki is live; Ingest/Consolidate own it.

**Done when:** every seeded page is indexed and stamped, and the log entry exists (`${CLAUDE_PLUGIN_ROOT}/scripts/wiki-check.sh` reports zero findings).

### Step 7: Report

```
Mapped {N} files into .do-it/codebase/:

  STACK.md         — {L1} lines
  INTEGRATIONS.md  — {L2} lines
  ARCHITECTURE.md  — {L3} lines
  STRUCTURE.md     — {L4} lines
  CONVENTIONS.md   — {L5} lines
  TESTING.md       — {L6} lines
  CONCERNS.md      — {L7} lines

Mode:        {full | fast --focus X}
Scope:       {full | paths:... | refresh from {commit}}
Migrated:    {none | GSD | Superpowers | Ralph v0.1}
Backup:      {path | n/a}

Next: /do-it:prd to write the PRD against this map, or /do-it:do to route.
```

## Per-focus output templates

Each subagent writes to its files following these templates. Subagents do NOT improvise structure — consistency lets the orchestrator and downstream commands trust the format.

### STACK.md template

```markdown
---
last_mapped_commit: …
last_mapped_at: …
scope: …
focus: tech
---

# Stack

## Languages
- {language} {version} — {used for what}

## Frameworks
- {framework} {version} — {used for what}

## Package managers
- {npm | pnpm | uv | poetry | cargo | go} — lockfile at {path}

## Key dependencies
| Package | Version | Used for |
|---|---|---|
| … | … | … |

## Runtime versions
- {node | python | rust | go} {version} — pinned in {file}

## Build tooling
- {vite | webpack | turbopack | etc.} — config at {path}
```

### INTEGRATIONS.md template

```markdown
---
…
focus: tech
---

# Integrations

## External APIs
- {name} ({base URL or service}) — purpose; auth method
- …

## Databases
- {Postgres | MySQL | SQLite | Mongo | …} — schema at {path}; migrations at {path}

## Message queues / pub-sub
- {…}

## Third-party SDKs
- {Stripe | Sentry | Auth0 | …} — purpose; env vars used

## Webhooks (in/out)
- IN: {path} — from {service}
- OUT: {service} — fired by {component}
```

### ARCHITECTURE.md template

```markdown
---
…
focus: arch
---

# Architecture

## Components
- {Component name} — responsibility; lives at {path}

## Data flow
{High-level description; how a request travels through the system.}

## Diagram
```mermaid
graph TD
    A[Client] --> B[Edge / CDN]
    B --> C[App Router]
    C --> D[API Routes]
    D --> E[Service Layer]
    E --> F[(Database)]
```

## Request lifecycle
1. {Step}
2. {Step}
…

## Cross-cutting
- Auth: {how it works}
- Caching: {strategy}
- Error handling: {convention}
```

### STRUCTURE.md template

```markdown
---
…
focus: arch
---

# Structure

## Top-level layout
```
src/
├── …
└── …
```

## Where things live
| What | Path |
|---|---|
| Routes | … |
| Components | … |
| Hooks | … |
| Server logic | … |
| Tests | … |
| Migrations | … |

## Naming patterns
- Files: {kebab-case | PascalCase | camelCase} — example: …
- Folders: …
- Components: …
- Tests: …
```

### CONVENTIONS.md template

```markdown
---
…
focus: quality
---

# Conventions

## Code style
- Formatter: {prettier | rustfmt | black | …}
- Linter: {eslint | …}
- Style guide reference: {Airbnb | StandardJS | custom at {path}}

## Naming
- Variables: {camelCase}
- Functions: {…}
- Types/Classes: {PascalCase}
- Constants: {SCREAMING_SNAKE}

## Imports & exports
- {ordering rules}
- {barrel files yes/no}

## Commits
- Style: {conventional | gitmoji | freeform}
- Examples from git log:
  - {paste 3-5 recent commit subject lines}

## Branching
- Main: {main | master}
- Feature branches: {pattern}
- PR/MR workflow: {…}

## Comments & docs
- JSDoc / docstrings: {yes / no / where required}
```

### TESTING.md template

```markdown
---
…
focus: quality
---

# Testing

## Framework
- {Vitest | Jest | pytest | go test | …}

## Layout
- Tests live at: {co-located | tests/ | __tests__/}
- File pattern: `*.test.ts` / `*.spec.ts` / `test_*.py` / …

## Test types in use
- Unit: {…}
- Integration: {…}
- E2E: {Playwright | Cypress | none}

## Fixtures
- {Location, pattern, factories}

## Coverage
- Tool: {…}
- Target: {if specified}
- Current: {if known}

## CI gates
- {Tests must pass | typecheck | lint | …}
- Pipeline at: {.github/workflows/… | .gitlab-ci.yml | …}
```

### CONCERNS.md template

```markdown
---
…
focus: concerns
---

# Concerns

A read of the codebase's pain points. Not a roadmap — just observations that any future work should be aware of.

## Tech debt
- {Location} — {what's wrong; why it matters; rough effort to fix}

## Suspicious patterns
- {Pattern} — {where; why it looks off}

## Security smells
- {smell} — {where; severity guess}

## Hot spots
- {Files with frequent churn or many TODOs}

## Missing or outdated
- {Tests, docs, lockfile, …}
- {Deprecated dependencies}

## Inconsistencies
- {Two ways of doing the same thing, e.g. mixed routing patterns}
```

## Migration details

### From GSD (`.planning/codebase/`)

GSD already produces the 7-file output format Do-it uses. Migration is essentially a copy:

```bash
cp -r .planning/codebase/* .do-it/codebase/
```

Add `migrated_from: gsd` to each file's frontmatter.

### From Superpowers (`docs/superpowers/specs/` + `docs/superpowers/plans/`)

Each Superpowers spec at `docs/superpowers/specs/YYYY-MM-DD-<topic>-design.md` becomes:

1. **Infer domain** from the spec's title and content (auth, billing, search, etc.).
2. Convert the design.md into a Do-it spec at `.do-it/specs/<domain>/spec.md` using the OpenSpec format (Requirement / Scenario / SHALL).
3. If the spec covers multiple domains, split it into multiple files.

Each Superpowers plan at `docs/superpowers/plans/YYYY-MM-DD-<feature>.md` becomes:

1. A change folder at `.do-it/changes/<YYYY-MM-DD-feature-slug>/`.
2. `proposal.md` derived from the plan's header + "Why" section.
3. `tasks.md` from the plan's checkbox tasks.
4. `design.md` if the plan included design rationale.
5. `specs/<domain>/spec.md` as a delta describing what this plan adds.

### From Ralph Loop v0.1 (`.do-it/plan.json`)

For each story:

- `passes: true` → archived change at `.do-it/changes/archive/<built_at-or-today>-<story-id>/`. proposal.md + tasks.md (checkmarks all checked).
- `passes: false` → open change at `.do-it/changes/<today>-<story-id>/`. proposal.md + tasks.md.

Move `.do-it/plan.json` to `.do-it/migration-backup/plan.json.bak`. Leave a note in `.do-it/progress.md`:

```
## {date} — Migration: Ralph Loop v0.1 → Do-it v0.2
{N} stories migrated; {K} as archived changes, {J} as open changes.
Original plan.json backed up to .do-it/migration-backup/.
```

## Anti-patterns

- ❌ Reading subagent output back into orchestrator context. Defeats context hygiene.
- ❌ Substituting `Explore` or `browser_subagent` for `Task`. The dispatch contract is specific.
- ❌ Deleting prior state without backup. Always copy to `.do-it/migration-backup/` first.
- ❌ Re-mapping the whole codebase on every run. Use `--refresh` and the drift markers.
- ❌ Following symlinks blindly. Glob and Grep already handle this safely; don't override.
- ❌ Writing the map and then immediately reading it back to "summarize for the user". The user can read the map themselves.

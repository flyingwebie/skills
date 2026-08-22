---
name: map-codebase
description: >
  Walk an existing codebase with parallel mapper subagents into .do-it/codebase/
  — 7 files: stack, integrations, architecture, structure, conventions, testing,
  concerns. Detects and migrates GSD, Superpowers, or Ralph Loop v0.1 state;
  optional wiki seeding follows knowledge maintenance. Run by /do-it:map.
version: 0.5.0
---

# Map Codebase — context-hygiene mapper

Build `.do-it/codebase/` so every later command reads the project instead of re-discovering it.

**The orchestrator never reads the mapped documents.** Subagents write to disk and return only paths + line counts. That keeps the main session clean for the work that follows.

## Output schema

Exactly 7 files at `.do-it/codebase/`, grouped by the focus that owns them:

| Focus | Files |
|---|---|
| tech | `STACK.md`, `INTEGRATIONS.md` |
| arch | `ARCHITECTURE.md`, `STRUCTURE.md` |
| quality | `CONVENTIONS.md`, `TESTING.md` |
| concerns | `CONCERNS.md` |

Headings, content templates, and the required frontmatter live in `${CLAUDE_PLUGIN_ROOT}/references/map-templates.md`. Pass that path to each subagent; do not read it yourself. The frontmatter carries `last_mapped_commit`, so `--refresh` detects drift cheaply.

## Process

### Step 1 — Detect prior state

| Found | Means |
|---|---|
| `.planning/codebase/*.md` | GSD |
| `docs/superpowers/specs/*.md` or `.../plans/*.md` | Superpowers |
| `.do-it/plan.json`, no `.do-it/specs/` or `.do-it/changes/` | Ralph Loop v0.1 |
| `.do-it/specs/` or `.do-it/changes/` | Current Do-it — this run is a refresh |

Prior state **and** `--migrate` (or the user's first `/do-it:map` on that project) → follow `${CLAUDE_PLUGIN_ROOT}/references/migrations.md`, then continue.

Prior state, no `--migrate` → stop and say:

> Prior planning state detected at {paths}. Run `/do-it:map --migrate` to convert, or move/delete that directory first. Refusing to overwrite.

### Step 2 — Existing map

`.do-it/codebase/` present with valid frontmatter → AskUserQuestion: **Refresh** (regenerate all 7), **Update** (only files changed since `last_mapped_commit`), **Skip** (exit).

### Step 3 — Preflight

- `Task` tool available? If not, run the focus areas sequentially in this context — same output, no parallelism. Never substitute `Explore` or `browser_subagent`.
- Read flags: `--fast`, `--focus`, `--paths`, `--refresh`.
- Sanitize every `--paths` value. Reject any containing `..`, a leading `/`, or any of `;` `` ` `` `$` `&` `|` `<` `>`. Resolve the rest relative to repo root.
- Capture `git rev-parse HEAD` for frontmatter.
- Read `subagent_concurrency` from `.do-it/specs/_meta.json` (default 4) — it caps dispatch width.

### Step 4 — Build the `PATH_SCOPE_HINT`

Passed verbatim to every subagent. `--paths`:

> Restrict Glob/Grep to these prefixes only: {p1}/ {p2}/ — files outside them are OUT OF SCOPE for this run.

`--refresh`:

> Restrict to files changed since {last_mapped_commit}: `git diff --name-only {last_mapped_commit}..HEAD`. Unchanged files are already mapped; do not re-map them.

Neither flag → empty.

### Step 5 — Dispatch

Steps 1–3 above stay here regardless. They need a human — prior-state detection, the Refresh/Update/Skip question, the migration confirmation — and a background run cannot prompt.

**Workflow branch.** On a bare `/do-it:map`, when all five hold:

1. the invocation is a one-shot interactive turn, not inside a loop;
2. the `Workflow` tool is available **and** `workflows/probe.js` has passed on this host;
3. you resolve `${CLAUDE_PLUGIN_ROOT}` to a literal absolute path;
4. any error falls straight through to the Task branch below;
5. you tell the user that a runId arrives now, and the Step 8 report on completion.

```
Workflow({ scriptPath: "<PLUGIN_ROOT>/workflows/map-codebase.js",
           args: { pluginRoot, headSha, mappedAt, scope, focus, pathScopeHint,
                   subagentConcurrency, knowledgeMaintenance, migrated, backup } })
```

Compute every value in `args` here, before the dispatch. The script has no clock and no filesystem. It buys two things the Task path cannot · a schema enforces the return shape, in place of a prose block · `CONCERNS.md` runs on a deeper tier than the manifest-reading focuses. The contract lives in `${CLAUDE_PLUGIN_ROOT}/references/workflow-dispatch.md`.

**Task branch (default, and the fallback for everything above).**

One subagent per focus. Dispatch all four **in ONE message so they run in parallel**. If `subagent_concurrency` is below 4, dispatch in parallel bands of that width and wait for each band. Every prompt carries:

1. The path to `${CLAUDE_PLUGIN_ROOT}/references/briefs/map-focus.md` — the procedure both paths share — with `${CLAUDE_PLUGIN_ROOT}` already expanded. Subagents cannot expand it.
2. Its focus and the files it owns (schema table above).
3. The `PATH_SCOPE_HINT`.
4. The path to `references/map-templates.md`, likewise expanded.
5. Frontmatter values: `last_mapped_commit`, `last_mapped_at`, `scope`, `focus`.
6. **Write the files directly to disk, then return ONLY the brief's block — path, line count, and whether the frontmatter stamped. Never include document contents in the response.**

`--fast` with `--focus` → one subagent, one focus, same contract.

### Step 6 — Stamp

Validate the frontmatter each subagent reports; if one omitted it, add it from the captured HEAD + timestamp.

### Step 7 — Optional wiki seed (brownfield only)

Resolve the effective `knowledge_maintenance`. When it is false, skip `docs/` completely and report `Wiki seed: deferred`. `.do-it/codebase/` is the build context cache. When it is true and `docs/index.md` already exists, skip. Otherwise seed from the map:

1. Copy `${CLAUDE_PLUGIN_ROOT}/references/docs-template/` into `docs/`.
2. Fill `docs/overview.md` from `ARCHITECTURE.md` + `STACK.md` — one paragraph plus links.
3. Stub `docs/entities/<module>.md` per top-level module in `STRUCTURE.md`: name, one-line role, key paths.
4. Stamp and index every seeded page; append one `bootstrap-from-map` log entry.
5. Finish when `${CLAUDE_PLUGIN_ROOT}/scripts/wiki-check.sh` reports zero findings.

### Step 8 — Report

```
Mapped {N} files into .do-it/codebase/ — {file} {L} lines, … (all 7)
Mode:     {full | fast --focus X}
Scope:    {full | paths:… | refresh from {commit}}
Migrated: {none | GSD | Superpowers | Ralph v0.1}   Backup: {path | n/a}
Wiki seed: {complete | existing | deferred}
Next: /do-it:prd to write the PRD against this map, or /do-it:do to route.
```

## Anti-patterns

- ❌ Reading subagent output back into orchestrator context.
- ❌ Dispatching the workflow from inside `/do-it:loop` or `/do-it:ralph` (`references/workflow-dispatch.md` § 6).
- ❌ Moving Steps 1–3 into the workflow. They ask a human questions a background run cannot ask, over an irreversible overwrite.
- ❌ Substituting `Explore` or `browser_subagent` for `Task`.
- ❌ Deleting prior state without a `.do-it/migration-backup/` copy first.
- ❌ Re-mapping everything when `--refresh` plus the drift markers would do.
- ❌ Reading the map back to "summarize it for the user". The user can open it.

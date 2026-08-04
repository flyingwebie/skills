# Prior-state migration — GSD, Superpowers, Ralph Loop v0.1

> Loaded by `map-codebase` Step 1, only when prior planning state is detected and the user passed `--migrate`. Ignore otherwise.

## Before touching anything

1. Report exactly what was found:

```
Found prior planning state:
- GSD: .planning/codebase/ ({N} files)
- Superpowers: docs/superpowers/ ({N} specs, {M} plans)
- Ralph Loop v0.1: .do-it/plan.json ({S} stories)
```

2. Ask the user "Migrate into Do-it's layout?" and wait. No confirmation, no migration.
3. Copy the whole prior tree to `.do-it/migration-backup/<source>/` **before the first write**. Never delete or move an original until its backup exists.
4. When done, tell the user what migrated and what did not.

## GSD — `.planning/codebase/`

GSD already emits Do-it's 7-file format. Copy, then stamp.

```bash
mkdir -p .do-it/codebase && cp -r .planning/codebase/* .do-it/codebase/
```

Add `migrated_from: gsd` to each file's frontmatter; leave the rest as-is.

## Superpowers — `docs/superpowers/`

Each spec at `docs/superpowers/specs/YYYY-MM-DD-<topic>-design.md`:

1. Infer the domain from its title and content (auth, billing, search, …).
2. Rewrite it as `.do-it/specs/<domain>/spec.md` in OpenSpec format — Requirement / Scenario / SHALL, per `${CLAUDE_PLUGIN_ROOT}/references/openspec-model.md`.
3. A spec covering several domains splits into one file per domain.

Each plan at `docs/superpowers/plans/YYYY-MM-DD-<feature>.md` becomes a change folder `.do-it/changes/<YYYY-MM-DD-feature-slug>/`:

| File | Derived from |
|---|---|
| `proposal.md` | plan header + its "Why" section |
| `tasks.md` | the plan's checkbox tasks |
| `design.md` | the plan's design rationale, if it had one |
| `specs/<domain>/spec.md` | delta describing what this plan adds |

## Ralph Loop v0.1 — `.do-it/plan.json`

Per story — `proposal.md` from title + acceptance, `tasks.md` from the acceptance criteria:

| Story | Destination |
|---|---|
| `passes: true` | `.do-it/changes/archive/<built_at or today>-<story-id>/`, every task box checked |
| `passes: false` | `.do-it/changes/<today>-<story-id>/`, open |

Then move `plan.json` to `.do-it/migration-backup/plan.json.bak` and append to `.do-it/progress.md`:

```
### Migration — Ralph v0.1 → Do-it
{date} · {N} stories · {K} archived · {J} open
plan.json backed up to .do-it/migration-backup/plan.json.bak
```

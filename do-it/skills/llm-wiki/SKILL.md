---
name: llm-wiki
description: >
  Maintain docs/ as an optional LLM Wiki. Direct Pass/Query always work;
  automatic passes run only when project knowledge maintenance enables them.
version: 0.5.0
---

# LLM Wiki — docs/ as a compounding artifact

`docs/` at project root. The LLM writes, the user reads, never the reverse. It is what a context-compacted loop reads to get back up to speed.

## Cadence

Direct `/do-it:llm-wiki` Pass or Query always runs. Automatic Passes require effective `knowledge_maintenance: true`.

Legacy `wiki_cadence` is honored when present:

| Config key | Automatic Pass |
|---|---|
| `per-feature` | once per change archive |
| `per-task` | after every task |
| `off` | never |

A new code-first project omits `wiki_cadence` and runs no automatic Pass.

## Freshness stamps

Every page carries frontmatter recording when its claims were last checked against reality:

```yaml
---
last_verified: 2026-07-25 @ a1b2c3d
---
```

Stamp the page whenever a Pass touches it **or checks it**. An unstamped page is a `wiki-check.sh` finding. The oldest stamps are the first stale-claim candidates.

## Pass — write, repair, check

Dispatch a fresh subagent with `${CLAUDE_PLUGIN_ROOT}/references/briefs/wiki-pass.md`, `{PLUGIN_ROOT}` filled with the resolved absolute path. The brief is the procedure; this list is the contract it satisfies.

1. Read `docs/index.md` first. Bootstrap `docs/` if absent (below).
2. Work from `git diff --stat <range>`, not task titles. List the entities actually touched.
3. Update or create `docs/entities/<entity>.md` per affected entity — surgical edits, never wholesale rewrites. Stamp each.
4. Create `docs/concepts/<concept>.md` only for genuinely cross-cutting topics the feature introduced. A concept page per feature is a smell.
5. Merge and dedupe pages this feature's work made overlap.
6. Run `${CLAUDE_PLUGIN_ROOT}/scripts/wiki-check.sh` and fix everything it reports — orphans, index entries with missing files, unstamped pages.
7. Fix what the script cannot see: contradictions, stale claims (code gone at HEAD), missing cross-refs.
8. Update `docs/index.md`; update `docs/overview.md` if the feature shifted the one-paragraph summary.
9. Append exactly one `docs/log.md` entry.

Done when `wiki-check.sh` **reports** zero findings (it always exits 0 — read its output) and the log entry is appended. Findings are fixed, never filed.

## Query — a project-knowledge question

1. `docs/index.md` first. Always.
2. Drill into the linked pages that match.
3. When the answer needs synthesis across pages, do that synthesis. File it back as `docs/synthesis/<topic>.md`, stamped, so the next query costs less.

Do not grep the raw source when the wiki holds the answer. One exception: `last_verified` is older than the last commit that touched that entity. Then check against the source, and stamp it again.

## Page types

| Type | Path | Holds |
|---|---|---|
| Overview | `docs/overview.md` | one paragraph + links |
| Entity | `docs/entities/<name>.md` | one module, service, table, or abstraction |
| Concept | `docs/concepts/<name>.md` | one cross-cutting topic; `lessons.md` is owned by `/do-it:retrospect` |
| Synthesis | `docs/synthesis/<topic>.md` | cross-page reasoning worth preserving |

Formats: `references/page-types.md`, `index-format.md`, `log-format.md`.

## Bootstrap

**Greenfield** — first Pass, no `docs/` yet:

1. Copy `index.md`, `log.md`, `overview.md` from `${CLAUDE_PLUGIN_ROOT}/references/docs-template/` into `docs/`, filling overview from the PRD's section 1.
2. Create `docs/entities/`, `docs/concepts/`, `docs/synthesis/` with their template `README.md` placeholders. Mirror `.do-it/design/` to `docs/design-system/` if it exists.
3. Stamp every copied page. The templates ship unstamped, so skipping this makes the zero-findings gate unsatisfiable from day one.
4. Append `## [YYYY-MM-DD] bootstrap | docs/ initialized`.

**Brownfield** — `/do-it:map` seeds `docs/` from `.do-it/codebase/`; the first Pass builds on those stubs.

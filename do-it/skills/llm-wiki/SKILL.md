---
name: llm-wiki
description: >
  Maintain docs/ as an LLM Wiki — a compounding knowledge base the LLM writes
  and the user reads. Two operations: Pass (write + repair + verify, once per
  feature at each change archive) and Query (a project-knowledge question).
version: 0.4.0
---

# LLM Wiki — docs/ as a compounding artifact

`docs/` at project root. The LLM writes, the user reads, never the reverse. It is what a context-compacted loop reads to get back up to speed.

## Cadence

`_meta.json.wiki_cadence`, default `per-feature`:

| Setting | Pass runs | Wiki lags code by |
|---|---|---|
| `per-feature` (default) | once per change archive, scoped to the whole feature diff | ≤ 1 feature |
| `per-task` | after every task | ≤ 1 task |
| `off` | never automatically | until you ask |

## Freshness stamps

Every page carries frontmatter recording when its claims were last checked against reality:

```yaml
---
last_verified: 2026-07-25 @ a1b2c3d
---
```

Stamp whenever a Pass touches **or verifies** the page. Unstamped is a `wiki-check.sh` finding; the oldest stamps are the highest-priority stale-claim candidates.

## Pass — write, repair, verify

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
3. If the answer requires synthesis across pages, do it and file it back as `docs/synthesis/<topic>.md`, stamped, so the next query is cheaper.

Don't grep raw source when the wiki has the answer. Exception: `last_verified` is older than the last commit touching that entity — verify against source, then re-stamp.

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

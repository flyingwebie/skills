---
name: llm-wiki
description: >
  Maintain the project's docs/ directory as an LLM Wiki — a persistent,
  compounding knowledge base owned by the LLM, read by the user. Two operations:
  Pass (write + repair, once per feature by default) and Query (when asked).
  Triggered automatically at each change archive by /do-it:build and the Ralph
  loop; the Query op runs whenever someone asks a project-knowledge question.
version: 0.3.0
---

# LLM Wiki — docs/ as a compounding artifact

A **persistent, compounding knowledge base** about the project. Lives at `docs/` (project root). The LLM writes; the user reads.

Borrowed from [Karpathy's LLM Wiki gist](https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f) — the core insight is that LLMs should not re-derive context from raw sources every query. Instead, the LLM **incrementally builds and maintains** a wiki of structured markdown pages, then queries it (and updates it) on every interaction.

## The three layers

| Layer | What it is | Who writes | Who reads |
|---|---|---|---|
| **Raw sources** | The codebase, the PRD, the change folders | Humans + Do-it build steps | LLM only |
| **The wiki** | `docs/` | LLM (Do-it maintains it) | User reads, LLM also reads as primary context |
| **The schema** | `CLAUDE.md` at project root + `references/index-format.md`, `log-format.md`, `page-types.md` in this skill | Plugin author (you) + project setup | LLM follows |

## Cadence (v0.10)

`_meta.json.wiki_cadence`, default **`per-feature`**:

| Setting | When the Pass runs | Wiki lags code by |
|---|---|---|
| `per-feature` (default) | once, at each change archive, scoped to the whole feature diff | ≤ 1 feature |
| `per-task` | after every task | ≤ 1 task |
| `off` | never automatically | until you ask |

Pre-0.10 this was three operations — a light Ingest per task, a heavier Consolidate per archive, and a Lint subagent whose findings were written to `review.md` for the *next* task's Ingest to fix. That round-trip cost a subagent per task and routinely left findings unfixed when a feature ended. There is now **one Pass** that writes, repairs, and verifies in a single dispatch.

Reason to keep it on: `docs/` is what a context-compacted loop reads to get back up to speed. Turning it off makes later iterations more expensive, not cheaper.

## Freshness stamps (every page, always)

Every wiki page carries frontmatter recording when its claims were last checked against reality:

```yaml
---
last_verified: 2026-07-25 @ a1b2c3d
---
```

Stamp (or re-stamp) it whenever a Pass touches **or verifies** the page — mirror of map-codebase's `last_mapped_commit`. An unstamped page is a `wiki-check.sh` finding, and the oldest stamps are the highest-priority stale-claim candidates.

## The two operations

### 1. Pass — write, repair, verify (once per feature by default)

Dispatched as a **fresh subagent** with the brief at `${CLAUDE_PLUGIN_ROOT}/references/briefs/wiki-pass.md`, `{PLUGIN_ROOT}` filled with the resolved absolute path. The brief is the procedure; this section is the contract it satisfies.

What one Pass does, in order:

1. Read `docs/index.md` — always first. Bootstrap `docs/` if absent (below).
2. Work from the **diff**, not the task titles: identify the entities actually touched.
3. Update or create `docs/entities/<entity>.md` per affected entity — surgical edits, never wholesale rewrites. Stamp each.
4. Create `docs/concepts/<concept>.md` for genuinely cross-cutting topics the feature introduced. A concept page per feature is a smell.
5. Merge and dedupe pages that overlap after this feature's work.
6. Run `${CLAUDE_PLUGIN_ROOT}/scripts/wiki-check.sh` and **fix** everything it reports — orphans, index entries with missing files, unstamped pages.
7. Apply the judgment checks the script cannot, and fix them in place:
   - **Contradictions** — one page claims X while another claims not-X.
   - **Stale claims** — a page describes code that no longer exists at HEAD.
   - **Missing cross-refs** — an entity page names a concept without linking to its page.
8. Update `docs/index.md`, and `docs/overview.md` if the feature shifted the one-paragraph summary.
9. Append exactly **one** `docs/log.md` entry for the pass.

**Pass is done when** `wiki-check.sh` exits with zero findings and the log entry is appended.

**Findings are fixed, never filed.** Nothing downstream reads a `review.md` any more.

### 2. Query — when the user asks a project-knowledge question

Order of reads:

1. `docs/index.md` first. Always.
2. Drill into the linked pages that match.
3. If the answer requires synthesis across multiple pages, do it — and **file the synthesis back as a new wiki page** (`docs/synthesis/<topic>.md`, stamped) so the next query is cheaper.

Don't grep raw source when the wiki has the answer. The wiki exists so you don't. (Exception: the page's `last_verified` stamp is older than the last commit touching that entity — then verify against source and re-stamp.)

## The two critical files

### `docs/index.md` — read first, always

A catalog of every page in the wiki. One line per page, organized by category. Updated on every Pass.

See `references/index-format.md` for the exact format.

### `docs/log.md` — chronological, append-only

Every pass, retrospective, and significant query gets a log entry. Prefix format `## [YYYY-MM-DD] <op> | <title>` so `grep "^## \[" docs/log.md | tail -10` shows the last 10 events.

See `references/log-format.md` for the exact format.

## Page types

There are four primary page types in `docs/`:

- **Overview** — `docs/overview.md`. One paragraph + links.
- **Entity** — `docs/entities/<name>.md`. One module, service, table, or significant abstraction per page.
- **Concept** — `docs/concepts/<name>.md`. One cross-cutting concept per page (auth, caching, error handling, etc.). `concepts/lessons.md` is the failure-pattern catalog owned by `/do-it:retrospect`.
- **Comparison/synthesis** — `docs/synthesis/<topic>.md`. Created when a query requires cross-page reasoning that's worth preserving.

See `references/page-types.md` for templates.

## Maintenance philosophy

From Karpathy:

> The human's job is to curate sources, direct the analysis, ask good questions. The LLM's job is everything else.

In Do-it terms:

- **Curate sources** = write the PRD, propose changes, accept/reject reviews.
- **Direct the analysis** = run commands, react to surfaced issues.
- **Ask good questions** = use the wiki as a knowledge base in subsequent conversations.
- **Everything else** = Do-it's job: maintain the wiki at every feature boundary, and on query.

The user should **never** be asked to write docs/. If they want to, they can — but the LLM owns it, and on the next Pass the LLM will reconcile.

## Bootstrap

**Greenfield** — when the first Pass runs and `docs/` doesn't exist yet:

1. Copy `${CLAUDE_PLUGIN_ROOT}/references/docs-template/index.md` to `docs/index.md`.
2. Copy `references/docs-template/log.md` to `docs/log.md`.
3. Copy `references/docs-template/overview.md` to `docs/overview.md`, filling in from the PRD's section 1.
4. Create `docs/entities/`, `docs/concepts/`, and `docs/synthesis/` with their `README.md` placeholders from the template dir.
5. If `.do-it/design/` exists, copy a mirror to `docs/design-system/`.
6. **Stamp every copied page** with `last_verified: <date> @ <short-sha>` frontmatter (the templates ship without it). An unstamped page is a `wiki-check.sh` finding, so skipping this makes the Pass's "zero findings" gate unsatisfiable from day one.
7. Append a log entry: `## [YYYY-MM-DD] bootstrap | docs/ initialized`.

**Brownfield** — `/do-it:map` seeds `docs/` from `.do-it/codebase/` when no wiki exists (see map-codebase's "Seed the wiki" step); the first Pass then builds on those stubs instead of an empty shell.

## Anti-patterns

- ❌ Asking the user to write to `docs/`. The wiki is LLM-owned.
- ❌ Rewriting an entity page when a surgical edit would do.
- ❌ Documenting what the tasks said instead of what the diff did.
- ❌ Reporting a wiki finding instead of fixing it. There is no consumer for findings any more.
- ❌ Skipping the Pass at a change archive. At per-feature cadence, that archive *is* the only scheduled write.
- ❌ Touching a page without re-stamping `last_verified`.
- ❌ Grepping source when `docs/` has a fresh answer.
- ❌ Letting `docs/index.md` go stale. It's the entry point; if it's wrong, the whole wiki is wrong.
- ❌ Editing `docs/log.md` non-append-only. The log is history.

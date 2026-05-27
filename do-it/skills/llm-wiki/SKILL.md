---
name: llm-wiki
description: >
  Maintain the project's docs/ directory as an LLM Wiki — a persistent,
  compounding knowledge base owned by the LLM, read by the user. Three
  operations: Ingest (after build), Query (when asked), Lint (during review).
  Triggered automatically by /do-it:build and /do-it:review.
version: 0.1.0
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

## The three operations

### 1. Ingest — runs after every successful `/do-it:build`

Read `references/index-format.md` and `references/log-format.md` and `references/page-types.md` before performing the operation.

When a build completes (change archived, spec merged), ingest the new knowledge:

1. **Read `docs/index.md`** to know what pages exist and what's covered.
2. **Identify affected entity pages** from the change's `tasks.md` and the files actually touched (git diff against the previous head).
3. **For each affected entity:**
   - If a page exists at `docs/entities/<entity>.md`, update it. Don't rewrite — surgical edits.
   - If no page exists, create one using the entity page template (`page-types.md`).
4. **For each new concept** (cross-cutting topic that emerged), create `docs/concepts/<concept>.md` if it would be useful to a future reader.
5. **Update `docs/index.md`** — add new pages, update one-line summaries for changed pages.
6. **Append to `docs/log.md`:**
   ```
   ## [YYYY-MM-DD] ingest | {Change title}
   - Pages updated: {list}
   - Pages created: {list}
   - Key facts captured: {1-3 bullet lines}
   ```
7. **Update `docs/overview.md`** if the change shifts the one-paragraph project summary.

### 2. Query — runs when the user asks a project-knowledge question

Order of reads:

1. `docs/index.md` first. Always.
2. Drill into the linked pages that match.
3. If the answer requires synthesis across multiple pages, do it — and **file the synthesis back as a new wiki page** (or update an existing concept page) so the next query is cheaper.

Don't grep raw source when the wiki has the answer. The wiki exists so you don't.

### 3. Lint — runs during every `/do-it:review`

Health-check the wiki:

- **Contradictions** — does any page claim X while another claims not-X?
- **Stale claims** — does any entity page describe code that no longer exists? (Check against git.)
- **Orphan pages** — is any page not linked from `index.md`?
- **Missing cross-refs** — does an entity page mention a concept without linking to its page?
- **Data gaps** — is `index.md` missing pages that the directory tree shows exist?

For each issue, **propose a fix in the review notes** (write to `.do-it/changes/<id>/review.md`). Don't fix during lint — fixes happen via the next build's ingest step.

## The two critical files

### `docs/index.md` — read first, always

A catalog of every page in the wiki. One line per page. Organized by category. Updated on every Ingest.

See `references/index-format.md` for the exact format.

### `docs/log.md` — chronological, append-only

Every ingest, every lint pass, every significant query gets a log entry. Prefix format `## [YYYY-MM-DD] <op> | <title>` so `grep "^## \[" docs/log.md | tail -10` shows the last 10 events.

See `references/log-format.md` for the exact format.

## Page types

There are four primary page types in `docs/`:

- **Overview** — `docs/overview.md`. One paragraph + links.
- **Entity** — `docs/entities/<name>.md`. One module, service, table, or significant abstraction per page.
- **Concept** — `docs/concepts/<name>.md`. One cross-cutting concept per page (auth, caching, error handling, etc.).
- **Comparison/synthesis** — `docs/synthesis/<topic>.md`. Created when a query requires cross-page reasoning that's worth preserving.

See `references/page-types.md` for templates.

## Maintenance philosophy

From Karpathy:

> The human's job is to curate sources, direct the analysis, ask good questions. The LLM's job is everything else.

In Do-it terms:

- **Curate sources** = write the PRD, propose changes, accept/reject reviews.
- **Direct the analysis** = run commands, react to surfaced issues.
- **Ask good questions** = use the wiki as a knowledge base in subsequent conversations.
- **Everything else** = Do-it's job: maintain the wiki on every build, review, and query.

The user should **never** be asked to write docs/. If they want to, they can — but the LLM owns it, and on the next Ingest the LLM will reconcile.

## Bootstrap (first build of a project)

When `/do-it:build` runs for the first time and `docs/` doesn't exist yet, the LLM Wiki skill bootstraps it:

1. Copy `${CLAUDE_PLUGIN_ROOT}/references/docs-template/index.md` to `docs/index.md`.
2. Copy `references/docs-template/log.md` to `docs/log.md`.
3. Copy `references/docs-template/overview.md` to `docs/overview.md`, filling in from the PRD's section 1.
4. Create empty `docs/entities/` and `docs/concepts/` directories with `README.md` placeholders.
5. If `.do-it/design/` exists, copy a mirror to `docs/design-system/`.
6. Append a log entry: `## [YYYY-MM-DD] bootstrap | docs/ initialized`.

## Anti-patterns

- ❌ Asking the user to write to `docs/`. The wiki is LLM-owned.
- ❌ Rewriting an entity page when a surgical edit would do.
- ❌ Skipping the Ingest step after a build. The wiki must compound or it stops being useful.
- ❌ Grepping source when `docs/` has the answer.
- ❌ Letting `docs/index.md` go stale. It's the entry point; if it's wrong, the whole wiki is wrong.
- ❌ Editing `docs/log.md` non-append-only. The log is history.

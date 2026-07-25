---
name: llm-wiki
description: >
  Maintain the project's docs/ directory as an LLM Wiki — a persistent,
  compounding knowledge base owned by the LLM, read by the user. Four
  operations: Ingest (per task), Consolidate (per change archive), Query
  (when asked), Lint (during review). Triggered automatically by
  /do-it:build, /do-it:review, and the archive step.
version: 0.2.0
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

## Freshness stamps (every page, always)

Every wiki page carries frontmatter recording when its claims were last checked against reality:

```yaml
---
last_verified: 2026-07-25 @ a1b2c3d
---
```

Stamp (or re-stamp) it whenever Ingest or Consolidate touches **or verifies** the page — mirror of map-codebase's `last_mapped_commit`. Lint treats the oldest (or missing) stamps as the highest-priority stale-claim candidates. Pages from before v0.9.0 have no stamp; they get one the first time an operation touches them.

## The four operations

### 1. Ingest — runs after EVERY task (light)

Read `references/index-format.md`, `references/log-format.md`, and `references/page-types.md` before the first Ingest of a session. A worked example lives in `references/ingest-example.md`.

Granularity: **per task**, not per change — the wiki may never lag the code by more than one task. Keep it light: touch what the task touched, nothing more. The heavier merge work belongs to Consolidate.

0. **Read the current change's `review.md`** (if it exists). Fix every wiki-lint finding listed there first, and check it off in that file. This is the Lint→Ingest feedback loop — findings that nobody reads are findings that never get fixed.
1. **Read `docs/index.md`** to know what pages exist and what's covered.
2. **Identify affected entity pages** from the task's entry in `tasks.md` and the files actually touched (git diff of the task's commit).
3. **For each affected entity:**
   - If a page exists at `docs/entities/<entity>.md`, update it. Don't rewrite — surgical edits.
   - If no page exists, create one using the entity page template (`page-types.md`).
   - Stamp `last_verified` with today + the task's short SHA.
4. **For each new concept** (cross-cutting topic that emerged), create `docs/concepts/<concept>.md` if it would be useful to a future reader. Stamp it.
5. **Update `docs/index.md`** — add new pages, update one-line summaries for changed pages.
6. **Append to `docs/log.md`:**
   ```
   ## [YYYY-MM-DD] ingest | {change-id}/{task-id} {task title}
   - Pages updated: {list}
   - Pages created: {list}
   - Key facts captured: {1-3 bullet lines}
   ```
7. **Update `docs/overview.md`** only if the task shifts the one-paragraph project summary (rare per-task; common per-change).

**Ingest is done when** (verify, don't assume):
- [ ] every page created/updated this Ingest is listed in `index.md`
- [ ] every touched page carries a fresh `last_verified` stamp
- [ ] the `log.md` entry is appended
- [ ] no page was created outside `entities/`, `concepts/`, `synthesis/`, `design-system/`
- [ ] every `review.md` finding is either fixed-and-checked-off or explicitly deferred with a reason

### 2. Consolidate — runs at every change archive (heavier)

Per-task Ingest optimizes for freshness and accumulates small debts; Consolidate pays them when the change ships (build-loop Step 7 / the contract's PASS-archive branch, alongside `retrospect`):

1. **Merge/dedupe** — pages that grew overlapping content during the change get folded; a synthesis page that superseded a concept page absorbs it (leave a one-line pointer, delete on the next Consolidate).
2. **Fix orphans and gaps** — run `${CLAUDE_PLUGIN_ROOT}/scripts/wiki-check.sh`; repair everything it reports (orphan pages, index entries with missing files, unstamped pages).
3. **Verify the change's claims** — re-read the pages touched during this change against the final merged code; re-stamp `last_verified` with the archive commit.
4. **Update `overview.md`** for the shipped change.
5. **Log it:** `## [YYYY-MM-DD] consolidate | {change-id}` with pages merged/repaired.

**Consolidate is done when** `wiki-check.sh` exits with zero findings and the log entry is appended.

### 3. Query — runs when the user asks a project-knowledge question

Order of reads:

1. `docs/index.md` first. Always.
2. Drill into the linked pages that match.
3. If the answer requires synthesis across multiple pages, do it — and **file the synthesis back as a new wiki page** (`docs/synthesis/<topic>.md`, stamped) so the next query is cheaper.

Don't grep raw source when the wiki has the answer. The wiki exists so you don't. (Exception: the page's `last_verified` stamp is older than the last commit touching that entity — then verify against source and re-stamp.)

### 4. Lint — runs during every `/do-it:review`

Dispatched as a fresh subagent with the brief at `${CLAUDE_PLUGIN_ROOT}/references/briefs/wiki-lint.md`. Deterministic checks (orphans, index gaps, missing stamps) come from `scripts/wiki-check.sh`; the subagent adds the judgment checks:

- **Contradictions** — does any page claim X while another claims not-X?
- **Stale claims** — does any entity page describe code that no longer exists? Prioritize oldest/missing `last_verified` stamps.
- **Missing cross-refs** — does an entity page mention a concept without linking to its page?

For each issue, **propose a fix in the review notes** (write to `.do-it/changes/<id>/review.md`). Don't fix during lint — the next Ingest's Step 0 reads that file and fixes them.

## The two critical files

### `docs/index.md` — read first, always

A catalog of every page in the wiki. One line per page. Organized by category. Updated on every Ingest.

See `references/index-format.md` for the exact format.

### `docs/log.md` — chronological, append-only

Every ingest, consolidate, lint pass, and significant query gets a log entry. Prefix format `## [YYYY-MM-DD] <op> | <title>` so `grep "^## \[" docs/log.md | tail -10` shows the last 10 events.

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
- **Everything else** = Do-it's job: maintain the wiki on every task, archive, review, and query.

The user should **never** be asked to write docs/. If they want to, they can — but the LLM owns it, and on the next Ingest the LLM will reconcile.

## Bootstrap

**Greenfield** — when `/do-it:build` runs for the first time and `docs/` doesn't exist yet:

1. Copy `${CLAUDE_PLUGIN_ROOT}/references/docs-template/index.md` to `docs/index.md`.
2. Copy `references/docs-template/log.md` to `docs/log.md`.
3. Copy `references/docs-template/overview.md` to `docs/overview.md`, filling in from the PRD's section 1.
4. Create `docs/entities/`, `docs/concepts/`, and `docs/synthesis/` with their `README.md` placeholders from the template dir.
5. If `.do-it/design/` exists, copy a mirror to `docs/design-system/`.
6. **Stamp every copied page** with `last_verified: <date> @ <short-sha>` frontmatter (the templates ship without it). An unstamped page is a `wiki-check.sh` finding, so skipping this makes Consolidate's "zero findings" gate unsatisfiable from day one.
7. Append a log entry: `## [YYYY-MM-DD] bootstrap | docs/ initialized`.

**Brownfield** — `/do-it:map` seeds `docs/` from `.do-it/codebase/` when no wiki exists (see map-codebase's "Seed the wiki" step); the first Ingest then builds on those stubs instead of an empty shell.

## Anti-patterns

- ❌ Asking the user to write to `docs/`. The wiki is LLM-owned.
- ❌ Rewriting an entity page when a surgical edit would do.
- ❌ Skipping Ingest after a task, or Consolidate after an archive. The wiki must compound or it stops being useful.
- ❌ Ignoring `review.md` findings at Ingest Step 0 — that silently breaks the Lint→Ingest loop.
- ❌ Touching a page without re-stamping `last_verified`.
- ❌ Grepping source when `docs/` has a fresh answer.
- ❌ Letting `docs/index.md` go stale. It's the entry point; if it's wrong, the whole wiki is wrong.
- ❌ Editing `docs/log.md` non-append-only. The log is history.

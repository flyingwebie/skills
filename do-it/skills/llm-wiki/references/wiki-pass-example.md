# Worked example — one feature wiki pass, end to end

Feature just archived: `F3-job-tracking`, 4 tasks, branch `feat/F3-job-tracking`, diff range `main..7d10e4b`. `wiki_cadence: per-feature`, so this is the single docs write for the whole change.

## 1. index.md first

Read it. It lists `entities/jobs-api.md`, `entities/job-model.md`, `concepts/pagination.md`, and eleven others. Nothing about idempotency yet.

## 2. Entities from the diff — not from the task titles

```bash
git diff --stat main..7d10e4b
```

→ `src/api/jobs.ts`, `src/api/jobs.test.ts`, `src/db/schema/jobs.ts`, `src/hooks/useJobs.ts`, `src/components/JobList.tsx`.

Two entities are actually affected: the **jobs API** and the **job model**. (T3's title said "wire the list screen", but the diff shows it only touched the hook — so no new entity page for the component.)

## 3. Surgical edits, then stamp

`docs/entities/jobs-api.md` exists → add the two new endpoint rows, nothing else:

```markdown
---
last_verified: 2026-07-25 @ 7d10e4b
---
# Jobs API
...
| POST | /api/jobs | create a job; 422 on missing title | `src/api/jobs.ts` |
| GET  | /api/jobs | paginated list, 50/page          | `src/api/jobs.ts` |
```

`docs/entities/job-model.md` gets the new `idempotency_key` column and a re-stamp.

## 4. Concepts

The feature introduced idempotency keys across all mutating endpoints — cross-cutting, and a future reader will hit it → create `docs/concepts/idempotency.md` from the concept template, stamped `2026-07-25 @ 7d10e4b`.

It did **not** introduce a new pagination approach (it reused the existing one) → no page, just a cross-ref added to `jobs-api.md`.

## 5. Merge and dedupe

`concepts/request-retries.md` (written two features ago) now says most of what `concepts/idempotency.md` says, worse. Fold it: idempotency absorbs the content, retries becomes a one-line pointer, and the next pass deletes it.

## 6. wiki-check.sh — fix, don't file

```bash
$PLUGIN_ROOT/scripts/wiki-check.sh
ORPHAN   docs/concepts/pagination.md: not linked from index.md
UNSTAMPED docs/entities/job-model.md
```

Both fixed here and now: add the pagination line to `index.md` § Concepts, stamp `job-model.md`. Re-run until it exits clean. (Pre-0.10 these went into `review.md` and waited for the next task's ingest — which never came if the feature had just ended.)

## 7. Judgment checks

- **Contradiction:** `entities/jobs-api.md` said "no pagination" while the new `GET /api/jobs` is paginated → corrected.
- **Stale:** `entities/job-model.md` described a `status` enum removed in T2 → corrected against `src/db/schema/jobs.ts`.
- **Missing cross-ref:** `jobs-api.md` mentioned idempotency without linking the new concept page → linked.

## 8. index.md and overview.md

```markdown
## Concepts
- [Idempotency](concepts/idempotency.md) — idempotency-key handling on mutating endpoints
- [Pagination](concepts/pagination.md) — cursor pagination, 50/page default
```

`overview.md` **does** change this time — job tracking is a user-visible capability, not one endpoint. One sentence added.

## 9. One log entry

```markdown
## [2026-07-25] wiki | F3-job-tracking — Job tracking
- Scope: feature, 4 tasks, 5 files (main..7d10e4b)
- Pages updated: entities/jobs-api.md, entities/job-model.md, overview.md, index.md
- Pages created: concepts/idempotency.md
- Pages merged: concepts/request-retries.md → concepts/idempotency.md (pointer left)
- Repaired: 2 (ORPHAN concepts/pagination.md, UNSTAMPED entities/job-model.md)
- Key facts captured:
  - POST /api/jobs validates title server-side (422)
  - mutating endpoints require an Idempotency-Key header
  - job list is cursor-paginated, 50/page
```

## Done-when check

- [x] `wiki-check.sh` exits clean
- [x] every touched page stamped `2026-07-25 @ 7d10e4b`
- [x] every created/updated page listed in `index.md`
- [x] nothing created outside entities/concepts/synthesis/design-system
- [x] exactly one log entry
- [x] the contradiction and the stale claim were **fixed**, not reported

## Return block

```
wiki: F3-job-tracking (feature)
pages: 4 updated, 1 created, 1 merged
repaired: 2 findings (ORPHAN, UNSTAMPED)
contradictions/stale fixed: 2 (jobs-api pagination claim; job-model status enum)
wiki-check: clean
```

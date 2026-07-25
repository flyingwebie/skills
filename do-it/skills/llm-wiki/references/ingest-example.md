# Worked example — one per-task Ingest, end to end

Task just built: `F3/T2 wire-api — POST /api/jobs endpoint + response-shape test` (commit `9f3c2ab`). The change folder has a `review.md` with one open lint finding.

## 0. review.md first

`.do-it/changes/F3-job-tracking/review.md` contains:

```
- [ ] [ORPHAN] docs/concepts/pagination.md: not linked from index.md. Fix: add under Concepts.
```

→ Add the line to `index.md` § Concepts, then tick the box:

```
- [x] [ORPHAN] docs/concepts/pagination.md: not linked from index.md. Fix: add under Concepts. ✔ fixed 2026-07-25 ingest
```

## 1–3. Entities from the diff

`git show --stat 9f3c2ab` → `src/api/jobs.ts`, `src/api/jobs.test.ts`. Affected entity: the jobs API.

`docs/entities/jobs-api.md` exists → surgical edit (add the new endpoint row, nothing else), and re-stamp:

```markdown
---
last_verified: 2026-07-25 @ 9f3c2ab
---
# Jobs API
...
| POST | /api/jobs | create a job; 422 on missing title | `src/api/jobs.ts` |
```

## 4. Concepts

The task introduced idempotency keys — cross-cutting, useful to a future reader → create `docs/concepts/idempotency.md` from the concept template, stamped `2026-07-25 @ 9f3c2ab`.

## 5. index.md

```markdown
## Concepts
- [Idempotency](concepts/idempotency.md) — idempotency-key handling on mutating endpoints
```

(jobs-api line's one-liner still accurate → untouched.)

## 6. log.md

```markdown
## [2026-07-25] ingest | F3/T2 POST /api/jobs endpoint
- Pages updated: entities/jobs-api.md, index.md
- Pages created: concepts/idempotency.md
- Key facts captured:
  - POST /api/jobs validates title server-side (422)
  - mutating endpoints now require an Idempotency-Key header
```

## 7. overview.md

Unchanged — one endpoint doesn't shift the project summary.

## Done-when check

- [x] both touched pages + new page listed in index.md
- [x] both stamped `2026-07-25 @ 9f3c2ab`
- [x] log entry appended
- [x] nothing created outside entities/concepts/synthesis/design-system
- [x] review.md finding fixed and checked off

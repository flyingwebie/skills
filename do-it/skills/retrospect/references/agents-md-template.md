# AGENTS.md template — owned, capped, structured

`AGENTS.md` (project root) is the project's cumulative tribal knowledge. Before v0.9.0 it had no owner, format, or size limit — so it was referenced everywhere and maintained nowhere. Now:

- **Owners:** the `retrospect` skill (bulk promotion, consolidation, eviction) and build-loop Step 6 (single-entry additions when a build surfaces something that meets the threshold).
- **Cap: 150 lines** (`wc -l`). Over cap → consolidate overlapping entries, then evict the least load-bearing one. Never grow past the cap "just this once".
- **Admission threshold** (replaces "generally reusable"): an entry gets in only if it **(a)** cost more than one attempt to discover, or **(b)** applies to ≥2 future tasks. **Format:** ≤2 lines, dated.
- Fixed sections, in this order. Don't invent new sections; the catch-all is "Assumptions & decisions".

```markdown
# AGENTS.md — {project name} tribal knowledge

> Owned by /do-it:retrospect + build-loop. Cap 150 lines. Entries: ≤2 lines, dated,
> admitted only if they cost >1 attempt to discover or apply to ≥2 future tasks.

## Commands & environment
<!-- non-obvious invocations, env quirks, ports, credentials *locations* (never values) -->
- (2026-07-25) `npm test -- --runInBand` — parallel runs deadlock the test DB.

## Conventions discovered
<!-- patterns the codebase follows that specs/codebase-map don't state -->

## Failure patterns — do NOT repeat
<!-- the "we tried this and it burned us" list; mirror of docs/concepts/lessons.md, terser -->

## Recurring review feedback
<!-- things Stage 2 keeps flagging — fix them pre-emptively -->

## Assumptions & decisions
<!-- assumptions made under autonomy_level: autonomous, and decisions grill resolved -->
```

Migration note: an existing free-form `AGENTS.md` is reshaped into these sections by the first `/do-it:retrospect` run — content preserved, then the threshold applies to everything new.

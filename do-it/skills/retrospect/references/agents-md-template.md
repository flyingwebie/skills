# AGENTS.md template — owned, capped, structured

Re-read every iteration; every line is permanent rent.

- **Owners:** `retrospect` (promotion, consolidation, eviction) and build-loop Step 6 (single entries). Nobody else writes it.
- **Cap: 60 lines** (`wc -l`). Over → merge overlapping entries, then evict the least load-bearing. Never "just this once".
- **The admission threshold:** an entry gets in under one condition only. **(a)** It cost more than one try to discover. **(b)** It applies to 2 or more future tasks. Keep it to 2 lines or fewer, and date it. Everything else dies unwritten.
- **Tags:** fixed, in the order below. Do not invent tags; `ASSUME` is the catch-all.

| Tag | Holds |
|---|---|
| `CMD` | non-obvious invocations, env quirks, ports, credential *locations* (never values) |
| `CONV` | patterns the codebase follows that specs and the codebase map do not state |
| `FAIL` | "tried this, it burned us" — terser mirror of `docs/concepts/lessons.md` |
| `REVIEW` | what review keeps flagging; fix pre-emptively |
| `ASSUME` | assumptions made under `autonomy_level: autonomous`; decisions the grill resolved |

Emit exactly this — no HTML comments, no added prose:

```markdown
# AGENTS.md — {project}

> Owned by /do-it:retrospect + build-loop. Cap 60 lines. Entries ≤2 lines, dated,
> admitted only if they cost >1 attempt or apply to ≥2 future tasks.

## CMD
- (2026-07-25) `npm test -- --runInBand` — parallel runs deadlock the test DB.

## CONV

## FAIL

## REVIEW

## ASSUME
```

A free-form `AGENTS.md` is reshaped into these tags by the first `/do-it:retrospect` run — content preserved, cap and threshold apply after.

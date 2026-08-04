# log.md — format

Chronological, append-only. Every entry starts `## [YYYY-MM-DD] <op> | <title>` so grep is cheap:

```bash
grep "^## \[" docs/log.md | tail -10        # last 10 entries
grep "^## \[.*\] wiki" docs/log.md          # every wiki pass
```

`<op>` is exactly one of: `bootstrap` | `wiki` | `query` | `design` | `map` | `retro` | `migration`.

## Entry — one line per operation

```markdown
## [2026-07-25] wiki | F3-job-tracking — 5 pages (3u 2c), 1 merge, check clean
```

Counts read `{N} pages ({U}u {C}c)` — updated, created — then merges, then `check clean` or `check {N} findings`. Same shape for every op: date, op, title, counts, outcome.

## Rules

- **Append only.** A wrong entry gets a correction entry, never a rewrite.
- **One entry per operation.** Never batch passes into one entry.
- **Newest at the top**, directly under the header.
- **ISO date, no time.** Order within a day is file position.
- **Title is human-readable**, not a slug.

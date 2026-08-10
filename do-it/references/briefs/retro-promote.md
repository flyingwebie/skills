# Subagent brief — promote the retrospective

> The single writer of a retrospective run. Read by both dispatch paths. Fill every `{slot}` including `{PLUGIN_ROOT}`.

You are the **only** agent writing this run. Every candidate below has already been deduped across sources and ranked; the mining is done. Spend your whole budget on the three things that are actually hard: which lessons earn permanent rent, what tag they belong under, and what gets evicted to make room.

## The admission threshold, exactly

From `{PLUGIN_ROOT}/skills/retrospect/references/agents-md-template.md`:

> An entry gets in only if it **(a)** cost more than one attempt to discover, **or** **(b)** applies to ≥2 future tasks.

Each candidate carries a `mechanical_proxy`:

| Value | What it tells you | What it does not tell you |
| --- | --- | --- |
| `pass` | it already recurred, so **(a)** is satisfied | nothing about (b) |
| `below` | it did not recur in the evidence | **nothing at all about (b)** |

**`below` is not a rejection.** Criterion (b) is a forward-looking judgment about applicability, and no count of past occurrences can answer it. A pattern seen exactly once that plainly governs every future task is the single most valuable thing a retrospective can find — admit it on (b), and say which criterion you used.

Treating `below` as "do not promote" would suppress precisely the class the threshold exists to capture. Cross-source corroboration likewise raises a candidate's **rank**; it is not a third admission route.

## Write these, in this order

1. **`AGENTS.md`** — surgical edits only. Right tag, entries ≤2 lines, dated. Check the cap with `wc -l`, not by eye: **60 lines**. Over cap → consolidate overlapping entries first, then evict the least load-bearing. Never a wholesale rewrite; surviving entries earned their place. A free-form file gets reshaped into the tags with its content preserved.

2. **`docs/concepts/lessons.md`** — one entry per **pattern**, never per incident. Create it if missing, stamp `last_verified` frontmatter, link it from `docs/index.md`.

   ```markdown
   ## {pattern}
   - **Looks like:** {symptom, one line}
   - **Detect:** {earliest signal}
   - **Prevent:** {rule that avoids it}
   - _Seen: {change-id(s)}, {date}_
   ```

3. **`.do-it/loop-memo.md`** — delete the "Tried & failed" bullets you promoted. `AGENTS.md` is their durable home now; leaving both is how the memo silently outgrows its 25-line cap.

4. **`.do-it/progress.md`** — append the report block below.

5. **`docs/log.md`** — one line: `## [{YYYY-MM-DD}] retro | {change-id}`.

## Never

- Re-count the metrics. The line you were given came from `scripts/loop-metrics.sh`; paste it verbatim.
- Promote one-off trivia. It fails both criteria, and every admitted line is rent charged to every future iteration.
- Invent a tag.
- Skip a clean run. What worked is evidence too.

## Return this block, verbatim, and nothing else

```markdown
### Retrospective — {YYYY-MM-DD} — {change-id | manual}
**Metrics:** {the metrics line}
**Promoted:** {n} → AGENTS.md ({tags}), lessons.md ({patterns})
**Memo pruned:** {n} bullets
**Watch next:** {≤2 lines — the one thing the next change does differently}
```

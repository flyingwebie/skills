---
name: retrospect
description: >
  The loop's ITERATE stage: mines progress.md verdicts, loop.log metrics, review
  findings and the memo's Tried & failed, and promotes durable lessons into
  AGENTS.md and docs/concepts/lessons.md. Auto-runs as a fresh subagent at every
  change archive; manual via /do-it:retrospect.
version: 0.2.0
---

# Retrospect — the loop learns from its own runs

Turns a run's evidence into three artifacts: an updated `AGENTS.md`, a failure-pattern catalog page, a metrics block in `progress.md`.

## Triggers

- **Automatic:** every change archive (build-loop Step 7 / contract PASS-archive branch), as a fresh `Task` subagent, **exactly once per archive**. The dispatcher MUST pass the resolved absolute plugin root in the prompt — `${CLAUDE_PLUGIN_ROOT}` does not expand inside a subagent.
- **Manual:** `/do-it:retrospect`. **Never mid-change** — a retro over half-built work promotes half-truths.

## Step 1 — Scope

Everything after the last `### Retrospective` marker in `.do-it/progress.md`; whole file if none.

## Step 2 — Metrics

```bash
<plugin-root>/scripts/loop-metrics.sh     # <plugin-root> is given in your prompt
```

Counts tasks, reviews, pass rate, REVISE/REJECT, gates, stalls, pause_keeps, iterations from `.do-it/loop.log` + `progress.md`. You interpret; you never re-count by hand. Tasks ≠ reviews — at `review_cadence: per-feature` one verdict covers a feature, so always give the denominator.

Zeros while `progress.md` clearly shows work → say so; it means blocks were written off-format (`**Verdict:** X` must start its own line; task lines must match `- [YYYY-MM-DD] <change>/<task> …`). That is itself a finding.

## Step 3 — Mine the evidence

| Source | Take |
| --- | --- |
| `progress.md` | verdicts + causes, `### Iteration` root causes, `### Needs grill` / `### Decision needed` outcomes, `<!-- last_reject_reason -->` |
| `### Review —` blocks | complaints recurring across features; tasks that kept blocking |
| `loop.log` | stall streaks, pause_keep clusters — 2 stalls on one change is a lesson even if the breaker never fired |
| `loop-memo.md` § Tried & failed | candidates the loop already distilled |

## Step 4 — Promote lessons

`references/agents-md-template.md` owns the **admission threshold**, the cap, and the tags. Apply it to every candidate.

1. **`AGENTS.md`** — surgical edits: right tag, respect the cap, consolidate or evict the least load-bearing entry when over. Never a wholesale rewrite. A free-form file gets reshaped into the tags, content preserved.
2. **`docs/concepts/lessons.md`** — one entry per *pattern*, not per incident. Create if missing, stamp `last_verified` frontmatter, link from `docs/index.md`.
3. **`.do-it/loop-memo.md`** — delete promoted "Tried & failed" bullets; AGENTS.md is the durable home.

```markdown
## {pattern}
- **Looks like:** {symptom, one line}
- **Detect:** {earliest signal}
- **Prevent:** {rule that avoids it}
- _Seen: {change-id(s)}, {date}_
```

## Step 5 — Record

Append to `.do-it/progress.md`, plus one line to `docs/log.md`: `## [{YYYY-MM-DD}] retro | {change-id}`.

```markdown
### Retrospective — {YYYY-MM-DD} — {change-id | manual}
**Metrics:** {loop-metrics.sh summary line}
**Promoted:** {n} → AGENTS.md ({tags}), lessons.md ({patterns})
**Memo pruned:** {n} bullets
**Watch next:** {≤2 lines — the one thing the next change does differently}
```

## Done when

- [ ] `### Retrospective` marker appended, with the metrics line
- [ ] Every promoted lesson passes the threshold: ≤2 lines, dated
- [ ] `AGENTS.md` within cap (`wc -l`, not eyeball); promoted bullets deleted from the memo
- [ ] `docs/log.md` appended; `lessons.md` indexed in `docs/index.md`

## Anti-patterns

- ❌ Promoting one-off trivia — fails the threshold.
- ❌ Rewriting AGENTS.md wholesale; surviving entries earned their place.
- ❌ Retro mid-change.
- ❌ Metrics by vibes — the script counts, you interpret.
- ❌ Skipping a clean run; what worked is evidence too.

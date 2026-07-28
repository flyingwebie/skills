---
name: retrospect
description: >
  The loop's ITERATE stage: mines what actually happened (progress.md verdicts,
  .do-it/loop.log metrics, review findings, the memo's Tried & failed) and promotes
  durable lessons into AGENTS.md and docs/concepts/lessons.md. Auto-runs as a fresh
  subagent at every change archive; manual via /do-it:retrospect.
version: 0.1.0
---

# Retrospect — the loop learns from its own runs

Journals that nobody mines are not memory. This skill closes the loop: after work ships, a **fresh subagent** (the thread that built the change is too invested to grade its own lessons) reads the run's evidence and turns it into three durable artifacts — updated `AGENTS.md`, a failure-pattern catalog page, and a metrics block in `progress.md`.

## Triggers

- **Automatic:** at every change archive (build-loop Step 7 / contract PASS-archive branch) — dispatched as a fresh `Task` subagent, **exactly once per archive**. The dispatcher must pass the resolved absolute plugin root in the prompt: `${CLAUDE_PLUGIN_ROOT}` does not expand inside a subagent, so the script paths below are otherwise unrunnable.
- **Manual:** `/do-it:retrospect` any time.
- Never mid-change: a retrospective over half-built work promotes half-truths.

## Process

### Step 1 — Scope

Find the last `### Retrospective` marker in `.do-it/progress.md`. Scope = everything after it (whole file if none).

### Step 2 — Compute metrics (script, not prose)

```bash
<plugin-root>/scripts/loop-metrics.sh     # <plugin-root> is given in your prompt
```

The script counts (tasks, reviews, pass rate, REVISE/REJECT counts, gates passed, stalls, pause_keeps, iterations) from `.do-it/loop.log` + `progress.md`. You interpret; you do not re-count by hand.

**Tasks and reviews are different counts now.** At the default `review_cadence: per-feature` one review verdict covers a whole feature, so `reviews` ≈ features and `tasks` comes from the one-line task entries in `progress.md`. A `pass-rate` of 50% over 2 reviews is a much stronger signal than the same number over 20 — say how many reviews it's out of.

If the script reports zeros while `progress.md` clearly shows work, say so — it means the blocks were written in a non-standard format (`**Verdict:** X` must start its own line; task lines must match `- [YYYY-MM-DD] <change>/<task> …`), which is itself a finding worth recording.

### Step 3 — Mine the evidence

Read, in scope:

- `.do-it/progress.md` — review verdicts and their causes, `### Iteration` root-cause blocks, `### Needs grill` / `### Decision needed` outcomes, `<!-- last_reject_reason -->` comments.
- `.do-it/loop.log` — stall streaks, pause_keep clusters (a run that stalls 2× on the same change is a lesson even if it never tripped the breaker).
- The `### Review —` blocks in `progress.md` — recurring reviewer complaints across features, and which tasks kept showing up as blocking.
- `.do-it/loop-memo.md` § "Tried & failed" — candidate lessons already distilled by the loop.

### Step 4 — Promote lessons

For each candidate lesson apply the **admission threshold** (this replaces "generally reusable"):

> Promote only if it **(a)** cost more than one attempt to discover, or **(b)** will apply to ≥2 future tasks. Each entry ≤2 lines, dated. One-off trivia dies here.

Then:

1. **`AGENTS.md`** — update per `references/agents-md-template.md`: right section, cap 150 lines (consolidate or evict the least-load-bearing entry when over), never a wholesale rewrite. If `AGENTS.md` is free-form (pre-0.9), reshape it into the template's sections, preserving content.
2. **`docs/concepts/lessons.md`** — the failure-pattern catalog (create from the shape below if missing). One entry per *pattern* (not per incident): what it looks like, how to detect it early, how to prevent it. Stamp `last_verified` frontmatter and link it from `docs/index.md`.
3. **`.do-it/loop-memo.md`** — delete the promoted "Tried & failed" bullets (the memo stays short; AGENTS.md is the durable home).

`docs/concepts/lessons.md` entry shape:

```markdown
## {pattern name}
- **Looks like:** {symptom in one line}
- **Detect:** {earliest observable signal}
- **Prevent:** {the rule that avoids it}
- _Seen: {change-id(s)}, {date}_
```

### Step 5 — Record

Append to `.do-it/progress.md`:

```markdown
### Retrospective — {YYYY-MM-DD} — {change-id | manual}
**Metrics:** {loop-metrics.sh summary line}
**Lessons promoted:** {n} → AGENTS.md ({sections touched}), lessons.md ({patterns added/updated})
**Memo pruned:** {n} bullets
**Watch next:** {0-2 lines — the one thing the next change should do differently}
```

And one line to `docs/log.md`: `## [{YYYY-MM-DD}] retro | {change-id}`.

## Done when (all boxes, or the retro didn't happen)

- [ ] `### Retrospective` marker appended to `progress.md` with the metrics line
- [ ] Every promoted lesson meets the admission threshold and is ≤2 lines, dated
- [ ] `AGENTS.md` ≤150 lines (`wc -l` — verify, don't eyeball)
- [ ] Promoted bullets deleted from the memo's "Tried & failed"
- [ ] `docs/log.md` entry appended; `lessons.md` indexed in `docs/index.md`

## Anti-patterns

- ❌ Promoting one-off trivia ("fixed a typo in F3") — fails the admission threshold.
- ❌ Rewriting AGENTS.md wholesale — later entries have survivors' value; edit surgically.
- ❌ Retro mid-change — wait for the archive.
- ❌ Metrics by vibes — the script counts, you interpret.
- ❌ Skipping because "the run went smoothly" — a clean run is evidence about what *works*; promote that too (per the threshold).

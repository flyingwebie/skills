---
name: review-work
description: >
  Three-stage review of the latest task built by Do-it — spec compliance,
  then quality, then wiki lint. All stages run as fresh subagents with no
  memory of how the work got built, dispatched with the shared briefs in
  references/briefs/. Triggered by /do-it:review.
version: 0.4.0
---

# Review Work — three stages, all adversarial (+ UI-first gate-passed marker)

A reviewer who watched the work get built is compromised — they defend choices instead of catching mistakes. So every review runs as a **fresh subagent** that only sees the result.

Stage 1 must pass before Stage 2 runs. Stage 3 runs on every PASS to keep the wiki honest.

## Process

### Step 0: Locate the work

If a `change-id/task-id` was passed as argument, use it. Otherwise pick the most recent checked task in the most recent open or just-archived change.

Read:
- The task entry from `tasks.md` (acceptance criteria, files touched).
- The relevant `proposal.md` and `design.md` (if present).
- The relevant spec excerpt from `.do-it/specs/<domain>/spec.md`.
- The latest commit (software) or the artifact (generic).
- The recent `progress.md` block for this task.

### Stage 1 — Spec compliance

Dispatch a fresh subagent via `Task`, using the shared brief at
`${CLAUDE_PLUGIN_ROOT}/references/briefs/review-spec-compliance.md` — read it, fill every `{slot}` (change-id, task, acceptance criteria verbatim, spec excerpt), and send it as the subagent's whole prompt. The brief carries the checks, the output format, and the verdict rules (PASS / REVISE / REJECT); this file stays the single source only for what happens *between* stages.

If Stage 1 verdict is REJECT, skip Stage 2 and Stage 3. Go straight to "Record verdict".

### Stage 2 — Quality

If Stage 1 returned PASS or REVISE, dispatch a second fresh subagent with the shared brief at
`${CLAUDE_PLUGIN_ROOT}/references/briefs/review-quality.md`, slots filled (change-id, task, files changed). The brief carries the software/generic checklists, output format, and verdict rules.

### Stage 3 — Wiki lint

Only runs if both Stage 1 and Stage 2 returned PASS or REVISE.

Apply the `llm-wiki` skill's **Lint operation**: dispatch a fresh subagent with the shared brief at
`${CLAUDE_PLUGIN_ROOT}/references/briefs/wiki-lint.md`, **filling its `{PLUGIN_ROOT}` slot with the resolved absolute plugin path** (subagents can't expand the env var; an unfilled path makes `wiki-check.sh` silently fail). It runs the deterministic checks first, then judges contradictions/staleness/cross-refs.

Wiki lint does NOT block the verdict. It records issues to be fixed by the next build's Ingest step (Ingest Step 0 reads them from `review.md`).

### Step 3: Combine verdicts (Stages 1 & 2)

| Stage 1 | Stage 2 | Final  |
| ------- | ------- | ------ |
| REJECT  | (skipped) | **REJECT** |
| PASS    | PASS    | **PASS**   |
| PASS    | REVISE  | **REVISE** |
| PASS    | REJECT  | **REJECT** |
| REVISE  | PASS    | **REVISE** |
| REVISE  | REVISE  | **REVISE** |
| REVISE  | REJECT  | **REJECT** |

### Step 4: Record verdict

Append to `.do-it/progress.md`:

```markdown
### Review — {change-id}/{task-id}: {task title}
**Verdict:** {PASS | REVISE | REJECT}

**Stage 1 — Spec compliance**
{paste subagent output}

**Stage 2 — Quality**
{paste subagent output, or "skipped due to Stage 1 REJECT"}

**Stage 3 — Wiki lint**
{paste subagent output, or "skipped"}

**Action**
- PASS  → continue building this change, or archive if last task
- REVISE → run /do-it:iterate
- REJECT → task uncheck'd; next /do-it:build will redo it with reject reason in context
```

Also write the wiki-lint findings (if any) to `.do-it/changes/<change-id>/review.md` so the next Ingest can address them.

For **REJECT**: re-open the task in `tasks.md` (uncheck the box, add `<!-- last_reject_reason: top 3 issues -->`).

For **REVISE**: leave task checked, but the `/do-it:iterate` step will read this review's notes.

For **PASS**: no task state change. The next `/do-it:build` will continue the change.

### Step 4b: UI-first gate — write the gate-passed marker (NEW in v0.3)

If the change being reviewed has a UI-first review gate (`─── UI-first review gate ───` line in `tasks.md`) AND every `ui-*` task is checked AND the combined verdict is **PASS**, then **add the gate-passed comment** to `tasks.md` immediately below the gate line:

```markdown
─── UI-first review gate ───
<!-- gate-passed: {YYYY-MM-DD} -->
[ ] T6 data-schema    ...
```

This is the **only** place this comment may be written. Build-loop and the autonomous runner check for it; without it, no `data-*`, `wire-*`, or `logic` task can be started.

If the verdict is **REVISE** or **REJECT**, do NOT write the gate-passed marker. The gate stays closed until a future review returns PASS.

### Step 5: Report

```
Review {change-id}/{task-id}: {VERDICT}
Stage 1: {pass/revise/reject} — {N} criteria checked
Stage 2: {pass/revise/reject} — {M} issues found ({BLOCKERs}, {MAJORs}, {MINORs})
Stage 3: {clean/issues} — {K} wiki issues (queued for next ingest)

Next: {iterate | rebuild this task | continue this change | archive change}
```

## Why fresh subagents

Lifted from obra/superpowers `subagent-driven-development`. The main agent's context is poisoned by "the reasoning for why this was built this way". Subagents that open cold and read only the spec + result will catch what the main agent rationalizes past.

## Anti-patterns

- ❌ Reviewing without dispatching subagents. The main session's context biases review.
- ❌ Running Stage 2 when Stage 1 REJECT'd. If it doesn't meet the spec, quality of the wrong thing doesn't matter.
- ❌ Soft verdicts ("mostly passes", "looks fine"). Use PASS/REVISE/REJECT only.
- ❌ Letting the builder rationalize past the verdict. The reviewer's verdict stands.
- ❌ Skipping review "because the build went smoothly". The whole point is that builders are biased.
- ❌ Skipping Stage 3 (wiki lint). Stale docs are worse than no docs.

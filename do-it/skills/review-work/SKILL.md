---
name: review-work
description: >
  Adversarial review of a completed FEATURE (default) or a single task — spec
  compliance and quality+security as two fresh subagents in parallel, dispatched
  with the briefs in references/briefs/. Used by /do-it:review, and by build-loop
  before a change is archived.
version: 0.6.0
---

# Review Work — two stages, in parallel, once per feature

Both stages run as **fresh subagents** seeing only the result — a reviewer who watched the build defends choices. Default scope is the **feature**, reviewed once right before archive: the only scope that catches coherence, regression, and cross-task duplication.

## Scope

| Invocation | Scope |
| --- | --- |
| `/do-it:review [<change-id>]` | that change, whole (default: latest open) |
| `/do-it:review <change-id>/<task-id>` | one task — escape hatch, always available |
| build-loop Step 7 | the change being archived |
| build-loop Step 6 under `review_cadence: per-task` | the task just built |

`review_cadence: off` disables the automatic call only.

## Step 0 — resolve locators, do not pre-read the evidence

Each subagent reads what it needs itself. Resolve only `{change-id}`, `{scope}`, `{base}` (`git merge-base <base-branch> HEAD`, or the task's commit sha), `{domain}` (subdir under `.do-it/specs/`), `{PLUGIN_ROOT}` (absolute — subagents cannot expand it).

Never paste `tasks.md`, `proposal.md`, spec text, or diffs into a brief.

## Step 1 — dispatch both stages in ONE message

`${CLAUDE_PLUGIN_ROOT}/references/briefs/` → `review-spec-compliance.md` (Stage 1) and `review-quality.md` (Stage 2). Independent: Stage 2 never needs Stage 1's verdict. No wiki stage — the archive wiki pass finds *and* fixes in one dispatch.

## Step 2 — combine

Final verdict = **the worse of the two**. REJECT > REVISE > PASS. Blocking tasks = union of what both stages named; only those reopen.

## Step 3 — record

Apply the findings, then **discard the reviewer output** — never paste it into `progress.md`, which is re-read every iteration forever.

Append exactly this. `**Verdict:** X` MUST start its own line: `scripts/loop-metrics.sh` greps it anchored at line start, so anything before it makes every metric read zero.

```markdown
### Review — {change-id}{/task-id}: {title}
**Verdict:** {PASS | REVISE | REJECT}
**Blocking tasks:** {ids or "-"}
{scope} · spec {N}/{M} criteria · quality {B} blockers, {J} major, {I} minor · security {clean | N findings}
```

- **PASS** — no task state change; archive (build-loop Step 7b).
- **REVISE** — boxes stay checked; `/do-it:iterate`, then **re-review**. Two consecutive REVISEs on one feature → stop, `/do-it:grill`.
- **REJECT** — uncheck the blocking tasks only, each with `<!-- last_reject_reason: top 3 issues -->`; `/do-it:grill` before rebuilding.

**Gate marker.** Only when invoked directly at a `─── UI-first review gate ───` whose `ui-*` tasks are all checked and whose marker is missing: on PASS write `<!-- gate-passed: {YYYY-MM-DD} -->` below the gate line, never on REVISE/REJECT. Normal path is build-loop Step 4 (`references/ui-verification.md`).

## Step 4 — report

```
{change-id}{/task-id}: {VERDICT} ({scope}, {N} tasks, {M} files)
S1 {verdict} {F}/{N} criteria failed · S2 {verdict} {B}bl {J}maj {I}min · security {clean|N}
Blocking: {ids or none}   Next: {archive | /do-it:iterate then re-review | /do-it:grill}
```

## Anti-patterns

- ❌ Reviewing inline instead of dispatching subagents.
- ❌ The two stages in separate messages.
- ❌ Pasting reviewer output, or pre-read evidence, into `progress.md` or a brief.
- ❌ Soft verdicts. PASS/REVISE/REJECT only.
- ❌ Reopening a whole feature over one bad task, or archiving on a REVISE.

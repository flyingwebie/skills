---
name: review-work
description: >
  Adversarial review of a completed FEATURE (default) or a single task — spec
  compliance and quality+security, run as two fresh subagents in parallel with
  no memory of how the work got built, dispatched with the shared briefs in
  references/briefs/. Triggered by /do-it:review, and by build-loop Step 7
  before a change is archived.
version: 0.5.0
---

# Review Work — two stages, in parallel, once per feature

A reviewer who watched the work get built is compromised — they defend choices instead of catching mistakes. So every review runs as a **fresh subagent** that only sees the result.

**Scope defaults to the feature** (v0.10). The whole change is reviewed once, right before archive, instead of every task being reviewed as it lands. This is not only cheaper — a feature-scoped reviewer sees three things a task-scoped one structurally cannot:

- **Coherence** — do the tasks add up to the feature the proposal promised?
- **Regression** — did task 7 break what task 3 satisfied?
- **Emergent duplication** — three tasks that each solved the same problem their own way.

The trade is latency of judgment: a design mistake in task 2 surfaces at task 8. Keep tasks small, and use the manual per-task escape hatch below when a task is genuinely risky.

## Scope resolution

| Invocation | Scope |
| --- | --- |
| `/do-it:review` (no args) | The most recent **open change** if all its tasks are checked; otherwise the most recent open change at its current state, reviewed as a feature-so-far. |
| `/do-it:review <change-id>` | That whole change. |
| `/do-it:review <change-id>/<task-id>` | That single task. The escape hatch — always available, whatever `review_cadence` says. |
| build-loop Step 7 | The change being archived, feature scope. |
| build-loop Step 6, when `review_cadence: per-task` | The task just built. |

`review_cadence: off` disables the automatic call from build-loop. `/do-it:review` invoked by hand still works — the command is never disabled by a setting.

## Process

### Step 0: Assemble the evidence

Read once, in this thread, and paste into the briefs' slots (the subagents must not have to hunt):

- `tasks.md` — every task in scope, with acceptance criteria verbatim.
- `proposal.md` — what the change promised.
- The relevant spec excerpt from `.do-it/specs/<domain>/spec.md`, plus the change's own spec delta if written.
- The diff range. Feature scope: `{base}..HEAD` where `{base}` is the commit the change's branch was created from (`git merge-base <base-branch> HEAD`). Task scope: the task's commit sha.
- `design.md` / `.do-it/design/audit.md` if the change touched UI.
- The `[WARN]` security lines each build subagent reported (they're in `progress.md` / the memo).
- The resolved absolute plugin root, for `{PLUGIN_ROOT}`.

### Step 1: Dispatch both stages — in parallel, one message

Two `Task` calls **in a single message** so they run concurrently:

- **Stage 1 — spec compliance:** `${CLAUDE_PLUGIN_ROOT}/references/briefs/review-spec-compliance.md`
- **Stage 2 — quality & security:** `${CLAUDE_PLUGIN_ROOT}/references/briefs/review-quality.md`

Fill **every** `{slot}` in both, including `{PLUGIN_ROOT}` — subagents cannot expand it, and an unfilled path makes `security-check.sh` inside the quality brief silently do nothing.

They are independent: Stage 2 does not need Stage 1's verdict to judge whether the code is good and safe. (Pre-0.10 Stage 2 waited on Stage 1 and was skipped on REJECT — that saved one dispatch at the cost of serializing every review, and it hid quality problems behind spec problems on exactly the changes that most needed both.)

There is no separate wiki-lint stage. Wiki freshness is handled by the **wiki pass** at archive (`references/briefs/wiki-pass.md`), which finds *and fixes* in one go instead of writing findings to a file for a later task to read.

### Step 2: Combine verdicts

| Stage 1 | Stage 2 | Final  |
| ------- | ------- | ------ |
| PASS    | PASS    | **PASS**   |
| PASS    | REVISE  | **REVISE** |
| PASS    | REJECT  | **REJECT** |
| REVISE  | PASS    | **REVISE** |
| REVISE  | REVISE  | **REVISE** |
| REVISE  | REJECT  | **REJECT** |
| REJECT  | (any)   | **REJECT** |

**Blocking tasks** = the union of what both stages named. This is what gets reopened or iterated — never the whole feature because one task was wrong.

### Step 3: Record the verdict

Append to `.do-it/progress.md`. **`**Verdict:** X` must start its own line** — `scripts/loop-metrics.sh` greps it anchored at line start, so putting anything before it on that line makes every metric read zero:

```markdown
### Review — {change-id}{/task-id if task scope}: {title}
**Scope:** {feature | task}
**Verdict:** {PASS | REVISE | REJECT}
**Blocking tasks:** {ids or "-"}

**Stage 1 — Spec compliance**
{paste subagent output}

**Stage 2 — Quality & security**
{paste subagent output}

**Action**
- PASS  → archive the change (build-loop Step 7b)
- REVISE → /do-it:iterate, then re-review
- REJECT → blocking tasks uncheck'd; /do-it:grill before rebuilding
```

For **REJECT**: uncheck only the blocking tasks in `tasks.md`, each with `<!-- last_reject_reason: top 3 issues -->`.
For **REVISE**: boxes stay checked; `/do-it:iterate` reads this block. After iterating, **re-run this review** — a fix nobody reviewed is not done. Two consecutive REVISE verdicts on one feature → stop and escalate to `/do-it:grill`.
For **PASS**: no task state change; the change is clear to archive.

### Step 3b: UI-first gate marker

Only relevant when reviewing a change whose `tasks.md` has a `─── UI-first review gate ───` line, every `ui-*` task is checked, and the marker is missing — i.e. someone ran `/do-it:review` at the gate instead of letting build-loop Step 4 run it.

On a **PASS**, add the marker immediately below the gate line:

```markdown
─── UI-first review gate ───
<!-- gate-passed: {YYYY-MM-DD} -->
[ ] T6 data-schema    ...
```

On REVISE or REJECT, do not write it. Note that the normal path is build-loop Step 4's mechanical + visual gate (`references/ui-verification.md`); this skill writes the marker only when it was invoked at a gate directly.

### Step 4: Report

```
Review {change-id}{/task-id}: {VERDICT}  ({scope} scope, {N} tasks, {M} files)
Stage 1: {pass/revise/reject} — {N} criteria checked, {F} failed
Stage 2: {pass/revise/reject} — {B} blockers, {MA} major, {MI} minor; security {clean|N findings}
Blocking tasks: {ids or none}

Next: {archive | /do-it:iterate then re-review | /do-it:grill}
```

## Why fresh subagents

Lifted from obra/superpowers `subagent-driven-development`. The main agent's context is poisoned by "the reasoning for why this was built this way". Subagents that open cold and read only the spec + result catch what the main agent rationalizes past.

## Anti-patterns

- ❌ Reviewing without dispatching subagents. The main session's context biases review.
- ❌ Dispatching the two stages in separate messages. They're independent; serializing them doubles the wall clock for nothing.
- ❌ Reviewing per task at the default cadence. That's the cost this version removed — use the manual `<change-id>/<task-id>` form when a specific task needs it.
- ❌ Soft verdicts ("mostly passes", "looks fine"). PASS/REVISE/REJECT only.
- ❌ Reopening a whole feature over one bad task. Reopen the blocking tasks.
- ❌ Archiving on a REVISE, or re-reviewing nothing after an iterate.
- ❌ Letting the builder rationalize past the verdict. The reviewer's verdict stands.
- ❌ Skipping review "because the build went smoothly". At per-feature cadence this is the *only* judgment pass the code gets.

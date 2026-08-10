---
name: review-work
description: >
  Adversarial review of a completed FEATURE (default) or a single task — spec
  compliance and quality+security as two fresh subagents in parallel, dispatched
  with the briefs in references/briefs/. Used by /do-it:review, and by build-loop
  before a change is archived.
version: 0.7.0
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

## Step 2a — refute what would change the verdict

A finding travels from *one model said so* to an unchecked box, a four-phase `iterate-fix`, a whole-feature re-review, and — on the second round — a PAUSE and a human-attended `/do-it:grill`. Nothing sits between the claim and that cost. One cheap read-only skeptic does.

**1. Merge and dedupe** — loop thread, no agent. Flatten both lenses' `findings:` lines; dedupe on `file:line` plus the normalized claim (lowercase, runs of non-alphanumerics collapsed to one space, first 80 characters). This is plumbing on lines already in hand, not judgment. Spending an agent on it is the mistake this whole design is against.

**2. Route** — three classes never reach a refuter:

| Class | Why |
| --- | --- |
| `src: security-check` | Deterministic scanner, near-zero false positives. **Always CONFIRMED.** A model must not talk a leaked credential out of a verdict. |
| Any finding whose claim or fix cites `security-check.sh`, even with `src:` missing | **Fail closed.** A lens that forgot the marker must not hand a real BLOCK to a skeptic told to assume the claim is wrong. |
| `MINOR` | Cannot change the verdict (`PASS` = no BLOCKER, ≤2 MAJOR), so refuting one is pure spend. |

**3. Refute the rest** — BLOCKER → CRITERION-FAIL → MAJOR, capped at `refute_cap` (default 6), dispatched with `${CLAUDE_PLUGIN_ROOT}/references/briefs/review-refute.md` as read-only subagents, **all in ONE message**.

Fewer than three verdict-changing findings? The loop thread may read each `file:line` itself under the same rules rather than dispatching. Below that width a subagent costs more than it saves.

**The cap limits spend, never severity.** Findings past `refute_cap` keep the severity their lens filed, unrefuted, and the unrefuted count is logged. Severity by sort position is not acceptable.

**4. Disposition** — a ratchet, and it only turns in the safe direction:

| Verdict | Effect |
| --- | --- |
| `CONFIRMED` | Keeps its filed severity. Enters the verdict. |
| `REFUTED` | Drops out of the verdict. Recorded in the sidecar with its evidence and `"refuted": true`. |
| `UNCERTAIN` | **Keeps its filed severity, unchanged.** Never demoted. |

`UNCERTAIN` means *unmitigated*, and an unmitigated security finding a real user could reach is a BLOCKER — demoting it to MAJOR is how a genuine one gets waved through as PASS. Security-shaped claims (authz, secrets, injection, input validation at a trust boundary) are non-demotable in every case and may leave a verdict only as `REFUTED` with a named mitigation.

## Step 2 — combine

Final verdict = **the worse of the two**. REJECT > REVISE > PASS. Blocking tasks = union of what both stages named; only those reopen.

Thresholds are unchanged (`review-spec-compliance.md`, `review-quality.md`). They are simply applied to the **confirmed plus unrefuted** findings rather than the raw ones. That is the entire semantic change — and it does mean a verdict now means something slightly different than it did before v0.13.

## Step 3 — record

**3a. Write the sidecar first.** `progress.md` is re-read every iteration forever, so reviewer prose must not land there — but discarding it outright is what leaves `iterate-fix` with nothing to fix from, a turn later, after compaction. The findings go to a **read-once** file instead.

The loop thread, in the **main** tree, single writer:

```
.do-it/changes/<change-id>/review-<round>.json
```

`<round>` = 1 + the number of `review-*.json` already in that folder. No clock is involved.

```json
{ "round": 1, "change_id": "…", "scope": "feature|task", "base": "…", "head": "…",
  "verdict": "PASS|REVISE|REJECT", "blocking_tasks": ["T3"],
  "gates": { "tests": "green", "typecheck": "green", "lint": "green", "build": "green", "security": "green" },
  "refute": { "cap": 6, "dispatched": 4, "unrefuted_over_cap": 0 },
  "findings": [ { "severity": "BLOCKER", "file": "src/a.ts", "line": 42, "task": "T3",
                  "claim": "…", "fix": "…", "src": "quality",
                  "status": "CONFIRMED|REFUTED|UNCERTAIN|not-refuted",
                  "refuted": false, "observed": "…", "evidence": "…" } ] }
```

Merge both lenses into one file: gates are the worse of the two per column (`red` > `skipped` > `green`), findings are the union. **Every** finding is recorded — confirmed, refuted, uncertain, and unrefuted-over-cap — so `/do-it:grill` and the human see everything the panel raised, not only what survived. Nothing else reads it; `iterate-fix` deletes nothing, and the archive carries it with the change.

**3b. Then discard the reviewer output** — never paste it into `progress.md`.

Append exactly this. `**Verdict:** X` MUST start its own line: `scripts/loop-metrics.sh` greps it anchored at line start, so anything before it makes every metric read zero.

```markdown
### Review — {change-id}{/task-id}: {title}
**Verdict:** {PASS | REVISE | REJECT}
**Blocking tasks:** {ids or "-"}
{scope} · spec {N}/{M} criteria · quality {B} blockers, {J} major, {I} minor · security {clean | N findings}
refuted {R} of {D} checked{, {U} over cap unrefuted}
```

- **PASS** — no task state change; archive (build-loop Step 7b).
- **REVISE** — boxes stay checked; `/do-it:iterate`, then **re-review**. Two consecutive REVISEs on one feature → stop, `/do-it:grill`.
- **REJECT** — uncheck the blocking tasks only, each with `<!-- last_reject_reason: top 3 issues -->`; `/do-it:grill` before rebuilding.

When handing off to `iterate-fix`, pass the sidecar's **absolute main-tree path**. The fixer may be running in `.worktrees/<change-id>/`, where `.do-it/` is a separate diverging copy and the file does not exist (`references/parallel-loop.md`). If no path can be passed, inline the finding lines into the fix brief instead.

## Step 3c — degradation

The two lenses are `Task` subagents and stay so. Nothing in this skill requires the Workflow tool, and `opts.schema` is a Workflow-only affordance — never assume a lens returned validated structure.

If a lens returns an unparseable block: record what did parse, log one line saying which lens degraded, and fall back to counts-only in `progress.md`. A malformed reviewer is a degraded review, not a failed one — do not re-run the whole review, and do not invent findings to fill the gap.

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
- ❌ Sending a `security-check` finding to a refuter, or letting `UNCERTAIN` demote anything.
- ❌ Dropping a finding because it fell past `refute_cap`. Over-cap means unchecked, not cleared.
- ❌ Spending an agent on the merge/dedupe. That is an edge — plain code, zero tokens.

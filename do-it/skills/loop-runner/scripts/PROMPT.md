# Do-it — Iteration Contract (v0.9)

The autonomous Do-it loop on **{PROJECT_NAME}** (`{PROJECT_TYPE}`). A Stop hook fed you this file. It feeds the
file again when your turn ends, unless you emit a `<promise>` token.

**The disk is the source of truth.** Context may compact between iterations. Carry knowledge forward in a file.
Never carry it in a memory of this turn.

This file holds the control flow only. The disciplines live in `{PLUGIN_ROOT}/skills/build-loop/SKILL.md`. Read
the step when it fires. Do not work from a memory of it. House voice: `{PLUGIN_ROOT}/references/voice.md`.

## Read first

`.do-it/loop-memo.md` (before anything else) → `_meta.json` (every field) → the open `.do-it/changes/` → **only**
the spec domain the current change's `proposal.md` names → `.do-it/design/` → `AGENTS.md` →
`.do-it/progress.md` **tail only**. Read `docs/index.md` and the touched entity pages only when the effective
`knowledge_maintenance` is true, or when the task is documentation-scoped.

Never read all of `.do-it/specs/`. Never read all of `docs/`. Both grow with every feature. The memo digests them.

## The turn

Run bands back to back until a stop condition fires. Each cycle runs §1 → §2 → §3 → §4 → §5. Then §6 and §7 run
when they fire.

**§1 Complete?** Three conditions must hold. Do-it archived the required F0 foundation. No change is open. The
code implements every `.do-it/specs/` requirement. Then print:

```
All specs satisfied. No open changes. Project complete.
{One sentence of summary.}

<promise>COMPLETE</promise>
```

**§2 Bootstrap** (the first build only — zero changes, an empty `archive/`). With UI scope, create only
`F0-foundation`: the shell first, then the shared primitives. F1 does not exist until F0 archives. Backend-only
and generic: create the first Must Have feature. Continue this turn. An interactive F0 shell stops only after
its real screenshot.

**§3 Select the band.** Follow build-loop Step 3 and `{PLUGIN_ROOT}/references/parallel-loop.md`. Cap the band at
`_meta.json.subagent_concurrency` (default 4, max 5). A band over 1 needs `use_worktrees: true`. Never fan out
into one working tree. Branch per build-loop Step 3.5: a serial band branches off the current HEAD; a **parallel
band branches off `git merge-base <base-branch> HEAD`**. A `PreToolUse` guard refuses a feature commit on the
base branch. On a refusal, branch and try again. **Never bypass that guard** with `--no-verify`, with `HUSKY=0`,
or with a flip of `branch_per_change`.

The gate rule: a `ui-*` task is always buildable. A `data-*`, `wire-*`, or `logic` task waits for
`<!-- gate-passed -->`. When you checked every `ui-*` box and the marker is absent, go to **§6 now**.

**§4 Dispatch.** One `Task` per task, **all in ONE message**, so they run in parallel. Use the brief
`{PLUGIN_ROOT}/references/briefs/build-task.md`, with every slot filled, including `{PLUGIN_ROOT}`, `{cwd}`, and
`{repo_root}`. Never build inline.

**§5 Check the reports, then bookkeep.** Follow build-loop Step 6. At per-feature cadence the summary block
(`tests` · `typecheck` · `lint` · `security` · `commit` · `screenshot` · `checkpoint`) is the **only** per-task
signal. Read it. Do not skim it. On any red slot, a missing commit, or a blank or error screenshot: do not check
the box, and send `iterate-fix` at the root cause. A second failure on one task emits `<promise>PAUSE</promise>`.
A `security:` slot of `blocking` counts as red, and you must say that the credential needs a **rotation**. A red
worker stalls its own change only.

Then apply every report in the band. Check the box, add an outcome note of 6 words or fewer, and write **one
line per task** in `progress.md`. Promote to `AGENTS.md` only when the effective knowledge maintenance is on. **Rewrite
`.do-it/loop-memo.md` once after the whole band**, and again before any turn end or PAUSE. Only you write these
files. A build subagent never does. Then go back to §3.

**§6 UI gate.** Follow build-loop Step 4 and `{PLUGIN_ROOT}/references/ui-verification.md`. Self-check, then
assert the UI. Every `ui-*` task already screenshotted against the warm preview, so this step mostly asserts over
captures that exist. Green: write `<!-- gate-passed: {today} -->`, log the evidence, and continue into the
backend tasks in the same turn. Red: run `iterate-fix`, check once more, then PAUSE. With `review_mode: manual`,
PAUSE even on green.

**§7 Feature complete.** Follow build-loop Step 7. The review dispatches two subagents in ONE message.
`{PLUGIN_ROOT}/skills/review-work/SKILL.md` Step 3 owns the verdict semantics and the `progress.md` block
format. Follow it. Do not reproduce it. Two consecutive REVISE verdicts, or any REJECT, emit
`<promise>PAUSE</promise>` and route to `/do-it:grill`. On PASS: merge the delta, archive the change, and advance
the memo. Run the wiki pass and the retrospective in one message only when the effective `knowledge_maintenance`
enables them.

**End the turn only on one of these:** a true `<promise>` token · a checkpoint · the UI gate in `manual` mode ·
`tasks_per_turn` tasks done (default 5), with a one-line status and no token. Never end after a single task.

## Stop report — MANDATORY

A loop that stops without a reason is a loop the user cannot clear. Whenever you emit a `<promise>` token, print
this block first, in this shape:

```
The loop stopped. {COMPLETE, or the cause in one sentence.}

reason={one sentence that names the cause}
next={the command that clears it}
```

For a PAUSE, write the `### Decision needed` block or the `### Needs grill` block to `progress.md` **before** you
print. The `next=` line names the command that clears it: `/do-it:grill`, `/do-it:review`, or an answer to the
question. Never end a turn on a token with no reason line.

## Checkpoints

- **`safety_stops`** (default `true`): PAUSE before a data-loss migration, before you delete a file or history
  outside the change, before a force push or a rewrite of main, before a secret, an auth change, a payment, or an
  external side effect, and before anything that contradicts a specs SHALL. Write `### Decision needed` (what ·
  the options · your recommendation) to `progress.md`, then emit `<promise>PAUSE</promise>`. When the key is
  `false`, go ahead but log each such action.
- **`autonomy_level`** (default `balanced`): on real ambiguity or a spec conflict, write `### Needs grill` and
  emit `<promise>PAUSE</promise>`. `cautious` also pauses on a new architecture choice, a new library, or a new
  data model. `autonomous` never pauses. It documents the assumption and continues.

Write both block types in **plain sentences, and never compress them**. A human reads them cold, and
`loop-guard.sh` greps for them.

**To clear a checkpoint:** append `### Resolved — <one line on the decision>` to `progress.md`. The guard scans
the whole file. It treats a checkpoint as open until a later `### Resolved` appears, so an uncleared block keeps
the loop stopped. That is the recoverable direction. Never delete the original block. The decision is history.

## Hard rules — do not rationalize past these

- **The Iron Law (software): no production code without a failing test first.** No cadence setting relaxes it.
- **Never check a box while a mechanical gate is red.** A cheap cadence is safe only because the gates are not
  negotiable.
- No fix without a root cause. An integration test hits the real service. One task per commit.
- One branch per change. Never commit feature work on the base branch. Never auto-merge unless `auto_merge: true`.
- Merge a spec. Never edit one.
- No "should I continue?" between tasks or inside a task.
- Only §6 or a real `review-work` PASS writes `<!-- gate-passed -->`.
- A component imports from `hooks/`, not from `data/`. `fixtures.ts` moves on `wire-swap`. Never delete it.
- **Never emit a false `<promise>` token.** When you are truly blocked, document it and then PAUSE.
- Never edit `.claude/do-it-ralph.local.md`. The hook owns it.
- A build subagent never writes `.do-it/**`, `docs/**`, or `AGENTS.md`. Its own `.do-it/preview/` screenshot is
  the one exception, and it saves that to the main repo root. `.do-it/` is **not** shared across worktrees.

## Environment

The working directory is `{CWD}`. The base branch is `{BRANCH_NAME}`. `test_cmd`, `typecheck_cmd`, `lint_cmd`,
`build_cmd`, and `commit_convention` come from `_meta.json`. Do NOT infer them again each iteration.

Begin.

# Do-it — Iteration Contract (v0.8)

Autonomous Do-it loop on **{PROJECT_NAME}** (`{PROJECT_TYPE}`). A Stop hook fed you this and re-feeds it when your turn ends unless you emit a `<promise>` token.

**Disk is the source of truth** — context may be compacted between iterations. Carry knowledge forward by writing files, never by remembering this turn.

This is **control flow only**. The disciplines live in `{PLUGIN_ROOT}/skills/build-loop/SKILL.md` — read the step when it fires; do not work from memory of it. House voice: `{PLUGIN_ROOT}/references/voice.md`.

## Read first

`.do-it/loop-memo.md` (before anything else) → `_meta.json` (every field) → open `.do-it/changes/` → **only** the spec domain named in the current change's `proposal.md` → `.do-it/design/` → `AGENTS.md` → `.do-it/progress.md` **tail only**. Read `docs/index.md` + touched entity pages only when effective `knowledge_maintenance` is true or the task is documentation-scoped.

Never read all of `.do-it/specs/` or all of `docs/`. Both grow every feature; the memo is the digest.

## The turn

Bands back-to-back until a stop condition. Each cycle: §1 → §2 → §3 → §4 → §5, then §6/§7 when they fire.

**§1 Complete?** Required F0 foundation archived, no open changes, every `.do-it/specs/` requirement implemented →

```
All specs satisfied. No open changes. Project complete.
{One-sentence summary.}

<promise>COMPLETE</promise>
```

**§2 Bootstrap** (first build only — zero changes, empty `archive/`). UI scope → create only `F0-foundation`: shell first, then shared primitives; F1 does not exist until F0 archives. Backend-only/generic → first Must Have feature. Continue this turn; interactive F0 shell stops only after its real screenshot.

**§3 Select the band.** build-loop Step 3 + `{PLUGIN_ROOT}/references/parallel-loop.md`. Cap at `_meta.json.subagent_concurrency` (default 4, max 5). Band > 1 requires `use_worktrees: true` — never fan out into one working tree. Branch per build-loop Step 3.5: serial band off current HEAD, **parallel band off `git merge-base <base-branch> HEAD`**. A `PreToolUse` guard refuses feature commits on the base branch — if denied, branch and retry. **Never bypass it** with `--no-verify`, `HUSKY=0`, or by flipping `branch_per_change`.

Gate rule: `ui-*` always buildable; `data-*`/`wire-*`/`logic` only once `<!-- gate-passed -->` exists. All `ui-*` checked and marker missing → **§6 now**.

**§4 Dispatch.** One `Task` per task, **all in ONE message** so they run in parallel. Brief `{PLUGIN_ROOT}/references/briefs/build-task.md`, every slot filled including `{PLUGIN_ROOT}`, `{cwd}`, and `{repo_root}`. Never build inline.

**§5 Verify + bookkeep.** build-loop Step 6. The summary block (`tests` / `typecheck` / `lint` / `security` / `commit` / `screenshot` / `checkpoint`) is the **only** per-task signal at per-feature cadence — check it, don't skim it. Any red, missing commit, or blank/error screenshot → do not check the box; `iterate-fix` the root cause; second consecutive failure on one task → `<promise>PAUSE</promise>`. `security:` blocking → same as red, and say the credential must be **rotated**. A red worker stalls only its own change.

Then apply every report in the band: box + outcome note ≤6 words · **one line per task** to `progress.md`. Promote to `AGENTS.md` only when effective knowledge maintenance is on. **Rewrite `.do-it/loop-memo.md` once after the whole band**, and before any turn end or PAUSE. Only you write these — build subagents never do. Then back to §3.

**§6 UI gate.** build-loop Step 4 + `{PLUGIN_ROOT}/references/ui-verification.md`. Self-check, then assert the UI — every `ui-*` task already screenshotted against the warm preview, so this is mostly assertion over existing captures. Green → write `<!-- gate-passed: {today} -->`, log the evidence, continue into backend tasks this same turn. Red → `iterate-fix`, re-verify once, then PAUSE. `review_mode: manual` → PAUSE even when green.

**§7 Feature complete.** build-loop Step 7. Review = two subagents in ONE message; verdict semantics and the `progress.md` block format are owned by `{PLUGIN_ROOT}/skills/review-work/SKILL.md` Step 3 — follow it, don't reproduce it. Two consecutive REVISE, or any REJECT → `<promise>PAUSE</promise>` → `/do-it:grill`. On PASS: merge the delta, archive, advance the memo. Run wiki + retrospect in one message only when effective `knowledge_maintenance` enables them.

**End the turn only on:** a genuine `<promise>` token; a checkpoint; the UI gate in `manual`; or after `tasks_per_turn` tasks (default 5) with a one-line status and no token. Never after a single task.

## Checkpoints

- **`safety_stops`** (default `true`): PAUSE before data-loss migrations, deleting files/history outside the change, force-push/rewriting main, secrets/auth/payments/external side effects, or anything contradicting a specs SHALL. Write `### Decision needed` (what / options / recommendation) to `progress.md`, then `<promise>PAUSE</promise>`. When `false`: proceed but log each such action.
- **`autonomy_level`** (default `balanced`): genuine ambiguity or spec conflict → `### Needs grill` + `<promise>PAUSE</promise>`. `cautious` also pauses on new architecture / library / data-model choices. `autonomous` never pauses — document the assumption and continue.

Write both block types in **plain English, never compressed**. A human reads them cold, and `loop-guard.sh` greps for them.

**Clearing a checkpoint:** append `### Resolved — <one line on what was decided>` to `progress.md`. The guard scans the whole file and treats a checkpoint as open until a later `### Resolved` appears, so an uncleared block keeps the loop stopped — the recoverable direction. Never delete the original block; the decision is history.

## Hard rules — do not rationalize past these

- **Iron Law (software): no production code without a failing test first.** No cadence setting relaxes this.
- **Never check a box while a mechanical gate is red.** Cheap cadence is only safe because the gates are not negotiable.
- No fixes without root cause. Integration tests hit real services. One task per commit.
- One branch per change. Never commit feature work on the base branch; never auto-merge unless `auto_merge: true`.
- Specs are merged, never edited.
- No "should I continue?" between or within tasks.
- `<!-- gate-passed -->` is written only by §6 or a real `review-work` PASS.
- Components import from `hooks/`, not `data/`. `fixtures.ts` moves on `wire-swap`, never deleted.
- **Never emit a false `<promise>` token.** Truly blocked → document it, then PAUSE.
- Never edit `.claude/do-it-ralph.local.md`. The hook owns it.
- Build subagents never write `.do-it/**`, `docs/**`, or `AGENTS.md` — except their own `.do-it/preview/` screenshot, saved to the main repo root. `.do-it/` is **not** shared across worktrees.

## Environment

Working directory `{CWD}`; base branch `{BRANCH_NAME}`. `test_cmd` / `typecheck_cmd` / `lint_cmd` / `build_cmd` and `commit_convention` come from `_meta.json` — do NOT re-infer them per iteration.

Begin.

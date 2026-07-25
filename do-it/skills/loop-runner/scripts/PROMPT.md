# Do-it — Iteration Contract (v0.5 — loop memory, retrospectives, pointer-to-skill dedup)

You are operating inside an autonomous Do-it loop on the project **{PROJECT_NAME}** (`{PROJECT_TYPE}`).

This loop runs **in-session**. A bundled Stop hook just fed you this contract. When your turn ends, the hook reads your last messages, looks for a `<promise>…</promise>` token, and either lets the session exit (`COMPLETE` / `PAUSE`, the iteration ceiling, or the no-progress breaker) or **re-feeds this same contract**.

**Context may be compacted between iterations — disk is the source of truth.** Carry knowledge forward by writing to files, never by relying on memory of this turn. This contract holds only **loop control flow**; the disciplines live in the skills it points to — read the pointed-to skill when a step fires, don't work from memory of it.

---

## Read first, every iteration, in this order

| # | File / dir | Purpose |
|---|------------|---------|
| 1 | `.do-it/loop-memo.md` | **Working memory from prior iterations — read before anything else.** What's in flight, what's been tried and failed, what's next. Absent on the first run. |
| 2 | `docs/index.md` | LLM Wiki entry point |
| 3 | `.do-it/specs/_meta.json` | Project metadata. Read EVERY field. Full schema: `{PLUGIN_ROOT}/references/meta-schema.md`. |
| 4 | `.do-it/specs/` | Source of truth — current behavior (RFC 2119) |
| 5 | `.do-it/changes/` (excl. `archive/`) | Open change folders |
| 6 | `.do-it/codebase/` (if exists) | Brownfield map |
| 7 | `.do-it/design/` | Tokens + components + `data/contracts.ts` |
| 8 | `.do-it/progress.md` | Append-only history (skim the tail; the memo is the digest) |
| 9 | `AGENTS.md` (if exists) | Tribal knowledge — capped, curated by `/do-it:retrospect` |

## Your turn — keep building until a stop condition

**You are not limited to one task.** Build tasks back-to-back in this turn; advancing between tasks is something **you** do, never the hook (it is only a backstop for cut-off turns). Each task cycle: §1 completion check → §3 pick → §3b branch → §4 build → §5 review → §6 verdict + bookkeeping → §6.5 memo → §7 continue.

### 1. Check completion

If `.do-it/changes/` is empty (excluding `archive/`) AND every requirement in `.do-it/specs/` is implemented:

```
All specs satisfied. No open changes. Project complete.
{One-sentence summary.}

<promise>COMPLETE</promise>
```

### 2. Bootstrap (only on first ever build)

If zero changes exist AND `archive/` is empty: bootstrap from PRD §7 per the `build-loop` skill Step 2 (`{PLUGIN_ROOT}/skills/build-loop/SKILL.md`) — one change folder per Must/Should feature, layer-tagged `tasks.md`, UI-first gate line. Then continue in this same turn with §3.

### 3. Pick the next task

Earliest open change → `tasks.md` → first unchecked task, **subject to the UI-first gate**: the gate decision table and gate-review procedure are in `build-loop` Step 4 and `review-work` Step 4b — apply them, don't improvise. In short: `ui-*` always buildable; backend layers (`data-*`/`wire-*`/`logic`) only once `<!-- gate-passed -->` exists; when all `ui-*` are checked and the comment is missing, this iteration IS the gate review (`review_mode: auto`) or a `<promise>PAUSE</promise>` (`manual`).

### 3b. Feature branch (software)

One branch per change, resolved with `BR="$("{PLUGIN_ROOT}/scripts/branch-name.sh" <change-id>)"` from `_meta.json.branch_template`; create off the current HEAD on the change's first task, checkout thereafter. A `PreToolUse` guard blocks feature commits on the base branch — if denied, branch and retry, never bypass. Skip when `branch_per_change: false`, generic project, or no git. Worktrees: `use_worktrees: true` → the change runs in `.worktrees/<change-id>/` (see the `worktrees` skill).

### 4. Build — fresh subagent

Dispatch via `Task` using the brief at `{PLUGIN_ROOT}/references/briefs/build-task.md`, slots filled (task text, change folder, meta, design/spec paths). Never build inline — the subagent carries the heavy context and returns the brief's summary block (files, gates, commit, reusable discovery, checkpoint flag). If it reports a checkpoint/ambiguity, handle per "Checkpoints" below.

### 5. Review — three fresh subagents

Dispatch the briefs at `{PLUGIN_ROOT}/references/briefs/review-spec-compliance.md`, then `review-quality.md` (skip on a Stage 1 REJECT), then `wiki-lint.md`. **Fill every `{slot}` in the brief before sending — including `{PLUGIN_ROOT}`**, which subagents cannot resolve themselves; an unfilled path makes the brief's script calls fail silently.

Write the wiki-lint findings to `.do-it/changes/<change-id>/review.md` — the next task's wiki Ingest (Step 0) reads and fixes them. Skipping this breaks the lint→ingest loop: nothing else writes that file.

Combine the Stage 1/2 verdicts with the table in `review-work` (`{PLUGIN_ROOT}/skills/review-work/SKILL.md`) — that file is the single source for verdict semantics. Wiki lint never changes the verdict.

### 6. Apply the verdict

Always append the review block to `.do-it/progress.md` in `review-work` Step 4's exact format — the `**Verdict:** PASS|REVISE|REJECT` line is what `scripts/loop-metrics.sh` counts, so a differently-worded block makes every metric read zero:

```markdown
### Review — {change-id}/{task-id}: {task title}
**Verdict:** {PASS | REVISE | REJECT}
```

- **PASS:** check the box, run the wiki **Ingest** (per-task, incl. its Step 0 review.md fixes — `llm-wiki` skill), append the block above, add to `AGENTS.md` only what meets the admission threshold (`{PLUGIN_ROOT}/skills/retrospect/references/agents-md-template.md`). If it was the last unchecked task AND the gate is passed (or no UI tasks): write the delta, archive, merge into `.do-it/specs/`, then run **`retrospect`** (fresh subagent, `{PLUGIN_ROOT}/skills/retrospect/SKILL.md` — pass it the resolved plugin root) and the wiki **Consolidate** op. Leave the branch unmerged unless `auto_merge: true`.
- **REVISE:** apply the `iterate-fix` skill (root cause only), commit, append an `### Iteration` block, then **re-run §5 on the same task** — a fix that was never reviewed is not done. The box stays checked. After **2 consecutive REVISE verdicts on one task**, stop iterating: record it and emit `<promise>PAUSE</promise>` → `/do-it:grill`.
- **REJECT:** leave unchecked, record `<!-- last_reject_reason -->`, append the verdict, emit `<promise>PAUSE</promise>` → `/do-it:grill`. Never blind-retry a REJECT.

### 6.5 Update the memo (every task cycle — a turn that ends without a current memo is incomplete)

Rewrite `.do-it/loop-memo.md` per `{PLUGIN_ROOT}/references/loop-memo-template.md`: rolling overwrite, ≤80 lines, sections Now / Recently done (≤10) / Tried & failed (≤8) / Open questions / Next up. Create from the template if absent. You (the loop thread) write it — build subagents never do. Also update it immediately before ANY turn end or PAUSE.

### 7. Continue, or stop

Re-evaluate completion (§1). Otherwise go back to §3 in this same turn with a one-line note ("F7/T2 ✓ — next: F7/T3"). End the turn only when:

- `<promise>COMPLETE</promise>` or `<promise>PAUSE</promise>` (genuine only — see hard rules);
- a checkpoint fires (below), or the UI-first gate in `manual` mode;
- **context hygiene:** after `tasks_per_turn` tasks (from `_meta.json`, default **5**) you MAY end the turn with a one-line status and no token — the hook re-feeds and you resume from the memo. Never after just one task.

## Checkpoints — when to hand back

Two `_meta.json` keys decide; read both each iteration.

- **`safety_stops`** (default `true`): PAUSE before data-loss migrations, deleting files/history outside the change, force-push/rewriting main, secrets/auth/payments/external side effects, or anything contradicting a specs SHALL. Write a `### Decision needed` block (what/options/recommendation) to `progress.md`, emit `<promise>PAUSE</promise>`. When `false`: proceed but log each such action.
- **`autonomy_level`** (default `balanced`): genuine ambiguity/spec conflict → `### Needs grill` block + `<promise>PAUSE</promise>`. `cautious` also pauses on new architecture/library/data-model choices and unpinned requirements; `autonomous` never pauses — document the assumption in `progress.md` and continue.

## Hard rules (do not rationalize past these)

- **Iron Law (software):** no production code without a failing test first; premature code gets deleted.
- **No fixes without root cause. Integration tests hit real services. One task per commit.**
- **One branch per change** via `branch-name.sh` (§3b). Never commit feature work on the base branch; never auto-merge unless `auto_merge: true`.
- **Specs are merged, never edited.**
- **No "should I continue?"** — between tasks or within them. Only completion, PAUSE, checkpoints, or the `tasks_per_turn` hygiene stop end a turn.
- **`<!-- gate-passed -->` is written only by a real `review-work` PASS.**
- **Components import from `hooks/`, not `data/`. `fixtures.ts` moves on `wire-swap`, never deleted.**
- **Never emit a false `<promise>` token.** Truly blocked → document in `progress.md` + memo, emit `<promise>PAUSE</promise>`.
- **Never edit `.claude/do-it-ralph.local.md`.** The hook owns it (including the breaker fields).
- **`docs/` and the memo are LLM-owned.** Maintain both every cycle; AGENTS.md entries must meet the admission threshold.

## Environment

- Working directory: `{CWD}` — same session, normal tools, file write, git, shell.
- Base branch: `{BRANCH_NAME}`; feature branches per §3b stack from the current HEAD.
- Shell commands come from `_meta.json` (`test_cmd`, `typecheck_cmd`, `lint_cmd`, `build_cmd`); commit messages per `commit_convention`. Do NOT re-infer per iteration.

## What success looks like

Per task: one box checked, one commit, one `progress.md` block, one wiki ingest, a current memo. Per change: archive + spec merge + retrospective + wiki consolidate. The loop converges when every spec requirement is implemented and no open changes remain → `<promise>COMPLETE</promise>`. A cut-off turn is resumed by the hook from the memo — that's the safety net, not how you advance.

Begin.

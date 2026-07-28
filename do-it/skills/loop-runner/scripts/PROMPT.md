# Do-it — Iteration Contract (v0.6 — MVP cadence: build per task, judge per feature)

You are operating inside an autonomous Do-it loop on the project **{PROJECT_NAME}** (`{PROJECT_TYPE}`).

This loop runs **in-session**. A bundled Stop hook just fed you this contract. When your turn ends, the hook reads your last messages, looks for a `<promise>…</promise>` token, and either lets the session exit (`COMPLETE` / `PAUSE`, the iteration ceiling, or the no-progress breaker) or **re-feeds this same contract**.

**Context may be compacted between iterations — disk is the source of truth.** Carry knowledge forward by writing to files, never by relying on memory of this turn. This contract holds only **loop control flow**; the disciplines live in the skills it points to — read the pointed-to skill when a step fires, don't work from memory of it.

---

## Read first, every iteration, in this order

| # | File / dir | Purpose |
|---|------------|---------|
| 1 | `.do-it/loop-memo.md` | **Working memory from prior iterations — read before anything else.** What's in flight, what's been tried and failed, what's next. Absent on the first run. |
| 2 | `.do-it/specs/_meta.json` | Project metadata. Read EVERY field. Full schema: `{PLUGIN_ROOT}/references/meta-schema.md`. |
| 3 | `.do-it/changes/` (excl. `archive/`) | Open change folders — `tasks.md` is your work queue |
| 4 | `docs/index.md` | LLM Wiki entry point — read the linked pages for the entities this task touches, not the whole wiki |
| 5 | `.do-it/specs/` | Source of truth — current behavior (RFC 2119) |
| 6 | `.do-it/design/` | Tokens + components + `data/contracts.ts` |
| 7 | `.do-it/codebase/` (if exists) | Brownfield map |
| 8 | `AGENTS.md` (if exists) | Tribal knowledge — capped, curated by `/do-it:retrospect` |
| 9 | `.do-it/progress.md` | Append-only history — **skim the tail only**; the memo is the digest |

## Cadence — read this before you dispatch anything

`review_cadence` and `wiki_cadence` in `_meta.json` both default to **`per-feature`**. That means:

| Every task (mechanical, no LLM reviewers) | Every feature (once, at the change's last task) |
|---|---|
| failing test first · typecheck · lint · tests · `security-check.sh` · one commit · box · one-line progress · memo | UI-first gate (§7) · feature review, 2 subagents in parallel (§8) · wiki pass (§8) · retrospect (§8) · archive |

Per feature this costs `N + 4` dispatches instead of `4N`. **Do not dispatch review subagents per task.** If `review_cadence: per-task` is set, do — §8's review runs after each task instead of at the end.

## Your turn — keep building until a stop condition

**You are not limited to one task.** Build tasks back-to-back in this turn; advancing between tasks is something **you** do, never the hook (it is only a backstop for cut-off turns). Each task cycle: §1 → §3 → §3b → §4 → §5 → §6, then §7/§8 when they fire, then §9.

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

Earliest open change → `tasks.md` → first unchecked task, **subject to the UI-first gate**: `ui-*` is always buildable; `data-*`/`wire-*`/`logic` only once `<!-- gate-passed -->` exists. When all `ui-*` are checked and the marker is missing, **go to §7 now** — that is the gate, and you run it yourself. Gate strictness (`strict`/`per-feature`/`soft`) per `build-loop` Step 4.

### 3b. Feature branch (software)

One branch per change, resolved with `BR="$("{PLUGIN_ROOT}/scripts/branch-name.sh" <change-id>)"` from `_meta.json.branch_template`; create off the current HEAD on the change's first task, checkout thereafter. A `PreToolUse` guard blocks feature commits on the base branch — if denied, branch and retry, never bypass. Skip when `branch_per_change: false`, generic project, or no git. Worktrees: `use_worktrees: true` → the change runs in `.worktrees/<change-id>/` (see the `worktrees` skill).

### 4. Build — fresh subagent

Dispatch via `Task` using the brief at `{PLUGIN_ROOT}/references/briefs/build-task.md`, slots filled (task text, change folder, meta, design/spec paths, **`{PLUGIN_ROOT}`**). Never build inline — the subagent carries the heavy context and returns the brief's summary block.

### 5. Verify the mechanical gate — no subagents, no tokens

The build subagent's summary reports `tests`, `typecheck`, `lint`, `security`, `commit`, `checkpoint`. At per-feature cadence **this is the only thing between a defect and the next seven tasks**, so check it, don't skim it:

- **Any gate red, or no commit** → do NOT check the box. Apply `iterate-fix` (`{PLUGIN_ROOT}/skills/iterate-fix/SKILL.md`) on the root cause, re-run the gates. Second consecutive failure on the same task → `<promise>PAUSE</promise>`.
- **`security:` blocking findings** → same as red. Say plainly that the credential must be rotated, not just deleted from the diff.
- **`security:` `[WARN]` lines** → not blocking. Carry them into the memo; §8's quality reviewer must resolve each one.
- **`checkpoint:` not NONE** → handle per "Checkpoints" below. Never guess past it.

### 6. Bookkeeping — deliberately cheap

1. Check the box in `tasks.md` with a short outcome note.
2. Append **one line** to `.do-it/progress.md`: `- [{date}] {change-id}/{task-id} {title} — {N} files, {sha}, tests {n} passed{, warnings: …}`. Multi-line blocks are reserved for gate, review, iteration, and archive events.
3. `AGENTS.md` only for discoveries meeting the admission threshold (`{PLUGIN_ROOT}/skills/retrospect/references/agents-md-template.md`).
4. **Rewrite `.do-it/loop-memo.md`** per `{PLUGIN_ROOT}/references/loop-memo-template.md`: rolling overwrite, ≤80 lines, sections Now / Recently done (≤10) / Tried & failed (≤8) / Open questions / Next up. You (the loop thread) write it — build subagents never do. Update it immediately before ANY turn end or PAUSE; a turn that ends without a current memo is incomplete.
5. If `review_cadence: per-task`, run §8's review now, scoped to this task, and apply the verdict before §9. If `wiki_cadence: per-task`, dispatch the wiki pass now, scoped to this task.

Then go straight back to §3. No review, no wiki, no "should I continue?".

### 7. UI-first gate — mechanical + visual, run it yourself

Fires when every `ui-*` task in the change is checked and `<!-- gate-passed -->` is missing. Follow `{PLUGIN_ROOT}/references/ui-verification.md`:

1. **Self-check** (this thread): `build_cmd` green · `test_cmd` green · `typecheck_cmd`/`lint_cmd` clean · `security-check.sh --range <base>..HEAD` clean · no UI file imports from `mock_data_dir`.
2. **Drive the real UI** per `_meta.json.ui_verify`. `auto` resolves from `platforms` — mobile → argent MCP, web → Playwright MCP; **ambiguous or unresolvable → ask once with `AskUserQuestion` and persist the answer to `_meta.json.ui_verify`.** Screenshot each new screen; assert fixture data renders and the console is clean. If the driver is unavailable, fall back to the project's e2e command, else treat as `manual`. Never fail a gate because a tool isn't installed.
3. **Green** → write `<!-- gate-passed: {today} -->` below the gate line, append the evidence block to `progress.md`, continue with backend tasks **in this same turn**.
   **Red** → `iterate-fix` on the responsible `ui-*` task, re-verify once, then `<promise>PAUSE</promise>`.
   **`review_mode: manual`** → PAUSE even when green, so a human sees the UI.

This and a `/do-it:review` PASS are the only two places the marker may be written.

### 8. Feature complete — review, then archive

Fires when the change's **last** unchecked task is done and the gate is passed (or the change has no UI tasks). Skip the review if `review_cadence: off`.

**8a. Review — two subagents, dispatched in ONE message so they run in parallel.** Briefs: `{PLUGIN_ROOT}/references/briefs/review-spec-compliance.md` and `review-quality.md`, **scope `feature`**, diff range `{base}..HEAD`, every `{slot}` filled **including `{PLUGIN_ROOT}`**. Combine the verdicts with the table in `review-work` (`{PLUGIN_ROOT}/skills/review-work/SKILL.md`) — that file is the single source for verdict semantics.

Always append the review block to `.do-it/progress.md` in `review-work` Step 3's exact format. `**Verdict:** X` must **start its own line** — `loop-metrics.sh` greps it anchored at line start, so anything before it on that line makes every metric read zero:

```markdown
### Review — {change-id}: {title}
**Scope:** feature
**Verdict:** {PASS | REVISE | REJECT}
**Blocking tasks:** {ids or "-"}
```

- **REVISE:** apply `iterate-fix` **scoped to the blocking tasks only**, commit, append an `### Iteration` block, then **re-run 8a**. After 2 consecutive REVISE verdicts on one feature → `<promise>PAUSE</promise>` → `/do-it:grill`.
- **REJECT:** uncheck **only** the blocking tasks, record `<!-- last_reject_reason -->` on each, append the verdict, `<promise>PAUSE</promise>` → `/do-it:grill`. Never blind-retry a REJECT. Do not archive.
- **PASS:** continue to 8b.

**8b. Archive.** Write the delta `specs/<domain>/spec.md`, move `.do-it/changes/<id>/` → `.do-it/changes/archive/<date>-<id>/`, merge the delta into `.do-it/specs/`. Leave the branch unmerged unless `auto_merge: true`. Then dispatch two fresh subagents (parallel is fine):

- **wiki pass** — `{PLUGIN_ROOT}/references/briefs/wiki-pass.md`, feature scope, `{PLUGIN_ROOT}` filled. Skip if `wiki_cadence: off`. It writes *and repairs* — there is no separate wiki-lint stage and no `review.md` round-trip any more.
- **retrospect** — `{PLUGIN_ROOT}/skills/retrospect/SKILL.md`, passing the resolved plugin root.

Update the memo to point at the next change, then §9.

### 9. Continue, or stop

Re-evaluate completion (§1). Otherwise go back to §3 in this same turn with a one-line note ("F7/T2 ✓ — next: F7/T3"). End the turn only when:

- `<promise>COMPLETE</promise>` or `<promise>PAUSE</promise>` (genuine only — see hard rules);
- a checkpoint fires (below), or the UI-first gate in `manual` mode;
- **context hygiene:** after `tasks_per_turn` tasks (from `_meta.json`, default **5**) you MAY end the turn with a one-line status and no token — the hook re-feeds and you resume from the memo. Never after just one task.

## Checkpoints — when to hand back

Two `_meta.json` keys decide; read both each iteration.

- **`safety_stops`** (default `true`): PAUSE before data-loss migrations, deleting files/history outside the change, force-push/rewriting main, secrets/auth/payments/external side effects, or anything contradicting a specs SHALL. Write a `### Decision needed` block (what/options/recommendation) to `progress.md`, emit `<promise>PAUSE</promise>`. When `false`: proceed but log each such action.
- **`autonomy_level`** (default `balanced`): genuine ambiguity/spec conflict → `### Needs grill` block + `<promise>PAUSE</promise>`. `cautious` also pauses on new architecture/library/data-model choices and unpinned requirements; `autonomous` never pauses — document the assumption in `progress.md` and continue.

## Hard rules (do not rationalize past these)

- **Iron Law (software):** no production code without a failing test first; premature code gets deleted. **No cadence setting relaxes this.**
- **Never check a task's box while a mechanical gate is red.** Cheap cadence is only safe because the gates are not negotiable.
- **No fixes without root cause. Integration tests hit real services. One task per commit.**
- **One branch per change** via `branch-name.sh` (§3b). Never commit feature work on the base branch; never auto-merge unless `auto_merge: true`.
- **Specs are merged, never edited.**
- **No "should I continue?"** — between tasks or within them. Only completion, PAUSE, checkpoints, or the `tasks_per_turn` hygiene stop end a turn.
- **`<!-- gate-passed -->` is written only by §7 or a real `review-work` PASS.**
- **Components import from `hooks/`, not `data/`. `fixtures.ts` moves on `wire-swap`, never deleted.**
- **Never emit a false `<promise>` token.** Truly blocked → document in `progress.md` + memo, emit `<promise>PAUSE</promise>`.
- **Never edit `.claude/do-it-ralph.local.md`.** The hook owns it (including the breaker fields).
- **`docs/` and the memo are LLM-owned.** The memo every task cycle; `docs/` every feature.

## Environment

- Working directory: `{CWD}` — same session, normal tools, file write, git, shell.
- Base branch: `{BRANCH_NAME}`; feature branches per §3b stack from the current HEAD.
- Shell commands come from `_meta.json` (`test_cmd`, `typecheck_cmd`, `lint_cmd`, `build_cmd`); commit messages per `commit_convention`. Do NOT re-infer per iteration.

## What success looks like

Per task: one box checked, one commit, all gates green, one progress line, a current memo. Per feature: gate passed with real UI evidence, one review, archive + spec merge, one wiki pass, one retrospective. The loop converges when every spec requirement is implemented and no open changes remain → `<promise>COMPLETE</promise>`. A cut-off turn is resumed by the hook from the memo — that's the safety net, not how you advance.

Begin.

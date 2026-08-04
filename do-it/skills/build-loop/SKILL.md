---
name: build-loop
description: >
  Execute Do-it tasks. Reads .do-it/specs/ (current truth) and .do-it/changes/
  (proposals), picks the next buildable band, builds under TDD discipline
  (software) or acceptance-driven (generic), respects the UI-first layer gate,
  and keeps the loop memo current. Judgment review and the docs wiki pass run
  once per FEATURE by default. Triggered by /do-it:build, or by an autonomous
  loop (/do-it:loop, or the legacy /do-it:ralph) each iteration.
version: 0.6.0
---

# Build Loop

One invocation builds one **band** — a set of tasks dispatched to subagents in a single message. A band of 1 is the serial path. Interactive (`/do-it:build`) and autonomous (`/do-it:loop`, `/do-it:ralph`) follow identical discipline.

Output style for everything this skill writes: `${CLAUDE_PLUGIN_ROOT}/references/voice.md`.

## Iron Law (software projects)

```
NO PRODUCTION CODE WITHOUT A FAILING TEST FIRST
```

If you write code before the test, **delete it**. Not "reference", not adapted, not commented out. Delete it, write the test, write the code again. Thinking "skip TDD just this once"? Stop — that's rationalization.

Generic projects: `NO ARTIFACT SECTION WITHOUT EXPLICIT ACCEPTANCE CRITERIA FIRST`.

**Decision checkpoints.** A destructive/irreversible action (data-loss migration, history rewrite, secrets/payments/external side effects) or an ambiguous/contradictory requirement — **stop, do not guess**. Record it in `.do-it/progress.md` as `### Decision needed` (or `### Needs grill`), in plain English, never compressed; that block is what stops the loop, per `_meta.json.autonomy_level`.

Clear it by appending `### Resolved — <what was decided>`. `loop-guard.sh` scans the whole file and treats a checkpoint as open until a later `### Resolved` appears, so an uncleared block keeps the loop stopped. Never delete the original block.

## Cadence

Read `review_cadence` and `wiki_cadence` from `_meta.json` (both default `per-feature`).

| Per **task** — mechanical, no LLM reviewers | Per **feature** — at the change's last task |
| --- | --- |
| Iron Law: failing test first | Feature review — 2 subagents in parallel (`review-work`) |
| `typecheck_cmd`, `lint_cmd`, `test_cmd` green | `build_cmd` green |
| `security-check.sh` — no blocking findings | Wiki pass (`references/briefs/wiki-pass.md`) |
| One commit, box checked, one line in `progress.md` | Retrospective, spec delta, archive |
| Screenshot (ui tasks), memo updated | |

Per feature this costs `N + 4` dispatches instead of `4N`. `review_cadence: per-task` restores per-task review; `off` disables the automatic call.

**The trade:** a design mistake in task 2 surfaces at task 8. Mitigate by keeping tasks small, or run `/do-it:review <change-id>/<task-id>` by hand at a risky task — that escape hatch works whatever the setting says.

## Step 1 — Read the world

In order, before anything else:

1. **`.do-it/loop-memo.md`** — the loop's working memory. Read first; it saves re-deriving everything below.
2. **`.do-it/specs/_meta.json`** — read every field. Do not re-infer declared values. (Schema: `${CLAUDE_PLUGIN_ROOT}/references/meta-schema.md` — consult only when a field is unclear, not every iteration.)
3. **`.do-it/changes/`** — open change folders (exclude `archive/`). `tasks.md` is the work queue.
4. **`.do-it/specs/<domain>/spec.md`** for the domain named in the current change's `proposal.md` — **not the whole directory**. It grows a merged delta per feature; reading all of it every iteration is the single largest compounding read.
5. `docs/index.md`, then only the entity pages this task touches.
6. `.do-it/design/` (tokens, contracts) and `.do-it/codebase/` if they exist.
7. `AGENTS.md` if present.
8. `.do-it/progress.md` — **tail only**. The memo is the digest.

## Step 2 — Bootstrap (first call after grill)

If `.do-it/changes/` is empty AND no archive exists:

1. **No runnable app?** (no `package.json` / `pyproject.toml` / `*.xcodeproj` / `build.gradle`) → create `.do-it/changes/<date>-F0-shell/` first, with one `ui-shell` task. Follow `${CLAUDE_PLUGIN_ROOT}/references/first-paint.md`. This is what puts a running app in front of the user in iteration 1.
2. Create the change folder for the **first** Must Have feature only. Bootstrap each later feature lazily when its predecessor archives (Step 7b). Writing 12 markdown files before one line of app code delays the first pixel for nothing.

Each folder: `proposal.md` + layer-tagged `tasks.md` with the gate line inserted. Use the PRD's `Layers:` hint; default for software UI features:

```
ui-types → ui-fixtures → ui-component(s) → ui-wire
─── UI-first review gate ───
data-schema → wire-api → wire-swap
```

Mark a task `<!-- par -->` only when you authored it knowing it has no dependency on the preceding unchecked task (`${CLAUDE_PLUGIN_ROOT}/references/parallel-loop.md`).

**Do not end the turn on a bootstrap** — continue straight to Step 3.

## Step 3 — Select the band

If `change-id/task-id` was passed as an argument, that is the band (subject to the gate rule).

Otherwise collect every currently-buildable task and cap the band at `_meta.json.subagent_concurrency` (default 4, hard cap 5). Full rules — eligibility, worktree requirement, barriers, `<!-- par -->` semantics — in `${CLAUDE_PLUGIN_ROOT}/references/parallel-loop.md`.

Short form:

- One task per open change, earliest first, each subject to its own change's gate rule.
- Plus, within a change, consecutive unchecked tasks where every task after the first carries `<!-- par -->`.
- `subagent_concurrency > 1` requires `use_worktrees: true` — enable it and say so once, or fall back to a band of 1. Never fan out into one working tree.
- `gate_strictness: strict` forbids cross-change bands.
- Never cross the layer order, and never put two `ui-types` tasks in one band unless contracts are split per entity.

If nothing qualifies: check completion (→ stop token) or report blockers.

## Step 3.5 — Feature branch (software)

Skip when `branch_per_change: false`, project is `generic`, or it is not a git repo.

```bash
BR="$("${CLAUDE_PLUGIN_ROOT}/scripts/branch-name.sh" <change-id>)"   # from _meta.json.branch_template
if git show-ref --verify --quiet "refs/heads/$BR"; then
  git checkout "$BR"          # existing change → resume its branch
else
  git checkout -b "$BR"       # new change
fi
```

Use the explicit `if`, not `A && B || C` — the `||` form turns a dirty-tree checkout failure into a confusing "branch already exists". If either checkout fails, stop and report the working-tree state; never build on the wrong branch.

- **Serial band:** branch off the **current HEAD**, so features stack (`feat/F1` off `feat/F0`).
- **Parallel band:** branch off `git merge-base <base-branch> HEAD`. Bands cannot stack — their changes start together. Note which mode produced the branch in `progress.md`.
- `use_worktrees: true` → the change runs in `.worktrees/<change-id>/` on the same branch name.

## Step 4 — The UI-first gate

When `_meta.json.frontend_first` is `true`:

```
A data-*, wire-*, or logic task in change X may NOT start while any ui-* task
in change X is unchecked AND tasks.md for X has no <!-- gate-passed: DATE -->.
```

| Candidate layer | Gate state | Action |
| --- | --- | --- |
| `ui-*` | any | Build it. |
| backend | not passed, `ui-*` unchecked | Skip — build the next `ui-*`. |
| backend | all `ui-*` checked, marker missing | **Run the gate now**, continue in the same turn. |
| backend | marker present | Build it. |

**Running the gate** — mechanical + visual, no review subagents. Follow `${CLAUDE_PLUGIN_ROOT}/references/ui-verification.md`. By now every `ui-*` task has already been screenshotted against the warm preview, so this is largely an assertion over captures that exist.

Green → write `<!-- gate-passed: YYYY-MM-DD -->` below the gate line, log the evidence block, continue with backend tasks in the same turn.
Red → treat as REVISE on the responsible `ui-*` task: `iterate-fix`, re-verify once, then PAUSE.
`review_mode: manual` → PAUSE even when green.

This and a `/do-it:review` PASS are the **only** two places the marker may be written.

`gate_strictness` (`strict` / `per-feature` / `soft`) scopes the rule — see `${CLAUDE_PLUGIN_ROOT}/references/layer-ordering.md`.

## Step 5 — Execute

Per-layer recipes: `${CLAUDE_PLUGIN_ROOT}/references/layer-recipes.md`. Build subagents read that file directly — the dispatcher does not need it.

**Before dispatching the first `ui-*` task of a run, warm the preview.** Build subagents screenshot but never boot, so if `.do-it/preview.json` is absent or its pid is dead, *you* start it here per `${CLAUDE_PLUGIN_ROOT}/references/first-paint.md` Steps 1 and 4 — otherwise every UI task in the band reports `screenshot: -` and the run goes blind. Boot once; it stays warm until the run ends.

## Step 6 — Verify the report, then bookkeeping

**Verify first.** Each subagent's summary carries `tests`, `typecheck`, `lint`, `security`, `commit`, `screenshot`, `checkpoint`. At per-feature cadence this is the only thing between a defect and the seven tasks built on top of it — treat it as a gate, not a formality:

| Reported | Action |
| --- | --- |
| all green, commit present | Proceed to bookkeeping. |
| any gate red, or no commit | **Do not check the box.** `iterate-fix` on the root cause, re-run gates. Second consecutive failure on the same task → PAUSE. |
| `security:` blocking | Same as red — and say plainly the credential needs **rotating**; removing it from the diff does not un-leak it. |
| `security:` `[WARN]` | Not blocking. Carry into the memo for the feature review. |
| `screenshot:` blank / console errors | Red. A component that compiles but does not render is not done. |
| `checkpoint:` not NONE | Handle per `safety_stops` / `autonomy_level`: record a `### Decision needed` or `### Needs grill` block and PAUSE. Never guess past it. In a band, the whole loop stops — other workers do not race past a human decision. |

Then bookkeeping — deliberately cheap, and **only the loop thread writes any of it**:

1. Check the box in `tasks.md`, outcome note ≤6 words.
2. Append **one line** to `.do-it/progress.md`: `- {date} {change-id}/{task-id} {layer} {title} — {N}f {sha} {n}t{, shot: path}`. Multi-line blocks are reserved for gate, review, iteration, archive, and decision events.
3. `AGENTS.md` only for discoveries meeting the admission threshold (`${CLAUDE_PLUGIN_ROOT}/skills/retrospect/references/agents-md-template.md`).
4. Rewrite `.do-it/loop-memo.md` (`${CLAUDE_PLUGIN_ROOT}/references/loop-memo-template.md`) — including on manual `/do-it:build` runs. A stale memo actively misleads the next autonomous iteration.
5. *(per-task cadence only)* Run `review-work` / the wiki pass now and apply the verdict before the next band.

Then go straight to the next band. **No review subagents, no wiki pass, no pause** at the default cadence.

**Task done when:** every mechanical gate green (from real output, not assumed) · box checked · one commit · one progress line · memo current.

## Step 7 — Feature complete

Fires when the band's last task was the **last unchecked** in its change AND the gate marker is present (or the change has no UI tasks).

**7a. Feature review.** Apply `${CLAUDE_PLUGIN_ROOT}/skills/review-work/SKILL.md` at feature scope: two subagents dispatched **in one message** — spec compliance and quality+security — over the whole change and the feature diff (`{base}..HEAD`). Skip only if `review_cadence: off`.

Verdict actions: `review-work` Step 3. After 2 consecutive REVISE verdicts on one feature, or on any REJECT, PAUSE → `/do-it:grill`. A REJECT never blind-retries and never archives.

**7b. Archive** (only after PASS):

1. Write the delta `specs/<domain>/spec.md` (ADDED/MODIFIED/REMOVED) and merge it into `.do-it/specs/<domain>/spec.md`.
2. Move `.do-it/changes/<id>/` → `.do-it/changes/archive/<YYYY-MM-DD>-<id>/`.
3. **Leave the feature branch — do NOT merge it** unless `auto_merge: true`. Note in `progress.md` that the branch is ready.
4. Bootstrap the next PRD feature's change folder (Step 2's lazy rule).
5. Dispatch two fresh subagents **in ONE message so they run in parallel** — they touch different files:
   - the **wiki pass** — `${CLAUDE_PLUGIN_ROOT}/references/briefs/wiki-pass.md`, feature scope, `{PLUGIN_ROOT}` filled. Skip if `wiki_cadence: off`.
   - the **retrospective** — `${CLAUDE_PLUGIN_ROOT}/skills/retrospect/SKILL.md`, plugin root passed.

**Feature done when:** every box checked · gate marker present (if UI tasks) · review PASS · `build_cmd` green · delta merged and change archived · wiki pass clean · retrospective appended · memo points at the next change · `${CLAUDE_PLUGIN_ROOT}/scripts/doc-budget.sh` reports clean.

## Step 8 — Dispatch (dispatcher only)

Dispatch a fresh subagent per task in the band, **all `Task` calls in ONE message** so they run in parallel. Use `${CLAUDE_PLUGIN_ROOT}/references/briefs/build-task.md` with every slot filled **including `{PLUGIN_ROOT}`, `{cwd}`, and `{repo_root}`** — subagents cannot resolve `${CLAUDE_PLUGIN_ROOT}`, and an unfilled path silently breaks the script references inside the brief.

Await the whole band, apply every report (Step 6), then evaluate barriers. Never start a band with reports unapplied — an unapplied report is an unticked box, and the next band picks the same task again.

**Do not pause between tasks.** Stop only at gates, archive boundaries, completion, or hard blocks.

## Stop token

Every requirement in `.do-it/specs/` implemented AND no open changes remain:

```
<promise>COMPLETE</promise>
```

Grep-checked by the loop runner. The only "done" signal. Emit it falsely and the safety property breaks.

## Anti-patterns

- ❌ Writing code before the failing test.
- ❌ Writing `<!-- gate-passed -->` from a build subagent, or on a red self-check because the screenshots looked fine.
- ❌ Checking a box while any mechanical gate is red.
- ❌ A build subagent writing `.do-it/**`, `docs/**`, or `AGENTS.md` — its own `.do-it/preview/` screenshot is the only exception.
- ❌ Fanning out into one working tree, or dispatching a band across several messages.
- ❌ Archiving a feature that reviewed REVISE, or skipping the feature-end wiki pass.
- ❌ Mocking the database in the `wire-api` test; hardcoding data in a component; deleting `fixtures.ts` on `wire-swap`.
- ❌ Editing `specs/` directly.

## Reporting

```
Band {n}: {k} tasks
  {change-id}/{task-id} {layer} ✓ {M}f {sha} {n}t{  shot: path}
  ...
Remaining: {count} in this change ({ui} ui, {backend} backend, gate {state}); {n} open changes
Next: {next band | UI-first gate | feature review}
```

Archived:

```
Archived {change-id}: {title} — {N} tasks, review PASS
Wiki {U}u/{C}c, delta merged, branch {branch} ready
Next: {next change}
```

---
name: build-loop
description: >
  Execute Do-it tasks. Reads .do-it/specs/ (current truth) and .do-it/changes/
  (proposals), picks the next buildable band, builds under TDD discipline
  (software) or acceptance-driven (generic), respects the UI-first layer gate,
  and keeps the loop memo current. Product review runs per feature; optional
  knowledge maintenance never blocks code-first delivery. Triggered by
  /do-it:build or an autonomous loop each iteration.
version: 0.8.0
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

Resolve metadata through `${CLAUDE_PLUGIN_ROOT}/scripts/meta-config.sh`:

- `review_cadence` defaults `per-feature`; `per-task` and `off` remain explicit escape hatches.
- `knowledge_maintenance` defaults `false`. Legacy projects without it resolve from `wiki_cadence` (`off` → false; `per-task|per-feature` → true).

| Per **task** — always | Per **feature** — product gate |
| --- | --- |
| Iron Law: failing test first | Feature review — 2 subagents in parallel |
| typecheck, lint, test green | production build green |
| security scan clear | spec delta merged + change archived |
| one commit, box, progress line | optional wiki + retrospective when maintenance is on |
| screenshot for UI work | memo advanced to the next work |

Keep tasks small. Run `/do-it:review <change-id>/<task-id>` manually when a risky task needs earlier judgment.

## Step 1 — Read the world

In order, before anything else:

1. **`.do-it/loop-memo.md`** — the loop's working memory. Read first; it saves re-deriving everything below.
2. **`.do-it/specs/_meta.json`** — read every field. Do not re-infer declared values. (Schema: `${CLAUDE_PLUGIN_ROOT}/references/meta-schema.md` — consult only when a field is unclear, not every iteration.)
3. **`.do-it/changes/`** — open change folders (exclude `archive/`). `tasks.md` is the work queue.
4. **`.do-it/specs/<domain>/spec.md`** for the domain named in the current change's `proposal.md` — **not the whole directory**. It grows a merged delta per feature; reading all of it every iteration is the single largest compounding read.
5. `.do-it/design/` (tokens, foundation, contracts) and `.do-it/codebase/` if they exist.
6. `AGENTS.md` if present — instructions remain load-bearing even when automatic promotion is off.
7. `docs/index.md`, then only touched entity pages, **only when effective `knowledge_maintenance` is true or the task is explicitly documentation-scoped**.
8. `.do-it/progress.md` — **tail only**. The memo is the digest.

## Step 2 — Foundation and lazy bootstrap

Before selecting work, check software projects with UI scope for an archived `F0-foundation`. If none exists, F0 is the priority barrier — even for a brownfield app or a project with older open feature folders.

1. Require `.do-it/design/tokens.json` and `.do-it/design/foundation.json`; if absent, stop with `Next: /do-it:design`. If no open F0 exists, create `.do-it/changes/<date>-F0-foundation/`. Its ordered tasks are:
   - `ui-shell` — scaffold only if no app exists; otherwise verify/reuse it. Establish the application frame, smoke test, warm preview and gallery route.
   - one or more `ui-foundation` tasks — consume `.do-it/design/foundation.json`, wire tokens/theme, reuse existing primitives, then add only missing shared components and their important states.
   - the UI-first gate.
2. While F0 is open, no other change is buildable. Preserve older open folders but do not advance them. New F1 is bootstrapped only after F0 reviews and archives.
3. Backend-only software and generic projects skip F0. Whenever no open change exists and no F0 barrier remains, create the first unarchived Must Have feature.

Features bootstrap lazily, one at a time, when the predecessor archives. Each folder contains `proposal.md` + layer-tagged `tasks.md` with the gate line inserted. Default domain UI order after F0:

```
ui-types → ui-fixtures → ui-component(s) → ui-wire
─── UI-first review gate ───
data-schema → wire-api → wire-swap
```

Mark `<!-- par -->` only for authored independence. Never parallelize F0 past `ui-shell`; foundation primitives may form a later parallel band only when their files and dependencies are disjoint.

Continue straight to Step 3. The deliberate first-paint stop happens after the `ui-shell` task, not after writing bootstrap Markdown.

## Step 3 — Select the band

If `change-id/task-id` was passed as an argument, that is the band (subject to the gate rule).

Otherwise collect every currently-buildable task and cap the band at `_meta.json.subagent_concurrency` (default 4, hard cap 5). Full rules — eligibility, worktree requirement, barriers, `<!-- par -->` semantics — in `${CLAUDE_PLUGIN_ROOT}/references/parallel-loop.md`.

Short form:

- UI project without archived F0 → only the open F0 change is eligible.
- Otherwise one task per open change, earliest first, each subject to its own change's gate rule.
- Plus, within a change, consecutive unchecked tasks where every task after the first carries `<!-- par -->`.
- `subagent_concurrency > 1` requires `use_worktrees: true` — enable it and say so once, or fall back to a band of 1. Never fan out into one working tree.
- `gate_strictness: strict` forbids cross-change bands.
- Never cross the layer order, and never put two `ui-types` tasks in one band unless contracts are split per entity.
- When all UI tasks are checked but the marker is missing, the gate is the next action even if the change has no backend tasks (F0).

If nothing qualifies: run a due gate, otherwise check completion or report blockers.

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

Run this gate for **F0 always**, and for every UI feature when `_meta.json.frontend_first` is `true`:

```
F0 may not archive, and a data-*, wire-* or logic task in change X may not start,
while required ui-* work is unchecked or its tasks.md lacks <!-- gate-passed: DATE -->.
```

| Candidate layer | Gate state | Action |
| --- | --- | --- |
| `ui-*` | any | Build it. |
| backend | not passed, `ui-*` unchecked | Skip — build the next `ui-*`. |
| backend, or feature completion | all `ui-*` checked, marker missing | **Run the gate now**, continue in the same turn. |
| backend | marker present | Build it. |

**Running the gate** — mechanical + visual, no review subagents. Follow `${CLAUDE_PLUGIN_ROOT}/references/ui-verification.md`. By now every `ui-*` task has already been screenshotted against the warm preview, so this is largely an assertion over captures that exist.

Green → write `<!-- gate-passed: YYYY-MM-DD -->` below the gate line, log the evidence block, continue with backend tasks in the same turn.
Red → treat as REVISE on the responsible `ui-*` task: `iterate-fix`, re-verify once, then PAUSE.
`review_mode: manual` → PAUSE even when green.

This and a `/do-it:review` PASS are the **only** two places the marker may be written.

`gate_strictness` (`strict` / `per-feature` / `soft`) scopes the rule — see `${CLAUDE_PLUGIN_ROOT}/references/layer-ordering.md`.

## Step 5 — Execute

Per-layer recipes: `${CLAUDE_PLUGIN_ROOT}/references/layer-recipes.md`. Build subagents read that file directly — the dispatcher does not need it.

**F0 `ui-shell` owns the first preview boot.** Before any later `ui-*` band, reuse it; if `.do-it/preview.json` is absent or dead, the loop thread restarts it per `first-paint.md`. Build subagents screenshot but never boot. Every `ui-foundation`, `ui-component`, and `ui-wire` task must render in the warm gallery/route before its box is checked.

## Step 6 — Verify the report, then bookkeeping

**Verify first.** At per-feature cadence the report is the only thing between a defect and the seven tasks built on top of it — and it is written by the agent being graded. Do not read it and believe it. Re-derive it.

**6a. Refute the report from git.** For every report claiming a commit, before any box is ticked:

```bash
"${CLAUDE_PLUGIN_ROOT}/scripts/verify-report.sh" \
  --cwd <that task's worktree or the repo root> \
  --base <the sha captured for THAT TASK at dispatch> \
  --commit <the sha the report claimed> \
  [--iron-law off] [--no-security] [--rerun-gates --typecheck … --lint … --test …]
```

It asserts the sha exists, that exactly one commit separates it from the task's base, that the diff contains a test file, and that `security-check.sh --range` is clean.

| Flag | When |
| --- | --- |
| `--iron-law off` | `project_type: generic`, or layer `ui-types` — its recipe permits the typecheck itself as the test |
| `--no-security` | `security_scan: false` |
| `--rerun-gates` | `verify_reports: true`. Default false: re-running the suite doubles critical-path wall clock on every green task. The git assertions and the credential scan are always on and cost seconds. |

**The base sha is per task, not per band.** Capture `git -C <cwd> rev-parse HEAD` for each task immediately before dispatching it (Step 8). A change's branch gains one commit per task, so one band-wide base refutes every task after the first.

Exit 1 is a red gate — identical handling to the table below. Never tick a box over a refutation.

**6b. Then read the report.** First word of each slot, literal:

| Reported | Action |
| --- | --- |
| block missing, or any slot unparseable | **Malformed report — red.** Do not check the box; do not guess what it meant. |
| `verify-report.sh` exit 1 | Red. The report disagrees with git. Treat the refutation text as the failure. |
| `tests: pass` · `typecheck: pass` · `lint: pass` · `security: clean` · `commit:` a real sha | Proceed to bookkeeping. |
| any of them `fail`, or `commit: -` | **Do not check the box.** `iterate-fix` on the root cause, re-run gates. Second consecutive failure on the same task → PAUSE. |
| `security: blocking` | Same as red — and say plainly the credential needs **rotating**; removing it from the diff does not un-leak it. |
| `security: warn` | Not blocking. Carry the detail into the memo for the feature review. |
| `screenshot:` blank / console errors | Red. A component that compiles but does not render is not done. |
| `checkpoint:` not NONE | Handle per `safety_stops` / `autonomy_level`: record a `### Decision needed` or `### Needs grill` block and PAUSE. Never guess past it. In a band, the whole loop stops — other workers do not race past a human decision. |

Then bookkeeping — deliberately cheap, and **only the loop thread writes any of it**:

1. Apply every successful report in the completed band: check its box in `tasks.md`, outcome note ≤6 words.
2. Append **one line per successful task** to `.do-it/progress.md`: `- {date} {change-id}/{task-id} {layer} {title} — {N}f {sha} {n}t{, shot: path}`. Multi-line blocks are reserved for gate, review, iteration, archive, and decision events.
3. When effective `knowledge_maintenance` is true, admit `reusable:` discoveries to `AGENTS.md` only at the existing threshold. In code-first mode, carry immediate operational facts in the memo and do not promote them automatically.
4. After **all reports in the band are applied**, rewrite `.do-it/loop-memo.md` once (`${CLAUDE_PLUGIN_ROOT}/references/loop-memo-template.md`). Also refresh it immediately before any turn end or PAUSE.
5. Legacy per-task review/wiki runs only when its explicit cadence requests it; wiki additionally requires effective knowledge maintenance.

Then go straight to the next band. Default code-first cadence dispatches no documentation workers.

**Task done when:** every mechanical gate green (from real output, not assumed) · box checked · one commit · one progress line. **Band done when:** every report applied · memo current.

## Step 7 — Feature complete

Fires when the band's last task was the **last unchecked** in its change AND the gate marker is present (or the change has no UI tasks).

**7a. Feature review.** Apply `${CLAUDE_PLUGIN_ROOT}/skills/review-work/SKILL.md` at feature scope: two subagents dispatched **in one message** — spec compliance and quality+security — over the whole change and the feature diff (`{base}..HEAD`). Skip only if `review_cadence: off`.

Verdict actions: `review-work` Step 3. After 2 consecutive REVISE verdicts on one feature, or on any REJECT, PAUSE → `/do-it:grill`. A REJECT never blind-retries and never archives.

**7b. Archive** (only after PASS):

1. Write the delta `specs/<domain>/spec.md` (ADDED/MODIFIED/REMOVED) and merge it into `.do-it/specs/<domain>/spec.md`.
2. For F0, verify `.do-it/design/foundation.json` exists, every declared primitive is implemented and gallery-tested, and the shell/foundation screenshots are present. A missing or stale foundation is REVISE, not archive.
3. Move `.do-it/changes/<id>/` → `.do-it/changes/archive/<YYYY-MM-DD>-<id>/`.
4. **Leave the feature branch — do NOT merge it** unless `auto_merge: true`. Note in `progress.md` that the branch is ready.
5. After F0 archives, bootstrap F1. Otherwise bootstrap the next PRD feature (Step 2's lazy rule).
6. Resolve `knowledge_maintenance`. When false, stop the archive path here. When true, dispatch the wiki pass and retrospective as two fresh subagents **in ONE message**; their own skills own documentation validation. An explicit legacy `wiki_cadence: off` skips the wiki pass, but manual commands remain available.

**Feature done when:** every box checked · gate marker present (if UI tasks) · review PASS · `build_cmd` green · delta merged and change archived · memo points at the next change. When maintenance is enabled, its requested passes must also finish cleanly; documentation health never blocks code-first completion.

## Step 8 — Dispatch (dispatcher only)

Dispatch a fresh subagent per task in the band, **all `Task` calls in ONE message** so they run in parallel. Use `${CLAUDE_PLUGIN_ROOT}/references/briefs/build-task.md` with every slot filled **including `{PLUGIN_ROOT}`, `{cwd}`, and `{repo_root}`** — subagents cannot resolve `${CLAUDE_PLUGIN_ROOT}`, and an unfilled path silently breaks the script references inside the brief.

**Before each dispatch, record that task's base sha** — `git -C <its cwd> rev-parse HEAD`. Step 6a needs one per task. Keep them in the band's working notes; they are not written to `.do-it/`.

Layer → subagent type, when `_meta.json.model_tiers` names one: `${CLAUDE_PLUGIN_ROOT}/references/model-tiers.md`. Empty `model_tiers` (the default) means the plain `do-it-builder` type everywhere.

Hand the subagent the **absolute path** to the brief plus the filled slots rather than re-inlining its whole body. It reads the file itself.

Await the whole band, apply every report (Step 6), then evaluate barriers. Never start a band with reports unapplied — an unapplied report is an unticked box, and the next band picks the same task again.

**Do not pause between tasks.** Stop only at gates, archive boundaries, completion, or hard blocks.

## Step 8b — Dispatch via a workflow (opt-in, interactive only)

Numbered, and evaluated in order. Full contract: `${CLAUDE_PLUGIN_ROOT}/references/workflow-band.md`.

1. **Inside `/do-it:loop` or `/do-it:ralph`** → Step 8, unchanged. Stop. A background band has nothing to await into, and nothing on disk records it in flight, so the next iteration would dispatch a second concurrent band into the same worktree.
2. **`--workflow` not passed** → Step 8. Opt-in, and it stays opt-in.
3. **`Workflow` absent, or the probe has not passed on this host** → Step 8, noted once in the memo.
4. Otherwise resolve `${CLAUDE_PLUGIN_ROOT}` to a literal absolute path and call `Workflow({scriptPath: "<abs>/workflows/build-band.js", args: {…}})`. The loop thread has already created the worktrees, captured each task's `baseSha`, and resolved each task's `agentType`.
5. **Any Workflow error** → Step 8, unchanged, noted once in the memo.
6. On completion, parse the `BAND_RESULT` log line and run **Step 6 unchanged** — `verify-report.sh` per task with that task's own base sha, then bookkeeping. A schema proves the report is well-formed; it never proves it is true. Do not run `loop-guard.sh` or start another band before the notification arrives.

What it changes: the report edge is schema-validated, and each task runs on its layer's tier under one dispatch object. What it does not change: the brief, the gates, the verification, the bookkeeping, or who writes what.

## Stop token

Required F0 foundation archived (UI projects), every `.do-it/specs/` requirement implemented, and no open changes remain:

```
<promise>COMPLETE</promise>
```

Grep-checked by the loop runner. The only "done" signal. Emit it falsely and the safety property breaks.

## Anti-patterns

- ❌ Writing code before the failing test.
- ❌ Writing `<!-- gate-passed -->` from a build subagent, or on a red self-check because the screenshots looked fine.
- ❌ Checking a box while any mechanical gate is red, or on a report `verify-report.sh` refuted.
- ❌ Trusting a report's `commit:` sha without re-deriving it from git. The agent that wrote the report is the agent being graded.
- ❌ A build subagent writing `.do-it/**`, `docs/**`, or `AGENTS.md` — its own `.do-it/preview/` screenshot is the only exception.
- ❌ Fanning out into one working tree, or dispatching a band across several messages.
- ❌ Dispatching `workflows/build-band.js` from inside a loop, or with `isolation: 'worktree'` — Workflow's worktree is ephemeral and would strand or discard the change's commits.
- ❌ Archiving a feature that reviewed REVISE, or skipping maintenance when effective `knowledge_maintenance` explicitly enables it.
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
Delta merged, branch {branch} ready{, maintenance complete | , maintenance deferred}
Next: {next change}
```

---
name: build-loop
description: >
  Execute one task from the Do-it project. Reads .do-it/specs/ (current truth)
  and .do-it/changes/ (proposals), picks the next open change's next unchecked
  task, builds it under TDD discipline (software) or acceptance-driven (generic),
  respects the UI-first layer gate, and keeps the loop memo current. Judgment
  review and the docs/ wiki pass run once per FEATURE by default, not per task.
  Triggered by /do-it:build, or by an autonomous loop (/do-it:loop, or the
  legacy /do-it:ralph) on each iteration.
version: 0.5.0
---

# Build Loop — one task per call

The core of Do-it. One invocation = one task. Whether called interactively (`/do-it:build`) or autonomously (`/do-it:loop`, or the legacy `/do-it:ralph`), the discipline is identical — it survives the mode switch. In the autonomous loop the build runs **inside a fresh `Task` subagent** (one task, then return a summary) so the loop thread's context stays lean across many iterations; the discipline below is exactly what that subagent follows.

**Decision checkpoints.** If executing a task would require a destructive/irreversible action (data-loss migration, history rewrite, secrets/payments/external side effects) or hinges on an ambiguous/contradictory requirement, **stop — do not guess**. Record the decision needed in `.do-it/progress.md` and report it back; in an autonomous run that block is what stops the loop (`loop-guard.sh` reports `state=stop` under `/do-it:loop`; the contract emits `<promise>PAUSE</promise>` under `/do-it:ralph`), per `_meta.json.autonomy_level`.

This skill is the **layer-aware OpenSpec executor**. Features in the PRD become change folders. Each change folder has a `tasks.md` with layer-tagged tasks. The loop walks them in order, enforcing the UI-first gate per feature, then archives the change and merges its delta into `.do-it/specs/`.

## Iron Law (software projects)

```
NO PRODUCTION CODE WITHOUT A FAILING TEST FIRST
```

If you write code before the test, **delete it**. Don't keep it as "reference". Don't "adapt" it. Don't comment it out. Delete it, write the test, then write the code again.

Thinking "skip TDD just this once"? **Stop. That's rationalization.**

## Generic projects

```
NO ARTIFACT SECTION WITHOUT EXPLICIT ACCEPTANCE CRITERIA FIRST
```

Restate the task's acceptance criteria at the top of your work. Build the section. Verify each criterion is met before checking the task.

## Cadence — what runs per task vs per feature (v0.10)

The MVP path is: **build fast, verify continuously, judge once.** Read `review_cadence` and `wiki_cadence` from `_meta.json` (both default `per-feature`) and follow the right column.

| Per **task**, always — mechanical, no LLM reviewers | Per **feature** (at the change's last task, before archive) |
| --- | --- |
| Iron Law: failing test first | Feature review — 2 fresh subagents **in parallel** over the whole change (`review-work` skill) |
| `typecheck_cmd`, `lint_cmd`, `test_cmd` green | `build_cmd` green |
| `security-check.sh` — no blocking findings | Wiki pass — one subagent over the whole feature diff (`references/briefs/wiki-pass.md`) |
| One commit, box checked, one-line `progress.md` entry | Retrospective — one fresh subagent |
| Memo updated | Spec delta written, change archived |

Plus, once per feature at the UI-first gate: the mechanical self-check + real UI verification (`references/ui-verification.md`).

**Why.** A per-task LLM review reloads the spec, the diff, and the test output from cold every single task — four subagent dispatches per task, most of them re-reading the same context to re-confirm what the test suite already proved. Reviewing once per feature costs `N + 4` dispatches instead of `4N`, and a feature-scoped reviewer can catch what a task-scoped one structurally cannot: incoherence between tasks, a later task regressing an earlier one, and duplication that only becomes visible across the whole change.

**What it costs you:** a design mistake in task 2 surfaces at task 8, not task 3. Mitigations, in order of preference: keep tasks small so the blast radius is small; run `/do-it:review <change-id>/<task-id>` by hand at a genuinely risky task; or set `review_cadence: per-task` for a project where that risk is the norm (auth, payments, migrations).

**`review_cadence: per-task`** restores the pre-0.10 behavior — review after every task, wiki pass after every task, verdict applied before the next task starts. Everything below marked *(per-feature)* then happens per task instead.

## Process

### Step 1: Read the world

In order, before doing anything else:

0. **`.do-it/loop-memo.md`** if present — the loop's working memory (what's in flight, what's been tried and failed). Read before anything else; it saves re-deriving state from the files below.
1. **`docs/index.md`** — LLM Wiki entry point.
2. **`.do-it/specs/_meta.json`** — project metadata. **Read every field.** Defines the tooling commands (`typecheck_cmd`, `lint_cmd`, `test_cmd`), the gate strictness, the worktree mode, the commit convention, and the adapter-pattern paths. Full schema reference at `${CLAUDE_PLUGIN_ROOT}/references/meta-schema.md`. Do NOT re-infer values that are already declared here.
3. **`.do-it/specs/`** — every spec file. Current truth.
4. **`.do-it/changes/`** — open change folders (exclude `archive/`).
5. **`.do-it/codebase/`** if exists — brownfield map.
6. **`.do-it/design/`** if exists — tokens + components + **`data/contracts.ts`** (the typed interface shared by fixtures + api + UI).
7. **`.do-it/progress.md`** — last few entries.
8. **`AGENTS.md`** at project root if present.

### Step 2: Bootstrap (first call after grill)

If `.do-it/changes/` is empty AND no archive exists: this is the first build call. Bootstrap from PRD §7.

For each Must Have and Should Have feature, create:

```
.do-it/changes/<YYYY-MM-DD>-<F-id>-<slug>/
├── proposal.md
└── tasks.md      (layer-tagged, with the UI-first gate inserted)
```

Use the PRD's `Layers:` hint if present. Default for software UI features:

```
ui-types → ui-fixtures → ui-component(s) → ui-wire
─── UI-first review gate ───
data-schema → wire-api → wire-swap
```

After bootstrapping: interactively (`/do-it:build`), report and exit — the next `/do-it:build` executes tasks. **Inside the autonomous loop, do not end the turn here** — report the bootstrap in one line and continue straight to Step 3 with the first task (ending the turn on a bootstrap also burns a no-progress iteration).

### Step 3: Pick the next task

If `change-id/task-id` was passed as an argument, use it (subject to the gate rule).

Otherwise:

1. Find the earliest open change folder.
2. Read its `tasks.md`. Find the first unchecked task.
3. Apply the gate rule (Step 4).

If no qualifying task in the earliest open change, move to the next. If nothing qualifies, check completion (→ stop token) or report blockers.

### Step 3.5: Ensure the change's feature branch (software projects)

Once the task's change is known, make sure you're on that change's own branch **before** building — never commit feature work onto the base branch. Skip if `branch_per_change` is `false`, the project is `generic`, or it's not a git repo.

```bash
BR="$("${CLAUDE_PLUGIN_ROOT}/scripts/branch-name.sh" <change-id>)"   # from _meta.json.branch_template
if git show-ref --verify --quiet "refs/heads/$BR"; then
  git checkout "$BR"          # existing change → resume its branch
else
  git checkout -b "$BR"       # new change → branch off the CURRENT HEAD (features stack)
fi
```

Use the explicit `if`, not `A && B || C`: when the checkout of an existing branch fails (dirty tree), the `||` form runs `checkout -b` and reports a confusing "branch already exists" instead of the real problem. If either checkout fails, stop and report the working-tree state — do not build on the wrong branch.

- **One branch per change**, created off the **current HEAD** the first time the change is touched (so features stack — `feature/<F1>` branches off `feature/<F0>`). Later tasks of the same change just check it out.
- With `use_worktrees: true`, the change runs in `.worktrees/<change-id>/` on the same branch name (see the `worktrees` skill) — don't also branch the main tree.
- On the change's first task, note the branch in `progress.md`.

### Step 4: The UI-first gate

If `_meta.json.frontend_first` is `true`:

```
A data-*, wire-*, or logic task in change X may NOT be started while
any ui-* task in change X is unchecked AND tasks.md for change X does
not contain the comment <!-- gate-passed: YYYY-MM-DD -->.
```

Decision table:

| Candidate task layer | Gate state                               | Action                                                                  |
| -------------------- | ---------------------------------------- | ----------------------------------------------------------------------- |
| `ui-*`               | (any)                                    | Build it.                                                               |
| backend layer        | Gate NOT passed, `ui-*` unchecked        | Skip — build the next `ui-*` instead.                                   |
| backend layer        | All `ui-*` checked, gate comment missing | **Run the gate now** (below), then continue in the same turn.           |
| backend layer        | Gate comment present                     | Build it.                                                               |

**Running the gate (v0.10 — mechanical + visual, no review subagents).** Follow `${CLAUDE_PLUGIN_ROOT}/references/ui-verification.md`. In short:

1. **Self-check** in this thread, ~0 tokens: all `ui-*` boxes checked · `build_cmd` green · `test_cmd` green · `typecheck_cmd`/`lint_cmd` clean · `security-check.sh --range <base>..HEAD` clean · no UI file imports from `mock_data_dir` (the adapter boundary).
2. **Drive the real UI** per `_meta.json.ui_verify` (`auto` resolves from `platforms`: mobile → argent, web → Playwright MCP; ambiguous or unset → ask once with `AskUserQuestion` and persist the answer to `_meta.json`). Screenshot each new screen; assert the fixture data renders and the console is clean.
3. **Green** → write `<!-- gate-passed: YYYY-MM-DD -->` below the gate line, log the evidence block to `progress.md`, continue with backend tasks in the same turn.
   **Red** → treat as a REVISE on the responsible `ui-*` task: `iterate-fix`, re-verify once, and on a second failure emit `<promise>PAUSE</promise>`.
   **`review_mode: manual`** → PAUSE even when green, so a human looks at the UI first.

Neither argent nor Playwright is required: if the resolved driver is unavailable, fall back to the project's own e2e command, else to `manual`. Never fail a gate because a tool isn't installed.

This and a `/do-it:review` PASS are the **only** two places the gate marker may be written.

**Scope of the gate — `_meta.json.gate_strictness`** (default `per-feature`; read it, don't assume):

| Setting | What "gate passed" must be true of |
|---|---|
| `strict` | **Every** change's UI tasks are gate-passed before *any* backend task starts, anywhere. Before building a backend task, check the gate state of all open changes — if any change still has unchecked `ui-*` tasks or a missing marker, build that UI task instead. |
| `per-feature` (default) | The table above, applied within the task's own change. Different changes may sit at different stages. |
| `soft` | The table above, except a backend task may start while its own change's UI is incomplete **when the change's `proposal.md` declares a `depends_on` naming that backend work as a prerequisite for another change**. Record the reason in `progress.md`. |

If the gate fails or `review_mode: manual` pauses it, report clearly:

```
UI-first gate on {change-id}: {PASSED | PAUSED | FAILED}
  All ui-* tasks complete: T1, T2, T3, T4, T5
  Self-check: build ✓ tests ✓ types ✓ lint ✓ security ✓ adapter-boundary ✓
  UI verified via: {argent <device> | playwright <browser> | manual | none}
  Backend tasks {unblocked | still blocked}: T6 (data-schema), T7 (wire-api), T8 (wire-swap)

Next: {continuing with T6 | your eyes on {routes}, then /do-it:loop to resume}
```

### Step 5: Execute the task — per layer

#### `ui-types`

Extend `.do-it/design/data/contracts.ts` for this feature's entity. Project-local `src/data/types.ts` re-exports. The contract must include the entity type, the hook result type, and the hook signature type. See `${CLAUDE_PLUGIN_ROOT}/references/adapter-pattern.md`.

#### `ui-fixtures`

`src/data/fixtures.ts` with hardcoded realistic data (10-20 items). Export a hook conforming to the contract:

```typescript
export const useBoardGames: UseBoardGames = () => ({
  games: SAMPLE_GAMES,
  isLoading: false,
  error: null,
});
```

#### `ui-component`

Iron Law: failing test that the component renders fixture data → build component using the hook from `src/hooks/` → watch pass.

**Components import from `hooks/`, never `data/`.** That's the swap point.

#### `ui-wire`

Wire into routing/navigation. Iron Law on the route.

#### `data-schema`

Iron Law. Migration + failing schema-shape test.

#### `wire-api`

Iron Law. Endpoint + failing test on response shape.

#### `wire-swap`

The mechanical swap. Change `hooks/useX.ts` factory to point at `data/api.ts`. **Move `fixtures.ts` to `src/test/fixtures/` — don't delete.** Iron Law: failing E2E that the screen hits the real endpoint.

#### `logic`

Iron Law. Failing test → minimal code → pass.

#### Generic project (any layer)

Restate criteria. Build artifact. Walk through criteria explicitly. If a criterion can't be satisfied, stop and ask.

### Step 6: After each task — the mechanical gate, then light bookkeeping

**First, verify the build subagent's report.** Its summary block carries `tests`, `typecheck`, `lint`, `security`, `commit`, `checkpoint`. This is the only thing standing between a defect and the seven tasks built on top of it, so treat it as a gate, not a formality:

| Reported | Action |
| --- | --- |
| all gates green, commit present | Proceed to bookkeeping below. |
| any gate red, or no commit | **Do not check the box.** Apply `iterate-fix` on the failure's root cause, re-run the gates. Second consecutive failure on the same task → `<promise>PAUSE</promise>`. |
| `security:` has blocking findings | Same as red, and say plainly that the credential needs rotating — removing it from the diff does not un-leak it if it was ever pushed. |
| `checkpoint:` is not NONE | Handle per `safety_stops` / `autonomy_level` — record a `### Decision needed` or `### Needs grill` block and PAUSE. Never guess past it. |
| `security:` has `[WARN]` lines | Not blocking. Carry them forward in the memo so the feature review sees them. |

Then, bookkeeping — deliberately cheap:

1. Check the task's box in `tasks.md` with a short outcome note.
2. Append **one line** to `.do-it/progress.md`: `- [{date}] {change-id}/{task-id} {title} — {N} files, {sha}, tests {n} passed{, warnings: …}`. The full multi-line block is reserved for gate, review, iteration, and archive events; a block per task is what made `progress.md` unreadable and expensive to skim.
3. Update `AGENTS.md` only for discoveries meeting the **admission threshold** (`${CLAUDE_PLUGIN_ROOT}/skills/retrospect/references/agents-md-template.md`): cost >1 attempt to discover, or applies to ≥2 future tasks; ≤2 lines, dated; respect the 150-line cap.
4. Update `.do-it/loop-memo.md` per `${CLAUDE_PLUGIN_ROOT}/references/loop-memo-template.md` (rolling overwrite, ≤80 lines) whenever it exists — **including manual `/do-it:build` runs**. The loop reads the memo before anything else, so a stale memo from a manual session actively misleads the next autonomous iteration. In the loop this is the loop thread's job; build subagents never write it.
5. *(per-task cadence only)* If `review_cadence: per-task`, run the `review-work` skill now and apply its verdict before the next task. If `wiki_cadence: per-task`, dispatch the wiki pass brief now, scoped to this task.

**Task is done when** (all boxes):
- [ ] every mechanical gate green (tests, typecheck, lint, security) — verified from real output, not assumed
- [ ] box checked in `tasks.md`; one commit (software) per `commit_convention`
- [ ] one-line `progress.md` entry appended
- [ ] any AGENTS.md addition meets the admission threshold
- [ ] (loop) memo current

Then go straight to the next task. **No review subagents, no wiki pass, no pause** — at the default cadence those all happen once, at Step 7.

### Step 7: Feature complete — review, then archive *(per-feature)*

Fires when this task was the **last unchecked** in its change AND the gate-passed comment is present (or the change has no UI tasks). This is where all the judgment work of the feature happens, in one place.

**7a. Feature review.** Apply the `review-work` skill (`${CLAUDE_PLUGIN_ROOT}/skills/review-work/SKILL.md`) at **feature scope**: two fresh subagents dispatched **in parallel in a single message** — spec compliance and quality+security — both over the whole change and the whole feature diff (`{base}..HEAD`). Skip only if `review_cadence: off`.

Apply the combined verdict before anything else happens:

| Verdict | Action |
| --- | --- |
| **PASS** | Continue to 7b. |
| **REVISE** | Apply `iterate-fix` to the issues, scoped to the `Blocking tasks` the reviewers named — not the whole feature. Commit the fixes, then **re-run 7a on the same feature**; an unreviewed fix is not done. After 2 consecutive REVISE verdicts on one feature, stop and `<promise>PAUSE</promise>` → `/do-it:grill`. |
| **REJECT** | Uncheck **only** the `Blocking tasks` in `tasks.md`, add `<!-- last_reject_reason: top 3 issues -->` to each, append the verdict, and `<promise>PAUSE</promise>` → `/do-it:grill`. Never blind-retry a REJECT. The feature does not archive. |

**7b. Archive** (only after a PASS):

1. Write the delta `specs/<domain>/spec.md` (ADDED/MODIFIED/REMOVED).
2. Move `.do-it/changes/<id>/` → `.do-it/changes/archive/<YYYY-MM-DD>-<id>/`.
3. Merge the delta into `.do-it/specs/<domain>/spec.md`.
4. **Leave the feature branch — do NOT merge it** (unless `_meta.json.auto_merge` is `true`). Append `progress.md`: "Archived {change-id}. Branch `{branch}` ready — merge or open a PR when you like." The next change branches off the current HEAD, stacking on top.
5. Dispatch two fresh subagents (parallel is fine — they touch different files):
   - the **wiki pass** — `${CLAUDE_PLUGIN_ROOT}/references/briefs/wiki-pass.md`, feature scope, `{PLUGIN_ROOT}` filled. Skip if `wiki_cadence: off`.
   - the **retrospective** — `${CLAUDE_PLUGIN_ROOT}/skills/retrospect/SKILL.md`, passing the resolved plugin root.

**Feature is done when** (all boxes):
- [ ] every task box checked; gate marker present (if the change has UI tasks)
- [ ] feature review returned PASS (or `review_cadence: off`)
- [ ] `build_cmd` green over the final state
- [ ] spec delta written and merged; change folder moved to `archive/`
- [ ] wiki pass returned `wiki-check: clean` (or `wiki_cadence: off`)
- [ ] retrospective appended its `### Retrospective` block
- [ ] memo updated to point at the next change

### Step 8: Subagent dispatch (dispatcher-only — ignore this step if you ARE the build subagent)

For tasks touching more than ~2 files or any task inside the autonomous loop, dispatch a fresh subagent via `Task` using the shared brief at `${CLAUDE_PLUGIN_ROOT}/references/briefs/build-task.md` with **every slot filled, including `{PLUGIN_ROOT}`** (subagents cannot resolve `${CLAUDE_PLUGIN_ROOT}` themselves — an unfilled path silently breaks the skill/script references inside the brief). The subagent runs Step 5 and its mechanical gates only, then reports the summary block; the dispatcher verifies that block (Step 6) and owns Step 7.

**Do not pause between tasks within a change.** Stop only at gates, archive boundaries, completion, or hard blocks.

## Stop token

If every requirement in `.do-it/specs/` is implemented AND no open changes remain:

```
<promise>COMPLETE</promise>
```

Grep-checked by the loop runner. The only "done" signal. Emit falsely and the safety property breaks.

## Anti-patterns

- ❌ Writing code before the failing test (software).
- ❌ Writing the `<!-- gate-passed -->` comment from a build subagent. Only the gate procedure (Step 4) or a `/do-it:review` PASS writes it.
- ❌ Folding `ui-types` and `ui-component` into one task. Granularity is the contract.
- ❌ Bundling two tasks into one commit.
- ❌ Editing `specs/` directly.
- ❌ Checking a task's box while any mechanical gate is red. Cheap cadence only works because the gates are non-negotiable.
- ❌ Dispatching review subagents per task at the default cadence. That's the cost you just removed.
- ❌ Archiving a feature that hasn't been reviewed, or that reviewed REVISE.
- ❌ Skipping the feature-end wiki pass. Per-feature docs are the deal; no docs at all is not.
- ❌ Mocking the database in the wire-api test.
- ❌ Hardcoding data in a component. Always go through `hooks/`.
- ❌ Deleting `fixtures.ts` on wire-swap. Move to `src/test/fixtures/`.

## Reporting

After completing one task (keep it to these lines — the memo holds the detail):

```
Built {change-id}/{task-id}: {Title} ({layer-tag})
- {M} files, commit {hash}; tests {n} passed, types/lint clean, security {clean|N warnings}
- Remaining in this change: {count} ({ui_remaining} ui, {backend_remaining} backend, gate {state})
- Remaining open changes: {count}

Next: {change-id}/{next-task-id} (continuing) | UI-first gate | feature review
```

If the feature was reviewed and archived:

```
Archived {change-id}: {Title}
- {N} tasks; feature review PASS (spec {n} criteria, quality {m} issues resolved)
- Wiki: {U} pages updated, {C} created, wiki-check clean
- Delta merged into specs/{domain}/spec.md; branch {branch} ready to merge/PR
- Remaining open changes: {count}. /do-it:build continues with {next change}.
```

If `<promise>COMPLETE</promise>` emitted:

```
All specs satisfied. No open changes. Project complete.
```

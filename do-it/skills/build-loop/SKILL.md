---
name: build-loop
description: >
  Execute one task from the Do-it project. Reads .do-it/specs/ (current truth)
  and .do-it/changes/ (proposals), picks the next open change's next unchecked
  task, builds it under TDD discipline (software) or acceptance-driven (generic),
  respects the UI-first layer gate, ingests the result into docs/, keeps the
  loop memo current. Triggered by /do-it:build, or by the autonomous Ralph
  loop on each iteration.
version: 0.4.0
---

# Build Loop — one task per call

The core of Do-it. One invocation = one task. Whether called interactively (`/do-it:build`) or autonomously (the in-session `/do-it:ralph` loop), the contract is identical — discipline survives mode switches. In the autonomous loop the build runs **inside a fresh `Task` subagent** (one task, then return a summary) so the loop thread's context stays lean across many iterations; the discipline below is exactly what that subagent follows.

**Decision checkpoints.** If executing a task would require a destructive/irreversible action (data-loss migration, history rewrite, secrets/payments/external side effects) or hinges on an ambiguous/contradictory requirement, **stop — do not guess**. Record the decision needed in `.do-it/progress.md` and report it back; in the loop, the contract surfaces it via `<promise>PAUSE</promise>` per `_meta.json.autonomy_level`.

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
| backend layer        | All `ui-*` checked, gate comment missing | **Exit non-stop**: "UI-first gate reached on {change-id}; run /do-it:review". |
| backend layer        | Gate comment present                     | Build it.                                                               |

**Scope of the gate — `_meta.json.gate_strictness`** (default `per-feature`; read it, don't assume):

| Setting | What "gate passed" must be true of |
|---|---|
| `strict` | **Every** change's UI tasks are gate-passed before *any* backend task starts, anywhere. Before building a backend task, check the gate state of all open changes — if any change still has unchecked `ui-*` tasks or a missing marker, build that UI task instead. |
| `per-feature` (default) | The table above, applied within the task's own change. Different changes may sit at different stages. |
| `soft` | The table above, except a backend task may start while its own change's UI is incomplete **when the change's `proposal.md` declares a `depends_on` naming that backend work as a prerequisite for another change**. Record the reason in `progress.md`. |

If exiting at the gate, report clearly:

```
Reached UI-first gate on {change-id}.
  All ui-* tasks complete: T1, T2, T3, T4, T5
  Backend tasks blocked: T6 (data-schema), T7 (wire-api), T8 (wire-swap)

Next: /do-it:review {change-id}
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

### Step 6: After each task — bookkeeping

1. Check the task's box in `tasks.md` with outcome details.
2. Append to `.do-it/progress.md` (one block per task).
3. Update `AGENTS.md` only for discoveries meeting the **admission threshold** (`${CLAUDE_PLUGIN_ROOT}/skills/retrospect/references/agents-md-template.md`): cost >1 attempt to discover, or applies to ≥2 future tasks; ≤2 lines, dated; respect the 150-line cap.
4. Run docs/ **Ingest** (LLM Wiki skill — per-task, including its Step 0 review.md fixes and its done-when checklist).
5. Update `.do-it/loop-memo.md` per `${CLAUDE_PLUGIN_ROOT}/references/loop-memo-template.md` (rolling overwrite, ≤80 lines) whenever it exists — **including manual `/do-it:build` runs**. The loop reads the memo before anything else, so a stale memo from a manual session actively misleads the next autonomous iteration. In the loop this is the loop thread's job; build subagents never write it.

**Task is done when** (all boxes):
- [ ] box checked in `tasks.md`; one commit (software) per `commit_convention`
- [ ] `progress.md` block appended
- [ ] wiki Ingest ran and passed its own done-when checklist
- [ ] any AGENTS.md addition meets the admission threshold
- [ ] (loop) memo current

### Step 7: After each completed change — archive

If this task was the **last unchecked** AND the gate-passed comment is present (or the change has no UI tasks):

1. Write the delta `specs/<domain>/spec.md` (ADDED/MODIFIED/REMOVED).
2. Move `.do-it/changes/<id>/` → `.do-it/changes/archive/<YYYY-MM-DD>-<id>/`.
3. Merge the delta into `.do-it/specs/<domain>/spec.md`.
4. **Leave the feature branch — do NOT merge it** (unless `_meta.json.auto_merge` is `true`). Append `progress.md`: "Archived {change-id}. Branch `{branch}` ready — merge or open a PR when you like." The next change branches off the current HEAD, stacking on top.
5. Run the **retrospective** — dispatch a fresh subagent on the `retrospect` skill (`${CLAUDE_PLUGIN_ROOT}/skills/retrospect/SKILL.md`) — and the wiki **Consolidate** operation (llm-wiki skill). Both belong to the archive boundary, not to individual tasks.

### Step 8: Subagent dispatch (dispatcher-only — ignore this step if you ARE the build subagent)

For tasks touching more than ~2 files or any task inside the autonomous loop, dispatch a fresh subagent via `Task` using the shared brief at `${CLAUDE_PLUGIN_ROOT}/references/briefs/build-task.md` with **every slot filled, including `{PLUGIN_ROOT}`** (subagents cannot resolve `${CLAUDE_PLUGIN_ROOT}` themselves — an unfilled path silently breaks the skill/script references inside the brief). The subagent runs Step 5 only and reports the summary block; the dispatcher verifies, reviews, then does Steps 6–7.

**Do not pause between tasks within a change.** Stop only at gates, archive boundaries, completion, or hard blocks.

## Stop token

If every requirement in `.do-it/specs/` is implemented AND no open changes remain:

```
<promise>COMPLETE</promise>
```

Grep-checked by the loop runner. The only "done" signal. Emit falsely and the safety property breaks.

## Anti-patterns

- ❌ Writing code before the failing test (software).
- ❌ Writing the `<!-- gate-passed -->` comment yourself. Only `/do-it:review` does that.
- ❌ Folding `ui-types` and `ui-component` into one task. Granularity is the contract.
- ❌ Bundling two tasks into one commit.
- ❌ Editing `specs/` directly.
- ❌ Skipping the docs ingest.
- ❌ Mocking the database in the wire-api test.
- ❌ Hardcoding data in a component. Always go through `hooks/`.
- ❌ Deleting `fixtures.ts` on wire-swap. Move to `src/test/fixtures/`.

## Reporting

After completing one task:

```
Built {change-id}/{task-id}: {Title} ({layer-tag})
- {N} acceptance criteria satisfied
- {M} files changed, commit {hash if software}
- docs/ ingest: {pages updated}
- Remaining tasks in this change: {count}  ({ui_remaining} ui, {backend_remaining} backend, gate {state})
- Remaining open changes: {count}

Next: /do-it:build (or /do-it:review if gate reached, or /do-it:status for the dashboard).
```

If archived:

```
Archived {change-id}: {Title}
- All {N} tasks complete; delta merged into specs/{domain}/spec.md.
- Remaining open changes: {count}. /do-it:build continues with {next change}.
```

If `<promise>COMPLETE</promise>` emitted:

```
All specs satisfied. No open changes. Project complete.
```

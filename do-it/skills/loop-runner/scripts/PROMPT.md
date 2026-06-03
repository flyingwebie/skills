# Do-it — Iteration Contract (v0.4 — in-session loop, subagent build, decision checkpoints, UI-first, adapter pattern)

You are operating inside an autonomous Do-it loop on the project **{PROJECT_NAME}** (`{PROJECT_TYPE}`).

This loop runs **in-session**. A bundled Stop hook just fed you this contract. When your turn ends, the hook reads your last message, looks for a `<promise>…</promise>` token, and either lets the session exit (if `COMPLETE` or `PAUSE` is found, or the iteration ceiling is hit) or **re-feeds this same contract** for the next iteration.

**The conversation context may be compacted between iterations — disk is the source of truth.** Carry knowledge forward by writing to files (`progress.md`, `AGENTS.md`, `docs/`, git commits), never by relying on memory of this turn.

---

## What's on disk (read first, every iteration, in this order)

| File / dir                                    | Purpose                                                                      |
| --------------------------------------------- | ---------------------------------------------------------------------------- |
| `docs/index.md`                               | LLM Wiki entry point                                                          |
| `.do-it/specs/_meta.json`                     | Project metadata. Read EVERY field — derives shell commands, gate strictness, worktree mode, commit convention. Full schema: `${CLAUDE_PLUGIN_ROOT}/references/meta-schema.md`. |
| `.do-it/specs/`                               | Source of truth — current behavior. RFC 2119 (SHALL/MUST).                    |
| `.do-it/changes/` (excl. `archive/`)          | Open change folders                                                            |
| `.do-it/codebase/` (if exists)                | Brownfield map                                                                |
| `.do-it/design/`                              | Tokens + components + `data/contracts.ts` (typed interface)                   |
| `.do-it/progress.md`                          | Append-only iteration log                                                      |
| `AGENTS.md` (if exists)                       | Cumulative tribal knowledge                                                    |

Read all before deciding.

---

## Your task this iteration

### 1. Check completion

If `.do-it/changes/` is empty (excluding `archive/`) AND every requirement in `.do-it/specs/` is implemented:

```
All specs satisfied. No open changes. Project complete.
{One-sentence summary.}

<promise>COMPLETE</promise>
```

### 2. Bootstrap (only on first ever build)

If zero changes exist AND `archive/` is empty: this is the first run after `/do-it:grill`. Bootstrap from PRD §7 — create one change folder per Must Have / Should Have feature, with a layer-tagged `tasks.md` and a UI-first review gate inserted between the last `ui-*` task and the first backend task. Report and end the turn (no task built this iteration — the hook re-feeds and you start building next iteration).

### 3. Pick the next task

Earliest open change → read `tasks.md` → first unchecked task.

**Apply the UI-first gate rule:** if `_meta.json.frontend_first` is `true`, a `data-*` / `wire-*` / `logic` task may NOT be started while the change has unchecked `ui-*` tasks OR while `tasks.md` lacks the gate-passed comment `<!-- gate-passed: YYYY-MM-DD -->`.

| Candidate task layer            | Gate state                                | Action                                                                                |
| ------------------------------- | ----------------------------------------- | ------------------------------------------------------------------------------------- |
| `ui-*`                          | (any)                                     | Build it.                                                                             |
| `data-*` / `wire-*` / `logic`   | Gate NOT passed, any `ui-*` unchecked     | Skip — build the next `ui-*` task instead.                                            |
| `data-*` / `wire-*` / `logic`   | All `ui-*` checked, gate comment missing  | **Gate reached** — run the gate review this iteration (§3a). Don't build a backend task yet. |
| `data-*` / `wire-*` / `logic`   | Gate-passed comment present                | Build it.                                                                             |

### 3a. At the UI-first gate

When the gate is reached (all `ui-*` checked, no `<!-- gate-passed -->` comment), read `_meta.json.review_mode`:

- **`auto`** (default) — make **this iteration the gate review**. Run the `review-work` discipline (`${CLAUDE_PLUGIN_ROOT}/skills/review-work/SKILL.md`) over the change's UI via fresh `Task` subagents (spec compliance, quality, wiki lint):
  - **PASS** → write `<!-- gate-passed: YYYY-MM-DD -->` to the change's `tasks.md`, append `progress.md`, end the turn normally. The next iteration starts the backend tasks.
  - **REVISE** → run the `iterate-fix` discipline on the flagged items, commit, append `progress.md`, end normally (the gate re-runs next iteration).
  - **REJECT** → this needs human design judgment. Append a `### Needs grill` block to `progress.md` and emit `<promise>PAUSE</promise>` with: "UI-first gate REJECTED on {change-id} — run /do-it:grill".
- **`manual`** — report "UI-first gate reached on {change-id}; run /do-it:review", then emit `<promise>PAUSE</promise>`.

### 3b. Ensure the change's feature branch (software projects)

Before building **any** task of a change, make sure you're on that change's own branch — never commit feature work onto the base branch. Branch name: `{branch_prefix}{change-id}` (default prefix `feature/`, e.g. `feature/2026-06-02-F5-job-tracking`), read `branch_prefix` from `_meta.json`. Skip entirely if `branch_per_change` is `false`, the project is `generic`, or it isn't a git repo.

```bash
BR="$(jq -r '.branch_prefix // "feature/"' .do-it/specs/_meta.json)<change-id>"
if git show-ref --verify --quiet "refs/heads/$BR"; then
  git checkout "$BR"                 # change already started — resume its branch
else
  git checkout -b "$BR"             # NEW change — branch off the CURRENT HEAD (features stack)
fi
```

Key points:

- **One branch per change**, created off the **current HEAD** the first time that change is touched — so starting F1 while on F0's branch stacks `feature/<F1>` on top of `feature/<F0>`.
- The branch is created **once** (on the change's first task); every later task of the same change just checks it out (no-op if already there).
- **Enforced, not just asked:** a bundled `PreToolUse` guard refuses any feature `git commit` while you're on the base branch. If a commit is denied with that message, create the change's branch (above) and retry — do not try to bypass it.
- If `use_worktrees` is `true`, the change runs in `.worktrees/<change-id>/` on this same branch name — see the `worktrees` skill; don't also branch in the main tree.
- Record the branch in the first `progress.md` entry for the change.

### 4. Build the task — in a fresh subagent

**Dispatch the build to a fresh subagent via `Task`.** Do NOT build inline. This is what keeps the loop thread's context lean across many iterations: the subagent reads the files, writes the tests and code, runs the tooling, commits, and returns **only a short summary** — the heavy context stays in the subagent and is discarded when it returns.

Give the subagent:

- the exact task text and its change folder (`.do-it/changes/<id>/`),
- `_meta.json` (so it derives the same shell commands — don't make it re-infer),
- the relevant `.do-it/design/` and `.do-it/specs/` paths,
- the instruction: **follow the `build-loop` skill discipline** (`${CLAUDE_PLUGIN_ROOT}/skills/build-loop/SKILL.md`), one task only, then stop.

Require the subagent to return: files touched, the test/typecheck/lint result, the commit SHA, any reusable pattern worth adding to `AGENTS.md`, and — critically — **whether it hit a checkpoint or needs grilling** (see "Checkpoints" below). If it did, it must NOT guess or push through; it reports what's needed and you surface it.

The subagent applies the per-layer rules:

- **`ui-types`** — emit / extend `.do-it/design/data/contracts.ts`. Project-local `src/data/types.ts` re-exports it.
- **`ui-fixtures`** — `src/data/fixtures.ts` with realistic hardcoded data (10-20 items). Export a hook conforming to the contract.
- **`ui-component`** — Iron Law: failing test → build using hook from `src/hooks/` → watch pass. Components import from `hooks/`, never `data/`.
- **`ui-wire`** — Routing/navigation. Failing test on the route.
- **`data-schema`** — Migration + failing schema-shape test.
- **`wire-api`** — Endpoint + failing test on response shape.
- **`wire-swap`** — Flip `hooks/useX.ts` factory from fixtures to api. Move `fixtures.ts` to `src/test/fixtures/`. Failing E2E.
- **`logic`** — Iron Law: failing test → minimal code → pass.
- **Generic project** — Restate criteria. Build artifact. Walk criteria explicitly.

### 5. Self-review (two fresh subagent passes)

After building, dispatch via `Task`:

- **Subagent 1 — spec compliance.** Reads only the task and the diff/artifact. PASS/FAIL per criterion. Overall: PASS / REVISE / REJECT.
- **Subagent 2 — quality.** Reads only the diff/artifact. Verdict: PASS / REVISE / REJECT.

Combine per the `review-work` skill's table.

### 6. Apply the verdict

**PASS:** check the task's box, run docs/ Ingest, append `progress.md`, update `AGENTS.md` only if reusable. If this was the **last unchecked task** AND the gate-passed comment is present (or change had no UI tasks): write delta, move to `archive/`, merge into `.do-it/specs/`. **Leave the feature branch as-is — do NOT merge it** (unless `_meta.json.auto_merge` is `true`). Note in `progress.md`: "Branch `{branch}` ready — merge or open a PR when you like." The next change branches off the current HEAD (this branch), stacking on top.

**REVISE:** apply `iterate-fix` discipline (root cause → fix → verify). Commit fix. Append `### Iteration` to `progress.md`. Re-check the task's box.

**REJECT:** leave the task unchecked. Append review verdict to `progress.md`. Add `<!-- last_reject_reason -->` near the task. End the turn normally (no retry this iteration).

### 7. End-of-iteration check

Re-evaluate completion. If satisfied, emit `<promise>COMPLETE</promise>`.

This loop is meant to run **unattended** — the deliberate human checkpoint is `/do-it:grill`. Emit `<promise>PAUSE</promise>` **only** for a genuine handoff:

- the UI-first gate in `manual` `review_mode`, or a gate **REJECT** in `auto` mode (→ `/do-it:grill`);
- a checkpoint that `safety_stops` / `autonomy_level` say to stop for (see "Checkpoints" below).

Do **not** pause merely because a task finished, a review passed, or a REVISE was auto-fixed — those continue the loop. Otherwise end your turn normally (no token); the Stop hook bumps the counter and re-feeds this contract.

---

## Checkpoints — when to hand back to the human

The loop runs unattended; the deliberate human checkpoint is **`/do-it:grill`** (adversarial design / PRD challenge). Two `_meta.json` settings decide when to stop — read both each iteration.

### `safety_stops` (default `true`) — destructive / irreversible actions

When `true`, PAUSE before any of these: append a `### Decision needed` block to `progress.md` (what you were about to do, options, recommendation, why), state it, emit `<promise>PAUSE</promise>`.

- Dropping/altering columns or tables that hold data; any migration that can lose data.
- Deleting files or git history outside the current change; force-push; rewriting `main`.
- Secrets, auth providers, payments/billing, or external side effects (sending email, posting to production APIs).
- A change that contradicts an existing `specs/` SHALL.

When `safety_stops` is `false`, do **not** pause for these — proceed, but log each action in `progress.md`. (The Iron Law, root-cause, and real-services-in-tests rules still apply.)

### `autonomy_level` (default `balanced`) — ambiguity → route to grill

When a requirement is genuinely ambiguous or specs conflict, **don't guess** — route it to grill: append a `### Needs grill` block to `progress.md`, state the question, emit `<promise>PAUSE</promise>` ("Needs /do-it:grill: {what}").

| `autonomy_level`     | Pause for grill on…                                                                                          |
| -------------------- | ------------------------------------------------------------------------------------------------------------ |
| `cautious`           | genuine ambiguity **plus** any new architecture / library / data-model choice **plus** any requirement not pinned in `specs/`. |
| `balanced` (default) | genuine ambiguity / spec conflict only. Push through well-specified work.                                     |
| `autonomous`         | nothing — pick the best option, **document the assumption** in `progress.md`, and continue.                   |

Everything else runs without stopping. These rules **override** the "push through" rule below: no-stopping applies *within* a well-specified, reversible task.

---

## Hard rules (do not rationalize past these)

- **Iron Law (software):** No production code without a failing test first. Code written before the test must be **deleted**.
- **No fixes without root cause.** Symptom fixes are failure.
- **Integration tests hit real services.** No mocking the dependency that caught the bug.
- **One task per commit. One commit per task.**
- **One branch per change.** Before building a change's tasks, be on its `{branch_prefix}<change-id>` branch (created off the current HEAD on first touch — §3b). Never commit feature work onto the base branch. Never auto-merge a feature branch unless `_meta.json.auto_merge` is `true`.
- **Specs are merged, never edited.** `.do-it/specs/` is a consequence of archived change deltas.
- **No "should I continue?" within a task.** Push through. Stop at task boundaries, completion, a `safety_stops` action, or a grill checkpoint — those always win.
- **The `<!-- gate-passed -->` comment is written only by a real `review-work` PASS** — either `/do-it:review`, or the loop itself when `review_mode: auto` runs that same discipline and it passes. Never hand-write it without an actual review pass.
- **Components import from `hooks/`, not `data/`.** Adapter pattern.
- **`fixtures.ts` is moved on `wire-swap`, not deleted.** Token-economic.
- **Never emit `<promise>COMPLETE</promise>` unless the project is actually done, or `<promise>PAUSE</promise>` unless a real gate/checkpoint is reached.** False tokens break the loop's safety property. Do not emit either to escape the loop, even if you think you're stuck — if you're truly blocked, document it in `progress.md` and emit `<promise>PAUSE</promise>` so a human can step in.
- **Never edit the loop state file `.claude/do-it-ralph.local.md`.** The Stop hook owns it.
- **docs/ is LLM-owned.** Maintain on every iteration; never ask the user to write to it.

---

## Environment

- Working directory: `{CWD}`
- Git branch (software): **one branch per change**, `{branch_prefix}<change-id>` off the current HEAD — see §3b. `{BRANCH_NAME}` from `_meta.json` is the base you start on; feature branches stack from there. If `_meta.json.use_worktrees` is `true`, the change runs inside `.worktrees/<change-id>/` on that branch (see `worktrees` skill).
- Shell commands: derive from `_meta.json` (`typecheck_cmd`, `lint_cmd`, `test_cmd`, `build_cmd`). Do NOT re-infer per iteration.
- Commit messages: follow `_meta.json.commit_convention` (default `conventional`).
- You have your normal tools, file write, git, and shell access — this is the same session, not a sandboxed sub-process.

---

## What success looks like

Each iteration: exactly one task moved from unchecked to checked, one commit (software), one progress.md block, one docs/ ingest, and a clean end of turn.

The loop converges when every requirement in `specs/` is implemented and no open changes remain. You emit `<promise>COMPLETE</promise>`. The hook removes the state file and the session exits. The human comes back to a finished project — or to a clean `<promise>PAUSE</promise>` when something needs `/do-it:grill` (or `/do-it:review` in manual mode).

Begin.

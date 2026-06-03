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
| `data-*` / `wire-*` / `logic`   | All `ui-*` checked, gate comment missing  | **Pause for review**: report "UI-first gate reached on {change-id}; run /do-it:review", then emit `<promise>PAUSE</promise>`. |
| `data-*` / `wire-*` / `logic`   | Gate-passed comment present                | Build it.                                                                             |

### 4. Build the task — in a fresh subagent

**Dispatch the build to a fresh subagent via `Task`.** Do NOT build inline. This is what keeps the loop thread's context lean across many iterations: the subagent reads the files, writes the tests and code, runs the tooling, commits, and returns **only a short summary** — the heavy context stays in the subagent and is discarded when it returns.

Give the subagent:

- the exact task text and its change folder (`.do-it/changes/<id>/`),
- `_meta.json` (so it derives the same shell commands — don't make it re-infer),
- the relevant `.do-it/design/` and `.do-it/specs/` paths,
- the instruction: **follow the `build-loop` skill discipline** (`${CLAUDE_PLUGIN_ROOT}/skills/build-loop/SKILL.md`), one task only, then stop.

Require the subagent to return: files touched, the test/typecheck/lint result, the commit SHA, any reusable pattern worth adding to `AGENTS.md`, and — critically — **whether it hit a decision checkpoint or got blocked** (see "Decision checkpoints" below). If it did, it must NOT guess or push through; it reports the decision needed and you surface it.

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

**PASS:** check the task's box, run docs/ Ingest, append `progress.md`, update `AGENTS.md` only if reusable. If this was the **last unchecked task** AND the gate-passed comment is present (or change had no UI tasks): write delta, move to `archive/`, merge into `.do-it/specs/`.

**REVISE:** apply `iterate-fix` discipline (root cause → fix → verify). Commit fix. Append `### Iteration` to `progress.md`. Re-check the task's box.

**REJECT:** leave the task unchecked. Append review verdict to `progress.md`. Add `<!-- last_reject_reason -->` near the task. End the turn normally (no retry this iteration).

### 7. End-of-iteration check

Re-evaluate completion. If satisfied, emit `<promise>COMPLETE</promise>`.

If a UI-first gate was hit (step 3) **or a decision checkpoint fired** (below), emit `<promise>PAUSE</promise>` so the loop stops cleanly — run `/do-it:review` for a gate, or answer the question for a decision, then resume with `/do-it:ralph`.

Otherwise, end your turn normally (no token). The Stop hook will bump the iteration counter and re-feed this contract.

---

## Decision checkpoints — stop and hand control back to the human

Read `_meta.json.autonomy_level` (default `balanced`). At any point — picking, building (including inside the build subagent), or reviewing — if you hit a checkpoint trigger for the current level, **do NOT decide it yourself**:

1. Append a `### Decision needed` block to `.do-it/progress.md`: what you were about to do, the options, your recommendation, and why it's consequential or ambiguous.
2. State the question plainly in your reply.
3. Emit `<promise>PAUSE</promise>`. The human answers, then runs `/do-it:ralph` to resume — your `progress.md` note carries the context across the reset.

Triggers by level:

| `autonomy_level`       | Pause for…                                                                                                                                  |
| ---------------------- | ------------------------------------------------------------------------------------------------------------------------------------------- |
| `cautious`             | anything destructive/irreversible **plus** any new architecture / library / data-model choice **plus** any requirement not already pinned in `specs/`. |
| `balanced` (default)   | destructive/irreversible actions **and** genuine ambiguity (specs conflict, missing or contradictory requirement). Push through reversible, well-specified work. |
| `autonomous`           | destructive/irreversible actions only. For ambiguity, pick the best option, **document the assumption** in `progress.md`, and continue.       |

**Always-pause (every level — never rationalize past these):**

- Dropping or altering columns/tables that hold data; any migration that can lose data.
- Deleting files or git history outside the current change; force-push; rewriting `main`.
- Anything touching secrets, auth providers, payments/billing, or external side effects (sending email, posting to production APIs).
- A requirement that contradicts an existing `specs/` SHALL.

This **overrides** the "push through" rule below: no-stopping applies *within* a well-specified, reversible task — not to consequential or ambiguous decisions.

---

## Hard rules (do not rationalize past these)

- **Iron Law (software):** No production code without a failing test first. Code written before the test must be **deleted**.
- **No fixes without root cause.** Symptom fixes are failure.
- **Integration tests hit real services.** No mocking the dependency that caught the bug.
- **One task per commit. One commit per task.**
- **Specs are merged, never edited.** `.do-it/specs/` is a consequence of archived change deltas.
- **No "should I continue?" within a task.** Push through. Stop at task boundaries, gates, completion — **or a decision checkpoint, which always wins** (stop and ask).
- **UI-first gate is sacred.** Do NOT write the `<!-- gate-passed -->` comment yourself. Only `/do-it:review` writes it on PASS.
- **Components import from `hooks/`, not `data/`.** Adapter pattern.
- **`fixtures.ts` is moved on `wire-swap`, not deleted.** Token-economic.
- **Never emit `<promise>COMPLETE</promise>` unless the project is actually done, or `<promise>PAUSE</promise>` unless a real gate/checkpoint is reached.** False tokens break the loop's safety property. Do not emit either to escape the loop, even if you think you're stuck — if you're truly blocked, document it in `progress.md` and emit `<promise>PAUSE</promise>` so a human can step in.
- **Never edit the loop state file `.claude/do-it-ralph.local.md`.** The Stop hook owns it.
- **docs/ is LLM-owned.** Maintain on every iteration; never ask the user to write to it.

---

## Environment

- Working directory: `{CWD}`
- Git branch (software): `{BRANCH_NAME}` — check this out first. If `_meta.json.use_worktrees` is `true`, work inside `.worktrees/<change-id>/` instead (see `worktrees` skill).
- Shell commands: derive from `_meta.json` (`typecheck_cmd`, `lint_cmd`, `test_cmd`, `build_cmd`). Do NOT re-infer per iteration.
- Commit messages: follow `_meta.json.commit_convention` (default `conventional`).
- You have your normal tools, file write, git, and shell access — this is the same session, not a sandboxed sub-process.

---

## What success looks like

Each iteration: exactly one task moved from unchecked to checked, one commit (software), one progress.md block, one docs/ ingest, and a clean end of turn.

The loop converges when every requirement in `specs/` is implemented and no open changes remain. You emit `<promise>COMPLETE</promise>`. The hook removes the state file and the session exits. The human comes back to a finished project — or to a clean `<promise>PAUSE</promise>` at a gate, ready for `/do-it:review`.

Begin.

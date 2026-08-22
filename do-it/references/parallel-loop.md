# Parallel Loop — fan out safely

`/do-it:loop` builds in **bands**: N subagents dispatched in one message, not one task at a time. This file is the execution model — what fans out, what is a barrier, and which races are already handled.

Read it before dispatching more than one build subagent.

## The one rule that makes it safe

```
Subagents write CODE. The loop thread writes BOOKKEEPING.
```

A build subagent may touch source, tests, and its own git commit **inside its own worktree**. It may never write `.do-it/**`, `AGENTS.md`, or `docs/**` — its own `.do-it/preview/<change-id>/<task-id>.png` screenshot, written to the **main** repo root, is the single exception. It returns the brief's summary block; the loop thread applies every state change.

One writer for shared state means the interesting race does not exist. Everything below follows from it.

**Why this is not negotiable:** `git worktree add` shares the *repository* (`.git`). It does not share the *working tree*. `.do-it/` is working-tree state, so each worktree holds a **separate, diverging copy**. Two subagents that tick a box in "the same" `tasks.md` tick two different files. At the merge, one branch's copy quietly wins. The bookkeeping converges only when exactly one process owns it, in the main tree.

## Bands — the unit of fan-out

A **band** is a set of tasks dispatched together in one message. Band width = `min(qualifying tasks, _meta.json.subagent_concurrency, 5)`. Default `subagent_concurrency` is 4; a band of 1 is the old serial path exactly.

Two kinds of band:

### Cross-change band (the primary win)

Different features, different branches, different worktrees. The plugin already licenses this: under the default `gate_strictness: per-feature`, "different changes may sit at different stages". Bootstrap creates N change folders, so N independent changes exist from iteration 1.

A change joins the band when **all** hold:

1. It is open (not in `archive/`).
2. Its `proposal.md` has no `depends_on` naming an unarchived change.
3. Its next task is a build task — not a gate, review, or archive.
4. `gate_strictness` is not `strict`. Under `strict`, cross-change bands are forbidden by definition — one change's UI gates the whole project.

### Intra-change band (narrow, opt-in)

The layer chain `ui-types → ui-fixtures → ui-component → ui-wire` is a real data dependency (fixtures import the contract; components import the hook). It is **never** parallel. Same for `data-schema → wire-api → wire-swap`.

Sibling tasks at the same layer are *sometimes* independent — and guessing is wrong. This repo's own canonical example proves it: `T3 ui-component <BoardGameList>` and `T4 ui-component <BoardGameCard>` look like siblings, but List renders Card.

So independence is **declared, never inferred**. Build-loop Step 2 marks a task when it authored it knowing there is no dependency on the preceding unchecked task:

```markdown
[ ] T3 ui-component  <BoardGameList>
[ ] T4 ui-component  <BoardGameCard>   <!-- par -->
```

A band is a maximal run of consecutive unchecked tasks where **every task after the first** carries `<!-- par -->`. No marker → serial. The default is safe.

## Worktrees are mandatory above width 1

Two subagents that commit in one working tree corrupt each other · `index.lock` contention · interleaved staging · a commit that carries the other's files. Worse, the gates lie. `security-check.sh --worktree`, `typecheck_cmd`, `lint_cmd`, and `test_cmd` all scan the **whole tree**. In a shared tree each worker's "green" covers its siblings' half-finished edits.

Isolated worktrees fix both: each worker's gates scan only its own change. That is what makes a per-worker green mean something.

**`subagent_concurrency > 1` for builds implies `use_worktrees: true`.** The loop enables it automatically and says so once. If worktrees are unavailable (filesystem/symlink limits), drop to width 1 and continue — never fan out into one tree.

## Branching in parallel mode

Serial mode stacks features: `feat/F2` branches off `feat/F1`'s HEAD.

**A band cannot stack** — its changes start at the same moment. In a band, every change branches off `git merge-base <base-branch> HEAD`, **not** current HEAD.

The trade, plainly. You merge N independent branches in place of one stack. Two features that touch one file conflict at the merge. In exchange, N features build at once. Record which mode produced a branch in `progress.md`, at the start of the change.

## The barriers

All in the loop thread, in the main tree, with no build subagent in flight:

| Barrier | Why |
| --- | --- |
| **UI-first gate** | One preview, one port, one device. Gates run one change at a time. |
| **Feature review → archive** | Writes the spec delta, moves the change folder. |
| **Spec merge** | `.do-it/specs/` is single-writer. |
| **Memo rewrite** | Rolling overwrite; concurrent writers lose data. |
| **`_meta.json` writes** | Single-writer. |
| **Dependency installs** | A worker needing a new package reports `checkpoint: needs-dep <name>`; the thread installs it between bands. |

Dispatch a band → **await all of it** → refute every report → apply every report → then evaluate the barriers. Never start a second band with a report unapplied. An unapplied report is an unticked box, and the next band picks the same task again.

**Refute before you apply.** The loop thread runs `scripts/verify-report.sh` once per report (build-loop Step 6a), with **that task's own base sha**, captured at the dispatch. A band-wide base is wrong. Inside one change the branch gains a commit per task. Every task after the first would then show more than one commit, and the script would refute it. Capture one sha per task, immediately before you dispatch it.

## Shared-file hazards

| Hazard | Fix |
| --- | --- |
| `contracts.ts` — every feature's `ui-types` extends one file | Split per entity: `contracts/<entity>.ts` + a barrel `contracts/index.ts`. Each `ui-types` creates its own file and appends one export line. If contracts are **not** split, `ui-types` is **exclusive** — never two in a band, ever. |
| Two changes editing the same component | If two eligible changes declare overlapping `touches:` in their proposals, admit only the earlier one this band. |
| `package.json` / lockfile | Installs are a barrier (above). |
| Migrations | `data-schema` sits past the gate barrier — serial by construction. |

## Failure handling

A worker can die, hang, or come back red. The band does not.

- **Red gates** → that change stalls; the others still land. `iterate-fix` it next iteration. Do not roll back the band.
- **No report** (crash/timeout) → no progress for that change, box stays unticked, note it in the memo. Leave its worktree for inspection.
- **`safety_stops` checkpoint** → the whole loop stops. A checkpoint is a human decision; other workers do not race past it.
- **Two consecutive bands with zero progress** → `loop-guard.sh`'s no-progress breaker fires, same as serial.

A band consumes **one** iteration, so the default ceiling of 20 goes further under fan-out — don't raise it reflexively.

## Reporting a band

One block per band, not one per worker:

```
Band {n}: {k} tasks in parallel
  F1/T3 ui-component ✓  4f a1b2c3d 47t   shot: .do-it/preview/F1/T3.png
  F2/T2 ui-fixtures  ✓  1f b2c3d4e 47t
  F3/T3 ui-component ✗  tests red — iterate next
Barriers: gate F1
Next: gate F1, then band {n+1} ({m} eligible)
```

## Anti-patterns

- ❌ Fanning out without worktrees. One tree, two committers, corrupted index — and gates that scan each other's work.
- ❌ A build subagent writing `.do-it/**`, `AGENTS.md`, or `docs/**` — its own `.do-it/preview/` screenshot is the only exception.
- ❌ Starting the next band before applying the current one's reports.
- ❌ Ticking a box on a report `verify-report.sh` refuted, or running it with one band-wide base sha.
- ❌ Inferring that sibling tasks are independent. Only `<!-- par -->` says so.
- ❌ Parallelizing across the layer order.
- ❌ Two `ui-types` tasks in one band while contracts are a single file.
- ❌ Cross-change bands under `gate_strictness: strict`.
- ❌ Running two UI gates at once against one preview.
- ❌ Dispatching a band across several messages. One message, N `Task` calls — separate messages serialize them and the whole point is lost.

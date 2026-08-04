---
name: worktrees
description: >
  Run each open Do-it change in an isolated git worktree under .worktrees/.
  Substrate for parallel features — required whenever the loop fans out
  (subagent_concurrency > 1), also usable serially via _meta.json use_worktrees.
version: 0.2.0
---

# Worktrees — isolated change directories

Each open change lives at `.worktrees/<change-id>/` on its own branch. Two build subagents committing in one working tree corrupt each other's index and each other's gate results, so **`subagent_concurrency > 1` implies `use_worktrees: true`** — the loop enables it and says so once. Serially, it keeps `/do-it:ralph` off your main checkout.

## `.do-it/` is NOT shared across worktrees

`git worktree add` shares the **repository** (`.git`), not the **working tree**. `.do-it/` is working-tree state, so each worktree holds a separate, diverging copy of `specs/`, `changes/`, `progress.md`, and the memo — a worker ticking a box in "the same" `tasks.md` ticks a different file, and one branch's copy silently wins at merge.

```
ALL .do-it/ reads and writes happen in the MAIN worktree, by the loop thread only.
Workers cd into their worktree for source edits and commits.

Single exception: a build worker writes its own
.do-it/preview/<change-id>/<task-id>.png screenshot to the MAIN repo root.
```

## Lifecycle per change

1. **Create** (first build): `git worktree add .worktrees/<change-id> -b "$("${CLAUDE_PLUGIN_ROOT}/scripts/branch-name.sh" <change-id>)"` — same branch name the non-worktree path uses (`_meta.json.branch_template`). Branch exists → check it out instead.
2. **Operate**: worker `cd`s in; every shell command runs with `cwd` there; tests and commits inside.
3. **Book-keep**: main tree only (above).
4. **Archive** (PASS + all tasks done): `git worktree remove .worktrees/<change-id>`, then move the change folder to `.do-it/changes/archive/` in the main tree. **Leave the feature branch** — merge into `production_branch` only when `_meta.json.auto_merge` is `true`.
5. **Prune**: `/do-it:status gates` runs `git worktree prune` for orphans.

`use_worktrees: false` → main checkout, `branch_name` checked out once, serial by construction.

## Parallel dispatch

Band width, eligibility, branch bases, barriers, shared-file hazards: `${CLAUDE_PLUGIN_ROOT}/references/parallel-loop.md`. Read it before dispatching more than one build subagent.

Isolation is also what makes gates honest: `security-check.sh --worktree`, `typecheck_cmd`, `lint_cmd`, `test_cmd` scan the whole tree, so in a shared tree a worker's green includes its siblings' half-finished edits.

## Anti-patterns

- ❌ Reading or writing `.do-it/**` from inside a worktree.
- ❌ Hand-editing worktree files while the loop runs — races build-loop's commits.
- ❌ More than 5 active worktrees; archive completed changes promptly.
- ❌ Fanning out when worktrees are unavailable (symlink-hostile filesystems). Drop to width 1.

---
name: worktrees
description: >
  Run each open Do-it change in an isolated git worktree under .worktrees/.
  Enabled by `use_worktrees: true` in `_meta.json`. Lets the autonomous Ralph
  loop work without disturbing your main checkout, and supports parallel
  feature development. Borrowed from obra/superpowers' using-git-worktrees.
version: 0.1.0
---

# Worktrees — isolated change directories

When `_meta.json.use_worktrees` is `true`, every open change lives in its own git worktree at `.worktrees/<change-id>/`. The build-loop `cd`s into the worktree before running tasks for that change.

This skill is **opt-in** — most projects don't need it. Enable when:

- You want to run `/do-it:ralph` overnight without your main working tree being touched.
- You want to review an in-flight change at HEAD without checking out its branch.
- You're developing multiple features in parallel and want to avoid file contention.

## How it works

### Lifecycle per change

1. **Create** (on first build for a new change): `git worktree add .worktrees/<change-id> -b <branch_name>-<change-id>` (or check out the existing per-change branch).
2. **Operate**: build-loop `cd`s in. All tests/commits happen inside.
3. **Sync**: `_meta.json` always lives in `.do-it/specs/` of the **main** worktree (the source of truth). Each worktree's `.do-it/changes/<change-id>/` is shared because `.do-it/` is at the repo root and shared across worktrees.
4. **Archive** (on PASS + all tasks done): rebase the worktree branch onto `production_branch`, merge or fast-forward into main, remove the worktree (`git worktree remove .worktrees/<change-id>`), move the change folder to `.do-it/changes/archive/`.
5. **Cleanup** (orphan detection): `git worktree prune` is run by `/do-it:status gates` to catch stale worktrees.

### Layout

```
project-root/
├── .git/                          # main repo
├── .do-it/
│   ├── specs/                      # shared across worktrees
│   ├── changes/                    # shared across worktrees
│   └── …
├── .worktrees/
│   ├── 2026-05-28-F1-auth/         # worktree for F1
│   ├── 2026-05-28-F2-listing/      # worktree for F2
│   └── …
├── src/                            # main working copy
└── …
```

## Build-loop integration

When `use_worktrees: true`:

- Before Step 5 (Execute the task), build-loop ensures `.worktrees/<current-change-id>/` exists. Creates it if missing.
- All shell commands run with `cwd` set to the worktree.
- Commits land on the per-change branch in the worktree.
- After the change is archived, build-loop runs `git worktree remove` and merges the branch into `production_branch`.

When `use_worktrees: false`:

- Build-loop works in the main checkout. Branch handling is the simpler "checkout `branch_name` once".

## Anti-patterns

- ❌ Editing files in a worktree by hand while the loop is running. Race condition with build-loop's commits.
- ❌ Worktrees on filesystems that don't support symlinks well (some Windows setups). Disable if you hit weirdness.
- ❌ More than 5 active worktrees at once. Disk + index management gets messy. Archive completed changes promptly.
- ❌ Setting `use_worktrees: true` mid-project without migrating existing in-flight changes. Either set it at PRD time, or pause the loop, manually create worktrees for active changes, then resume.

## Disable / migrate away

If you set `use_worktrees: true` and decide it's overkill:

1. Run `/do-it:status gates` — confirm no worktrees are mid-task.
2. Set `use_worktrees: false` in `_meta.json`.
3. `git worktree list` to see existing worktrees; `git worktree remove` each.
4. Next `/do-it:build` resumes in the main checkout on `branch_name`.

No state loss — `.do-it/` is shared regardless.

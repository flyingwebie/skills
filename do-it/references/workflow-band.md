# Workflow band — the `/do-it:build --workflow` path

The dispatch contract for `workflows/build-band.js`. General rules for every workflow are in `references/workflow-dispatch.md`; this file is only what a band needs.

**Available from a bare interactive `/do-it:build --workflow` and nowhere else.** Never inside `/do-it:loop` or `/do-it:ralph`.

## The preflight — five clauses, in order

1. **Not a bare `/do-it:build`** (i.e. running inside a loop) → Step 8, unchanged. Stop here.
2. **`--workflow` not passed** → Step 8. The path is opt-in, and stays opt-in: a silently preferred path is a fallback that rots unnoticed.
3. **`Workflow` absent, the probe has not passed on this host, or a capture tool the band needs is missing** → Step 8, unchanged, noted once in the memo.
4. Otherwise resolve `${CLAUDE_PLUGIN_ROOT}` to a literal absolute path and dispatch.
5. **Any Workflow error**, including a refused `scriptPath` → Step 8, unchanged, noted once in the memo. Never retry, never wait.

## What the loop thread does before the call

All of it, because the script does none of it:

| Prepared | How |
| --- | --- |
| the worktree | create or reuse `.worktrees/<change-id>` on `$(scripts/branch-name.sh <change-id>)` (`skills/worktrees/SKILL.md`) |
| each task's `baseSha` | `git -C <cwd> rev-parse HEAD`, **per task**, immediately before dispatch |
| `agentType` | the layer's row in `references/model-tiers.md`, overridden by `_meta.json.model_tiers` |
| `pluginRoot` | `${CLAUDE_PLUGIN_ROOT}` resolved to an absolute path |
| `today` | the script has no clock |

```
Workflow({ scriptPath: "<PLUGIN_ROOT>/workflows/build-band.js",
           args: { pluginRoot, repoRoot, today,
                   tasks: [ { changeId, taskId, layer, text, cwd, paths, baseSha, agentType } ] } })
```

## `isolation: 'worktree'` is never used

Workflow's own isolation creates a **fresh temporary** worktree, auto-removed if unchanged. Do-it needs a **named, branch-pinned** tree whose commits survive to archive and to a human's merge. Turning it on would discard the tree of a change that produced no diff, or strand real commits on an anonymous branch nobody merges.

The loop thread's worktrees already provide the isolation that matters: each worker's `typecheck`, `lint`, `test`, and `security-check.sh --worktree` scan only its own change.

## `BAND_RESULT` — how the reports come back

The run is background; only a runId and a completion notification are guaranteed. So the script's last act is one log line:

```
BAND_RESULT {"today":"…","band":[{"task":"…","cwd":"…","baseSha":"…","layer":"…","report":{…},"reason":null}]}
```

`reason` is `null` for a green task and a short string for a red one, computed with the same precedence as build-loop Step 6b.

On completion the loop thread parses that line and runs **Step 6 exactly as on the Task path** — `verify-report.sh` per task with that task's `baseSha`, then bookkeeping. Nothing is skipped because a schema validated the shape: a schema proves the report is well-formed, never that it is true.

**Do not run `loop-guard.sh` or start another band before the completion notification arrives.**

## Acceptance test

Before relying on this path on a new host: run one real **one-task** band and confirm the loop thread reads the reports back from `BAND_RESULT`. If it cannot, the path does not work here — use Step 8.

## What the band never does

- Write `.do-it/**` — its own `.do-it/preview/<change-id>/<task-id>.png` is the single exception, to the **main** repo root.
- Write `AGENTS.md`, `docs/**`, a task box, a progress line, the memo, `<!-- gate-passed -->`, a spec delta, or an archive.
- Run git beyond its own task's commit inside its own worktree.
- Boot a preview.

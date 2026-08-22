# Workflow dispatch — the contract

Do-it ships three orchestration scripts under `workflows/`. They are an **optional accelerator for three one-shot interactive commands** and nothing else. Read this before adding a fourth, and before changing how any of them is invoked.

Every fact below is load-bearing for at least one of those scripts.

## 1. Packaging: `scriptPath`, absolute, resolved by the command thread

A plugin cannot write into a user's `.claude/workflows/` — that directory is the lookup path for the `Workflow({name})` form, which do-it never uses. What a plugin *can* do is ship scripts inside itself and dispatch them by absolute path:

```
Workflow({ scriptPath: "<resolved PLUGIN_ROOT>/workflows/map-codebase.js",
           args: { pluginRoot: "<resolved PLUGIN_ROOT>", ... } })
```

`${CLAUDE_PLUGIN_ROOT}` expands in a **command body**. It does **not** expand inside a JSON tool input. The script cannot expand it either, because a workflow script has no environment and no filesystem. The command thread resolves it to a literal absolute path first. It then passes that path **twice** · once as `scriptPath` · once as `args.pluginRoot`, because the script's own subagents need it to read a brief. `map-codebase` and `review-work` already apply this discipline to every subagent prompt.

Ship `.js`, never `.mjs`. The documented form is a `.js` path; other extensions are unverified.

There is deliberately **no installer command**. `/do-it:statusline` exists for one reason only: Claude Code refuses a plugin's top-level `statusLine` key. No equivalent restriction applies here. To copy a script into a project would also add a stale-path failure mode to every plugin update.

## 2. No clock, no randomness

`Date.now()`, `Math.random()` and argless `new Date()` **throw** — they would break run resumption. Every date, timestamp, sha, and round number arrives through `args`, computed by the command thread before dispatch.

## 3. Every interactive decision happens before dispatch

A background workflow cannot prompt. Resolve anything that needs a human in the command thread first, and pass it in through `args`:

- `map-codebase`'s Refresh / Update / Skip question when a map already exists
- the "migrate into Do-it's layout?" confirmation in `references/migrations.md`
- the blocking stack table in `prd-generator`

A script that reaches a fork it cannot resolve returns the question; it never guesses.

## 4. `Workflow` must be in the command's allowed-tools

A dispatch line in a command body is inert unless its frontmatter permits the tool. The three that dispatch are `commands/build.md`, `commands/map.md`, and `commands/retrospect.md`.

## 5. The run is in the background

`Workflow` returns a runId at once, and it notifies you on completion. Emit anything the user must see during the run from inside the script, with `log()`. The command thread cannot assume that a returned value reaches the user soon. Each command says, in one line, what the user sees now and what arrives later.

## 6. The invariant: never from inside a loop

> **Dispatch a workflow only from a one-shot interactive command turn whose whole job is that run.** Never from `/do-it:loop`. Never from `/do-it:ralph`. Never from `build-loop`'s archive barrier.

Three independent reasons, and each one is enough on its own:

**The Ralph driver has nothing to await into.** Its turn ends on a promise token. A background run that started in that turn still runs when the Stop hook fires. `loop-guard.sh` then reads an unchanged repository, and the no-progress breaker trips. It trips on a band that builds perfectly well.

**The native loop would double-dispatch.** Nothing on the disk records a band in flight. The next iteration selects the same unchecked tasks again. It fires a **second concurrent band into the same worktree** · two committers · one index. That is exactly the corruption `references/parallel-loop.md` exists to prevent.

**A background writer races the bookkeeper.** A promoter must never write `AGENTS.md` and `.do-it/progress.md` while the loop thread writes bookkeeping. That hits the one rule the parallel loop rests on · a subagent writes code · the loop thread writes bookkeeping · shared state keeps one writer.

An invented "in-flight" field in `.do-it/loop-state` is not a fix for this. It is a second, weaker copy of the guard.

## 7. Degradation is the default, not the fallback

Take the Task path — unchanged, complete, and correct — whenever **any** of these holds:

- the `Workflow` tool is not available in the session;
- `workflows/probe.js` has not passed on this host;
- the dispatch returns an error, or the script fails to load.

Note it once in the memo and continue. Never retry, never wait, and never let a capability exist only on the workflow path. Every command in this plugin must produce the same artifacts either way.

## Probe status

`workflows/probe.js` is the precondition. Run it once per host before relying on any script here.

**Checked 2026-08-10** on macOS (darwin 25.5.0), with Claude Code and the Workflow tool present:

| Question | Result |
| --- | --- |
| `scriptPath` outside the project root | **accepted** — script loaded and ran |
| `args` round-trip | **intact** — the object arrives verbatim |
| subagent working directory | **the project root**, not the script's directory |

That last row is why a script passes a repo-relative path to its agents. It passes an absolute path only for the plugin's own files.

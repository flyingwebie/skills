# Workflow dispatch — the contract

Do-it ships three orchestration scripts under `workflows/`. They are an **optional accelerator for three one-shot interactive commands** and nothing else. Read this before adding a fourth, and before changing how any of them is invoked.

Every fact below is load-bearing for at least one of those scripts.

## 1. Packaging: `scriptPath`, absolute, resolved by the command thread

A plugin cannot write into a user's `.claude/workflows/` — that directory is the lookup path for the `Workflow({name})` form, which do-it never uses. What a plugin *can* do is ship scripts inside itself and dispatch them by absolute path:

```
Workflow({ scriptPath: "<resolved PLUGIN_ROOT>/workflows/map-codebase.js",
           args: { pluginRoot: "<resolved PLUGIN_ROOT>", ... } })
```

`${CLAUDE_PLUGIN_ROOT}` expands in a **command body**. It does **not** expand inside a JSON tool input, and the script cannot expand it either — a workflow script has no environment and no filesystem. So the command thread resolves it to a literal absolute path first, and passes it **twice**: once as `scriptPath`, once as `args.pluginRoot`, because the script's own subagents need it to read briefs. This is the same discipline `map-codebase` and `review-work` already apply to every subagent prompt.

Ship `.js`, never `.mjs`. The documented form is a `.js` path; other extensions are unverified.

There is deliberately **no installer command**. `/do-it:statusline` exists only because Claude Code refuses a plugin's top-level `statusLine` key; no equivalent restriction applies here, and copying scripts into a project would add a stale-path failure mode to every plugin update.

## 2. No clock, no randomness

`Date.now()`, `Math.random()` and argless `new Date()` **throw** — they would break run resumption. Every date, timestamp, sha, and round number arrives through `args`, computed by the command thread before dispatch.

## 3. Every interactive decision happens before dispatch

A background workflow cannot prompt. Anything needing a human is resolved in the command thread first and passed in through `args`:

- `map-codebase`'s Refresh / Update / Skip question when a map already exists
- the "migrate into Do-it's layout?" confirmation in `references/migrations.md`
- the blocking stack table in `prd-generator`

A script that reaches a fork it cannot resolve returns the question; it never guesses.

## 4. `Workflow` must be in the command's allowed-tools

A dispatch line in a command body is inert unless its frontmatter permits the tool. The three that dispatch are `commands/build.md`, `commands/map.md`, and `commands/retrospect.md`.

## 5. The run is in the background

`Workflow` returns a runId immediately and notifies on completion. Anything the user should see while it runs must be emitted from inside the script with `log()` — the command thread cannot assume a returned value reaches the user promptly. Each command says, in one line, what the user sees now and what arrives later.

## 6. The invariant: never from inside a loop

> **A workflow is dispatched only from a one-shot interactive command turn whose entire job is that run.** Never from `/do-it:loop`, never from `/do-it:ralph`, never from `build-loop`'s archive barrier.

Three independent reasons, each sufficient on its own:

**The Ralph driver has nothing to await into.** Its turn ends on a promise token. A background run started in that turn is still going when the Stop hook fires, so `loop-guard.sh` reads an unchanged repository and the no-progress breaker trips — on a band that is building perfectly well.

**The native loop would double-dispatch.** Nothing on disk records a band in flight. The next iteration re-selects the same unchecked tasks and fires a **second concurrent band into the same worktree** — two committers, one index, exactly the corruption `references/parallel-loop.md` exists to prevent.

**Background writers race the bookkeeper.** A promoter writing `AGENTS.md` and `.do-it/progress.md` while the loop thread writes bookkeeping is a direct hit on the one rule the parallel loop rests on: subagents write code, the loop thread writes bookkeeping, single writer for shared state.

Inventing an "in-flight" field in `.do-it/loop-state` to work around this is not a fix — it is a second, weaker copy of the guard.

## 7. Degradation is the default, not the fallback

Take the Task path — unchanged, complete, and correct — whenever **any** of these holds:

- the `Workflow` tool is not available in the session;
- `workflows/probe.js` has not passed on this host;
- the dispatch returns an error, or the script fails to load.

Note it once in the memo and continue. Never retry, never wait, and never let a capability exist only on the workflow path. Every command in this plugin must produce the same artifacts either way.

## Probe status

`workflows/probe.js` is the precondition. Run it once per host before relying on any script here.

**Verified 2026-08-10** on macOS (darwin 25.5.0), Claude Code with the Workflow tool present:

| Question | Result |
| --- | --- |
| `scriptPath` outside the project root | **accepted** — script loaded and ran |
| `args` round-trip | **intact** — the object arrives verbatim |
| subagent working directory | **the project root**, not the script's directory |

That last row is why scripts pass repo-relative paths to their agents and absolute paths only for the plugin's own files.

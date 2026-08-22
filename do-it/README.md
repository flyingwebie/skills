# 🛠️ Do-it

> Spec-driven MVP builder for Claude Code and Codex CLI.
> **PRD → Grill → Design → UI Foundation → Build → Review → Iterate** — with a stop condition that is a script, not a vibe.

[![Version](https://img.shields.io/badge/version-0.13.0-3F7EE0?style=flat-square)](./.claude-plugin/plugin.json)
[![Distilled from](https://img.shields.io/badge/distilled%20from-8%20systems-F59E0B?style=flat-square)](#whats-distilled-from-where)
[![Author](https://img.shields.io/badge/by-Flying%20Web%20Solutions-0EA5E9?style=flat-square)](https://flyingweb.ie)

![Do-it](./assets/feature-image.svg)

## The problem

Point a coding agent at "build me an MVP" and you get the same three failures every time.

**It forgets.** Twenty iterations in, the context window has rolled over and the agent is re-deriving decisions it made on iteration three.

**It lies, and usually to itself.** "Tests pass, committed." Nobody checked. The agent that wrote the report is the agent being graded. By the time the defect surfaces, seven tasks sit on top of it.

**It never stops.** Or it stops too early, on a feeling. "I think that covers the requirements" is not a completion criterion.

Do-it is a set of skills, commands, hooks, and scripts that fix those three. **State lives on the disk.** **A check is arithmetic.** **The stop condition is an exit code, and it always says why.**

## What it actually is

A plugin. No service, no daemon, no account. It installs into Claude Code or Codex CLI and adds a set of commands that share one workspace directory:

```
/do-it:prd     →  a PRD you argued with
/do-it:build   →  a band of tasks, each with a failing test first
/do-it:loop    →  the whole MVP, unattended, until a script says stop
```

Everything it knows is a file in `.do-it/`. Delete the conversation, `/clear`, come back next week — the loop reads the memo and resumes.

## How it works

![How Do-it builds](./assets/workflow.svg)

One pass through the loop:

1. **`/do-it:prd`** — a PRD, with a §7.1 feature list that becomes the backlog. With a URL to clone, it reads the pricing, the docs, and the changelog, not the landing page alone. It tags every feature `observed`, `claimed`, or `inferred`, so you can correct it.
2. **`/do-it:grill`** — three adversarial lenses carry six attacks against the spec, in parallel. Then a refuter must *quote the text that already answers a finding* before it may drop that finding. Only a survivor becomes a question for you. A fix is cheap here, and expensive once code exists.
3. **`/do-it:design`** — tokens, an F0 foundation manifest, and entity contracts. A script computes each contrast ratio. No model asserts one.
4. **`/do-it:build`** — the runnable app shell appears in **iteration 1**. Then shared components. Then features, each as a vertical slice.
5. **`/do-it:review`** — two reviewers, in parallel, at the end of a feature. A skeptic then checks any finding that would change the verdict, inline, with no extra agent.
6. **`/do-it:iterate`** — root cause only. A test that caught a bug is never the thing that gets edited.

`/do-it:loop` runs that unattended until `scripts/loop-guard.sh` says complete, blocked, or ceiling.

## Build fast, check continuously, judge once

![What checks what](./assets/verification.svg)

Deterministic checks are nearly free, so they run **every task**. Language-model judgment is expensive and fallible, so it runs **once per feature**.

| Every task — mechanical | Every feature — judgment |
|---|---|
| failing test first (Iron Law) | UI-first gate against the real UI |
| typecheck · lint · tests · credential scan | 2 parallel reviewers: spec + quality/security |
| the report re-derived from git (`verify-report.sh`) | verdict-changing findings refuted before they cost an iterate cycle |
| commit, box, one progress line | production build · spec merge · archive |
| screenshot for UI work | optional wiki/retrospective when enabled |

Three things that used to be assertions are now arithmetic:

| Script | What it stopped us trusting |
| --- | --- |
| `scripts/verify-report.sh` | a build report written by the agent being graded. Re-derives the sha, the one-commit rule, the Iron Law's test file, and the credential scan straight from git. |
| `scripts/design-check.sh` | "check every fg/bg pair against WCAG AA". It computes about 40 contrast ratios, across light and dark. It also checks the 4px grid, the radius scale, and the type budgets. |
| `review-work` Step 2a | one reviewer's claim going straight to an unchecked box. A read-only skeptic must name a **specific** mitigation, with a location, before a finding leaves the verdict. |

## The Iron Law (software projects)

```
NO PRODUCTION CODE WITHOUT A FAILING TEST FIRST
```

When you write the code before the test, **delete the code**. Not "keep it as reference", and not "adapt it". This comes from obra/superpowers word for word, because the discipline is what stops the rationalization.

Since v0.13 a script also checks it. `verify-report.sh` refuses a commit whose diff holds no test file. It states plainly what that proves: *a test file in the diff is evidence of test-alongside, not proof of test-first*. A gate that overclaims is worse than no gate.

## First paint

Every UI project starts with `F0-foundation`. The runnable application shell appears in **iteration 1**. Then the token-backed shared primitives render in a `/__preview` gallery. F1 and the backend work wait until that base passes its gate and archives.

The preview boots once, and it stays warm for the whole run. Every `ui-*` task screenshots itself against it. A component that compiles and renders blank is a **failed gate**, not a surprise three tasks later. → [`references/first-paint.md`](./references/first-paint.md)

## Parallel bands

![Parallel bands](./assets/parallel-bands.svg)

`/do-it:loop` builds in **bands** — N subagents dispatched in one message. One rule makes it safe:

```
Subagents write CODE. The loop thread writes BOOKKEEPING.
```

A build subagent touches the source, the tests, its own commit, and its own screenshot, **inside its own worktree**. It never touches shared `.do-it/**`, `AGENTS.md`, or `docs/**`. The loop thread checks every report, and then rewrites the shared state once per band.

This is not fussiness. `git worktree add` shares the *repository*, not the *working tree*. `.do-it/` is a separate diverging copy in each worktree. Two subagents that tick a box in "the same" `tasks.md` tick two different files, and one quietly wins at the merge. The width is `min(qualifying tasks, subagent_concurrency, 5)`. → [`references/parallel-loop.md`](./references/parallel-loop.md)

## Autonomous: `/do-it:loop`

```
/do-it:loop          build until the MVP is done, self-paced
/do-it:loop 40       …with the iteration ceiling at 40
/do-it:loop 10m      interval mode — only for waiting on CI/review/deploys
/do-it:loop stop     end the run
```

**The stop condition is a script, not a feeling.** `scripts/loop-guard.sh` reads six things · open changes · unchecked tasks · the gate state · the last verdict · PRD features with no change folder · a content-sensitive repo hash. It then exits `0` (keep going), `10` (complete), or `20` (blocked, stalled, or at the ceiling). The loop obeys the exit code. The guard also owns the ceiling, the no-progress breaker, and the blocked states.

**Every stop says why.** The guard prints `exit_code`, `stop_class`, `reason`, and `next`. The loop prints those lines to you, word for word, before it ends. You never get a silent stop, and you always get the command that clears it.

Three settings, asked once at launch, decide when it hands back: `review_mode`, `safety_stops`, `autonomy_level`. The deliberate human checkpoint is `/do-it:grill`.

**Legacy driver.** `/do-it:ralph` runs on the plugin's Stop hook, re-feeding the iteration contract until a completion token or the ceiling. Use it when the native loop isn't available; never both on one project.

**Branching.** One branch per change (`feat/{feature}-{slug}`), left for you to merge or PR unless `auto_merge: true` — enforced by a `PreToolUse` hook, not just instructed.

## Commands

```
/do-it:do        Entry point. Routes to the right step from project state.
/do-it:prd       Generate or update the PRD (greenfield).
/do-it:map       Map an existing codebase; migrates GSD/Superpowers state.
/do-it:config    Review/upgrade _meta.json. --check for CI; --yes to apply.
/do-it:grill     Adversarial review of a PRD, proposal, or design spec.
/do-it:design    Tokens + foundation manifest + entity contracts. --full later.
/do-it:preview   Start/reuse a warm preview and screenshot it. status | stop | <route>
/do-it:build     Build the next band of tasks, TDD. Fires the UI gate and review when due.
                 --workflow dispatches the band as a graph (interactive only).
/do-it:review    Feature review, 2 subagents in parallel. <change-id>/<task-id> = one task.
/do-it:iterate   Apply review fixes under root-cause discipline.
/do-it:loop      Build autonomously until the MVP is done. ← recommended
/do-it:ralph     Same job, legacy Stop-hook driver.
/do-it:retrospect     Explicitly mine a completed run into durable lessons.
/do-it:cancel-ralph   Cancel the active loop, either driver.
/do-it:status    Read-only dashboard: features, change, gates, coverage, next step.
/do-it:statusline     Install/remove the live status line (one-time).
```

> **Claude Code:** `/do-it:<workflow>`.  **Codex CLI:** `$do-it <workflow>`, e.g. `$do-it build`.

## Quick start

```
# Greenfield
/do-it:prd https://notion.so MyNotes   # PRD, argued from several pages of the source
/do-it:grill                           # challenge it before any code
/do-it:design                          # tokens + component foundation contract
/do-it:build                           # F0 shell on screen, then shared components
/do-it:review                          # two-stage review, end of feature

# Brownfield (incl. GSD / Superpowers projects)
/do-it:map        →  /do-it:prd  →  /do-it:build

# Autonomous
/do-it:loop 20    →  /do-it:loop stop
```

Watch `.do-it/progress.md` for the log and `.do-it/loop-memo.md` for what the loop is doing right now. On very long runs, cancel, `/clear`, and re-run — the memo restores position in one read. `/do-it:status` briefs you any time you've stepped away.

## Artifacts on disk

```
.do-it/                    Build workspace
├── specs/                 _meta.json · prd.md · <domain>/spec.md ← SOURCE OF TRUTH
├── changes/<date-id>/     proposal · design · tasks · specs/ delta · review-N.json   (archive/ when done)
├── codebase/              brownfield context map
├── design/                tokens.json · foundation.json · data contracts
├── progress.md            append-only log, one line per task
├── loop-memo.md           rolling memory — read first, rewrite once per band
└── preview.json  loop.log  loop-state   preview handle · metrics · loop counters

docs/                      optional LLM Wiki when knowledge maintenance is enabled
├── index.md log.md overview.md
└── entities/ concepts/ design-system/
```

Code-first is the default: `knowledge_maintenance: false`. Product gates stay strict; prose maintenance moves off the critical path. The loop does not need `docs/` to finish product work, and the direct wiki and retrospective commands always work.

## Designer-led workflow (UI-first, adapter pattern)

Set `frontend_first: true` in the PRD's §1.0 metadata. The backend code then waits until that feature's UI passes its gate. **No throwaway prototype:** every component you build is the real, shipping one. A data hook points at a swappable source · fixtures on day one · the real API on day N. The components above the hook never change.

```
src/components/…   real, ships — imports from hooks/
src/hooks/…        the swap point — fixtures or api, by env var
src/data/          types.ts (contract) · fixtures.ts (first) · api.ts (later)

F0: ui-shell → ui-foundation(s) → gate → archive
F1+: ui-types → ui-fixtures → ui-component → ui-wire
             ─── UI-first review gate ───
      data-schema → wire-api → wire-swap → archive change
```

`fixtures.ts` is moved (not deleted) to `src/test/fixtures/` after `wire-swap` — it stays useful for tests. → [`references/adapter-pattern.md`](./references/adapter-pattern.md), [`references/layer-ordering.md`](./references/layer-ordering.md)

## Dynamic workflows — optional, and never in the loop

Three one-shot commands can dispatch a plugin-shipped orchestration script instead of hand-dispatching subagents: `/do-it:build --workflow`, `/do-it:map`, `/do-it:retrospect`. What that buys is real but narrow — schema-validated returns on the edges between agents, and per-node model tiering.

**`/do-it:loop` and `/do-it:ralph` never dispatch one.** Three reasons, and each one is enough. Under the Stop hook a background run has nothing to await into. Nothing on the disk records a band in flight. The next iteration would fire a second concurrent band into the same worktree. A background writer that races the bookkeeper breaks the one rule the parallel loop rests on.

The Workflow tool is absent, or the host refuses a plugin-shipped script path? Every command then falls back to the `Task` path, unchanged. **Nothing in Do-it needs a workflow.** → [`references/workflow-dispatch.md`](./references/workflow-dispatch.md)

## Model tiers

`_meta.json.model_tiers` maps a layer tag to a model. A shipped default moves cost in **one direction only**. `ui-types` and `ui-fixtures` run on the cheapest tier, because a command proves their correctness, and no reader has to. Everything else inherits your session model. No layer defaults to an expensive one, because a plugin update must never quietly change what your migration costs. → [`references/model-tiers.md`](./references/model-tiers.md)

## House voice

Tokens written are tokens re-read — `progress.md`, the memo, and `docs/` come back every later iteration, so verbose artifacts tax the whole run. **Artifacts** get a compressed caveman register with enforced caps; **instructions** (skills, commands, briefs) get distilled English. Security warnings, decision blocks, and destructive-action text are never compressed. → [`references/voice.md`](./references/voice.md), enforced by `scripts/doc-budget.sh`

## Status line

> **One-time setup:** Claude Code runs a status-line command only from **user** settings, and plugins can't ship one. Run `/do-it:statusline` once; `remove` undoes it.

```
◆ my-app ▸ 2026-05-26-add-auth ▸ 3/8   🌿 main ±4
[Opus] ████░░░░░░ 42% · 🕐14:30 · ⏱1h30m · 💰$1.23 · 5h 63%
🔄 LOOP ● iter 3/20 ▰▱▱▱▱▱▱▱ · active · ⏳7m · auto:balanced
```

Line 3 shows only while a loop runs. Its `●` dot follows the transcript's mtime, and it ages on its own · `active` under 45s · `quiet` under 3m · `idle — may be stopped` at 3m or more. A stalled loop becomes visible on its own. You do not have to ask.

## Migration

`/do-it:config` validates and upgrades an existing `_meta.json` to schema **0.7.0** with a diff, timestamped backup, and atomic write. `/do-it:map --migrate` converts GSD, Superpowers, and Ralph v0.1 planning layouts.

## Verification

```bash
for s in scripts/*.sh hooks/*.sh tests/*.sh statusline.sh; do bash -n "$s" || echo "FAIL $s"; done
for t in tests/*.test.sh; do bash "$t" >/dev/null || echo "FAIL $t"; done
```

Five suites: `meta-config`, `verify-report`, `design-check`, `loop-guard-foundation`, `workflows`. The last needs `node` and skips without it.

## What's distilled from where

| Source | What we took |
|---|---|
| [obra/superpowers](https://github.com/obra/superpowers) | TDD Iron Law, subagent-driven development, root-cause debugging |
| [mattpocock/skills](https://github.com/mattpocock/skills) | Adversarial grilling, vertical-slice decomposition |
| [ralph-wiggum](https://github.com/anthropics/claude-code/tree/main/plugins/ralph-wiggum) | In-session loop: a Stop hook that blocks exit and re-feeds the prompt |
| [snarktank/ralph](https://github.com/snarktank/ralph) | Prompt-as-program discipline, the `<promise>…</promise>` stop token |
| [Fission-AI/OpenSpec](https://github.com/Fission-AI/OpenSpec) | `specs/` + `changes/<id>/`, RFC 2119 keywords, GIVEN/WHEN/THEN |
| [gsd-build/get-shit-done](https://github.com/gsd-build/get-shit-done) | `/do-it:map` — parallel subagents → 7 codebase files |
| [owl-listener/designer-skills](https://github.com/owl-listener/designer-skills) | Behavioral personas, visual hierarchy, a11y audit, Hicks's/Fitts's laws |
| [Karpathy's LLM Wiki](https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f) | `docs/` is LLM-owned — index, log, entity pages |
| [caveman](https://github.com/juliusbrussee/caveman) | The compression that shaped the RECORD class in the house voice |

## License

MIT. It stands on the work of Jesse Vincent · Matt Pocock · Geoffrey Huntley · snarktank · Fission AI · the gsd-build authors · owl-listener · Andrej Karpathy.

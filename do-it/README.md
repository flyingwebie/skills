# 🛠️ Do-it

> Spec-driven MVP builder for Claude Code and Codex CLI.
> **PRD → Grill → Design → Preview → Build → Review → Iterate**, with an autonomous loop, brownfield mapping, psychology-driven UX, and self-maintaining LLM Wiki docs.

[![Version](https://img.shields.io/badge/version-0.11.0-3F7EE0?style=flat-square)](./.claude-plugin/plugin.json)
[![Distilled from](https://img.shields.io/badge/distilled%20from-8%20systems-F59E0B?style=flat-square)](#whats-distilled-from-where)
[![Author](https://img.shields.io/badge/by-Flying%20Web%20Solutions-0EA5E9?style=flat-square)](https://flyingweb.ie)

From "I have an idea" to "I have a deployed MVP" without losing the plot in the middle.

> **Claude Code:** `/do-it:<workflow>`.  **Codex CLI:** `$do-it <workflow>`, e.g. `$do-it build`.

```mermaid
flowchart LR
    A["📄 /prd"] --> B["🔥 /grill"]
    B --> C["🎨 /design"]
    C --> P["👀 /preview — first pixel"]
    P --> D["🔨 /build"]
    D --> E{"gates green?"}
    E -->|no| F["♻️ /iterate — root cause only"]
    F --> D
    E -->|"feature done"| G["🔍 /review — spec + quality, in parallel"]
    G -->|REVISE| F
    G -->|PASS| H["📚 docs wiki pass + 🧠 /retrospect"]
    H --> I["📦 archive change"]
    I --> D
    J["🗺️ /map — brownfield"] -.-> A
    K["🔁 /loop — autonomous"] -.-> D
```

## What's distilled from where

| Source | What we took |
|---|---|
| [obra/superpowers](https://github.com/obra/superpowers) | TDD Iron Law, subagent-driven development, root-cause debugging |
| [mattpocock/skills](https://github.com/mattpocock/skills) | Adversarial grilling, vertical-slice decomposition |
| [ralph-wiggum](https://github.com/anthropics/claude-code/tree/main/plugins/ralph-wiggum) | In-session loop: a Stop hook that blocks exit and re-feeds the prompt |
| [snarktank/ralph](https://github.com/snarktank/ralph) | Prompt-as-program discipline, the `<promise>…</promise>` stop token |
| [Fission-AI/OpenSpec](https://github.com/Fission-AI/OpenSpec) | `specs/` + `changes/<id>/`, RFC 2119 keywords, GIVEN/WHEN/THEN |
| [gsd-build/get-shit-done](https://github.com/gsd-build/get-shit-done) | `/do-it:map` — 4 parallel subagents → 7 codebase files |
| [owl-listener/designer-skills](https://github.com/owl-listener/designer-skills) | Behavioral personas, visual hierarchy, a11y audit, Hicks's/Fitts's laws |
| [Karpathy's LLM Wiki](https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f) | `docs/` is LLM-owned — index, log, entity pages |
| [caveman](https://github.com/juliusbrussee/caveman) | The compressed house voice every artifact is written in |

## Build fast, verify continuously, judge once

Verification is mechanical and runs **every task**. Language-model judgment runs **once per feature**.

| Every task — no LLM reviewers | Every feature — once |
|---|---|
| failing test first (Iron Law) | UI-first gate: self-check + the real UI, via [argent](https://github.com/software-mansion/argent) (mobile) or [Playwright MCP](https://playwright.dev/docs/getting-started-mcp) (web) |
| `typecheck_cmd` · `lint_cmd` · `test_cmd` green | review — 2 subagents **in parallel**: spec compliance, quality + security |
| `scripts/security-check.sh` blocks credentials | one `docs/` wiki pass — writes, repairs, verifies in one dispatch |
| commit, box checked, one line of progress | retrospective → `AGENTS.md` + `lessons.md`, then archive |

An 8-task feature costs **12 dispatches instead of 40**, and a feature-scoped reviewer catches what a per-task one cannot: incoherence between tasks, a later task regressing an earlier one, duplication visible only across the change. Trade: a design mistake in task 2 surfaces at task 8. Buy it back with `review_cadence` / `wiki_cadence` / `ui_verify` / `security_scan` in `_meta.json` ([`references/meta-schema.md`](./references/meta-schema.md)) — or, for one risky task, run `/do-it:review <change-id>/<task-id>` by hand.

## Commands

```
/do-it:do        Entry point. Routes to the right step from project state.
/do-it:prd       Generate or update the PRD (greenfield).
/do-it:map       Map an existing codebase; migrates GSD/Superpowers state.
/do-it:grill     Adversarial review of a PRD, proposal, or design spec.
/do-it:design    Design tokens + per-entity contracts (fast path). --full for the rest.
/do-it:preview   Start/reuse a warm preview and screenshot it. status | stop | <route>
/do-it:build     Build the next band of tasks, TDD. Fires the UI gate and review when due.
/do-it:review    Feature review, 2 subagents in parallel. <change-id>/<task-id> = one task.
/do-it:iterate   Apply review fixes under root-cause discipline.
/do-it:loop      Build autonomously until the MVP is done. ← recommended
/do-it:ralph     Same job, legacy Stop-hook driver.
/do-it:retrospect     Mine the run into AGENTS.md + docs/concepts/lessons.md.
/do-it:cancel-ralph   Cancel the active loop, either driver.
/do-it:status    Read-only dashboard: features, change, gates, coverage, next step.
/do-it:statusline     Install/remove the live status line (one-time).
```

## Artifacts on disk

```
.do-it/                    Build workspace
├── specs/                 _meta.json · prd.md · <domain>/spec.md ← SOURCE OF TRUTH
├── changes/<date-id>/     proposal · design · tasks · specs/ delta   (archive/ when done)
├── codebase/  design/     brownfield map (/do-it:map) · design system (/do-it:design)
├── progress.md            append-only log, one line per task
├── loop-memo.md           rolling memory — read first each iteration
└── preview.json  loop.log  loop-state   preview handle · metrics · loop counters

docs/                      LLM WIKI at project root
├── index.md log.md overview.md      catalog · chronological log · summary
└── entities/ concepts/ design-system/
```

Karpathy's principle: the LLM writes and maintains the wiki — you read it.

## The Iron Law (software projects)

```
NO PRODUCTION CODE WITHOUT A FAILING TEST FIRST
```

If code is written before the test, **delete it**. Lifted verbatim from obra/superpowers because the discipline is what stops rationalization.

## First paint

You see the app running before you see a task list. The first change is `F0-shell` — one `ui-shell` task ending in a screenshot of a running app. After that the preview stays **warm**: booted once, screenshotted after every `ui-*` task, torn down at the end of the run, with a `/__preview` gallery route rendering each component the moment it is built. `/do-it:preview` gets a screenshot on demand. → [`references/first-paint.md`](./references/first-paint.md)

## Parallel bands

`/do-it:loop` builds in **bands** — N build subagents dispatched in one message. The rule that makes it safe:

```
Subagents write CODE. The loop thread writes BOOKKEEPING.
```

A **build** subagent touches source, tests, and its own commit inside **its own worktree**, never `.do-it/**`, `AGENTS.md`, or `docs/**` — its own `.do-it/preview/` screenshot is the one exception. (The wiki-pass and retrospect subagents are not build workers: they run at a barrier, alone, and own `docs/` and `AGENTS.md` by design.) One writer for shared state means the interesting race does not exist. Width is `min(qualifying tasks, subagent_concurrency, 5)`; width 1 is the serial path exactly. → [`references/parallel-loop.md`](./references/parallel-loop.md)

## House voice

Tokens written are tokens re-read — `progress.md`, the memo, and `docs/` come back every later iteration, so verbose artifacts tax the whole run. **Artifacts** get a compressed caveman register with enforced caps; **instructions** (skills, commands, briefs) get distilled English. Security warnings, decision blocks, and destructive-action text are never compressed. → [`references/voice.md`](./references/voice.md), enforced by `scripts/doc-budget.sh`

## Autonomous: `/do-it:loop`

```
/do-it:loop          build until the MVP is done, self-paced
/do-it:loop 40       …with the iteration ceiling at 40
/do-it:loop 10m      interval mode — only for waiting on CI/review/deploys
/do-it:loop stop     end the run
```

**The stop condition is a script, not a vibe.** `scripts/loop-guard.sh` reads open changes, unchecked tasks, gate state, the last verdict, PRD features with no change folder, and a content-sensitive repo hash, then exits `0` (keep going), `10` (complete), or `20` (blocked / stalled / ceiling). The loop obeys the exit code. The guard also owns the ceiling, the no-progress breaker, and blocked states.

Three `_meta.json` settings, asked once at launch, decide when it hands back: `review_mode` (`auto` runs the UI gate itself, `manual` pauses at it), `safety_stops` (pause before destructive actions), `autonomy_level`. The deliberate human checkpoint is `/do-it:grill`.

**Legacy driver.** `/do-it:ralph` runs on the plugin's Stop hook, which blocks each turn-end and re-feeds the contract until `<promise>COMPLETE</promise>`, `<promise>PAUSE</promise>`, or the ceiling. Use it when the native loop isn't available; never both on one project. `/do-it:cancel-ralph` cancels either.

**Branching.** One branch per change (`feat/{feature}-{slug}`), features stack, and the branch is left for you to merge or PR unless `auto_merge: true` — enforced by a `PreToolUse` hook, not just instructed. → [`references/meta-schema.md`](./references/meta-schema.md)

## Status line

> **One-time setup:** Claude Code runs a status-line command only from **user** settings, and plugins can't ship one. Run `/do-it:statusline` once; `remove` undoes it.

```
◆ my-app ▸ 2026-05-26-add-auth ▸ 3/8   🌿 main ±4
[Opus] ████░░░░░░ 42% · 🕐14:30 · ⏱1h30m · 💰$1.23 · 5h 63%
🔄 LOOP ● iter 3/20 ▰▱▱▱▱▱▱▱ · active · ⏳7m · auto:balanced
```

Line 3 shows only while a loop runs. Its `●` dot follows the transcript's mtime and ages on its own — `active` (< 45s), `quiet` (< 3m), `idle — may be stopped` (≥ 3m) — so a stalled loop becomes visible without you asking.

## Quick start

```
# Greenfield
/do-it:prd https://notion.so MyNotes   # PRD
/do-it:grill                           # challenge it before any code
/do-it:design                          # persona-driven design system
/do-it:build                           # F0-shell first — an app you can look at
/do-it:review                          # two-stage review, end of feature

# Brownfield (incl. GSD / Superpowers projects)
/do-it:map        →  /do-it:prd  →  /do-it:build

# Autonomous
/do-it:loop 20    →  /do-it:loop stop
```

Watch `.do-it/progress.md` for the log and `.do-it/loop-memo.md` for what the loop is doing right now. On very long runs, cancel, `/clear`, and re-run — the memo restores position in one read. `/do-it:status` briefs you any time you've stepped away.

## Designer-led workflow (UI-first, adapter pattern)

Set `frontend_first: true` in the PRD's §1.0 metadata and backend code is blocked until that feature's UI passes its gate. **No throwaway prototypes:** every component you build is the real, shipping one. Data hooks point at a swappable source — fixtures on day one, the real API on day N — and the components above the hook never change.

```
src/components/…   real, ships — imports from hooks/
src/hooks/…        the swap point — fixtures or api, by env var
src/data/          types.ts (contract) · fixtures.ts (first) · api.ts (later)

ui-types → ui-fixtures → ui-component → ui-wire
        ─── UI-first review gate ───
data-schema → wire-api → wire-swap → archive change
```

`fixtures.ts` is moved (not deleted) to `src/test/fixtures/` after `wire-swap` — it stays useful for tests. → [`references/adapter-pattern.md`](./references/adapter-pattern.md), [`references/layer-ordering.md`](./references/layer-ordering.md)

## Migration

`/do-it:map` detects and migrates **GSD** (`.planning/codebase/`), **Superpowers** (`docs/superpowers/`), and **Ralph Loop v0.1** (`plan.json`) projects into `.do-it/`. It asks before overwriting and archives the prior layout to `.do-it/migration-backup/`.

## License

MIT. Built on the shoulders of Jesse Vincent, Matt Pocock, Geoffrey Huntley, snarktank, Fission AI, the gsd-build authors, owl-listener, and Andrej Karpathy.

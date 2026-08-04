# 🛠️ Do-it

> Spec-driven MVP builder for Codex CLI and Claude Code.
> **PRD → Grill → Design → Build → Review → Iterate**, with an in-session autonomous loop, brownfield mapping, psychology-driven UX, and self-maintaining LLM Wiki docs.

[![Version](https://img.shields.io/badge/version-0.10.0-3F7EE0?style=flat-square)](./.claude-plugin/plugin.json)
[![Type](https://img.shields.io/badge/type-plugin-8A4FFF?style=flat-square)](https://docs.claude.com/en/docs/claude-code/plugins)
[![Cadence](https://img.shields.io/badge/judgment-once%20per%20feature-16A34A?style=flat-square)](#build-fast-verify-continuously-judge-once-v010)
[![Loop](https://img.shields.io/badge/autonomous-%2Fdo--it%3Aloop-EA580C?style=flat-square)](#)
[![Distilled from](https://img.shields.io/badge/distilled%20from-7%20systems-F59E0B?style=flat-square)](#whats-distilled-from-where)
[![Author](https://img.shields.io/badge/by-Flying%20Web%20Solutions-0EA5E9?style=flat-square)](https://flyingweb.ie)

A productivity plugin that takes you from "I have an idea" to "I have a deployed MVP" without losing the plot in the middle. Distilled from seven reference systems and welded into one disciplined workflow.

> **Codex CLI:** invoke workflows as `$do-it <workflow>`, for example `$do-it build` or `$do-it status`. Use `$do-it ralph` for autonomous runs; the `loop` workflow is Claude-native unless Codex exposes a compatible loop skill. Review and trust the bundled hooks with `/hooks`.
>
> **Claude Code:** the existing `/do-it:<workflow>` commands remain unchanged.

```mermaid
flowchart LR
    A["📄 /prd"] --> B["🔥 /grill"]
    B --> C["🎨 /design"]
    C --> D["🔨 /build"]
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
| [obra/superpowers](https://github.com/obra/superpowers) | TDD Iron Law, subagent-driven development, anti-rationalization gates, root-cause debugging |
| [mattpocock/skills](https://github.com/mattpocock/skills) | Adversarial grilling, vertical-slice decomposition |
| [anthropics/claude-code · ralph-wiggum](https://github.com/anthropics/claude-code/tree/main/plugins/ralph-wiggum) | The **in-session** Ralph loop: a Stop hook that blocks session exit and re-feeds the prompt — no external terminal |
| [snarktank/ralph](https://github.com/snarktank/ralph) | The prompt-as-program discipline and the `<promise>…</promise>` stop token |
| [Fission-AI/OpenSpec](https://github.com/Fission-AI/OpenSpec) | Spec-driven change proposals: `specs/` (source of truth) + `changes/<id>/` (proposals) + archival on completion. RFC 2119 keywords, GIVEN/WHEN/THEN scenarios |
| [gsd-build/get-shit-done](https://github.com/gsd-build/get-shit-done) | The `/do-it:map` brownfield mapper — 4 parallel subagents → 7 codebase files |
| [owl-listener/designer-skills](https://github.com/owl-listener/designer-skills) | Psychology-driven UX/UI: behavioral personas (Cooper), visual hierarchy, accessibility audit, Hicks's/Fitts's laws |
| [Karpathy's LLM Wiki](https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f) | `docs/` is LLM-owned; index + log + entity pages, refreshed at each feature boundary |

## Build fast, verify continuously, judge once (v0.10)

The point of this plugin is an MVP that works, reached quickly. Before v0.10 it spent most of its tokens re-reviewing: every task got three fresh review subagents plus a docs pass, so an 8-task feature cost **32 review dispatches and 8 wiki passes** — each one re-reading the same spec and diff from cold to re-confirm what the test suite had already proved.

Now judgment runs **once per feature**:

| Every task — mechanical, no LLM reviewers, no token cost | Every feature — once |
|---|---|
| failing test first (Iron Law) | UI-first gate: mechanical self-check + real UI driven by [argent](https://github.com/software-mansion/argent) (mobile) or [Playwright MCP](https://playwright.dev/docs/getting-started-mcp) (web) |
| `typecheck_cmd` · `lint_cmd` · `test_cmd` green | feature review — 2 subagents **in parallel**: spec compliance, quality + security |
| `scripts/security-check.sh` — blocks on committed credentials | one `docs/` wiki pass (writes, repairs, and verifies in a single dispatch) |
| one commit, box checked, one line of progress, memo updated | retrospective → `AGENTS.md` + `docs/concepts/lessons.md`, then archive |

Same 8-task feature: **12 dispatches instead of 40**. And a feature-scoped reviewer catches three things a per-task one structurally cannot — incoherence between tasks, a later task regressing an earlier one, and duplication that only shows up across the whole change.

**Nothing about testing or security got looser.** Every task still writes the failing test first, still has to be green on types/lint/tests, and still gets its diff scanned for credentials before it can commit — those are mechanical, so they cost nothing and run every time. What changed is *when a language model applies judgment*.

**The trade, stated plainly:** a design mistake in task 2 surfaces at task 8 rather than task 3. Three dials in `.do-it/specs/_meta.json` let you buy it back:

```jsonc
{
  "review_cadence": "per-feature",  // per-task restores the old behavior; off disables auto-review
  "wiki_cadence":   "per-feature",  // per-task | off
  "ui_verify":      "auto",         // argent | playwright | manual | none
  "security_scan":  true
}
```

For a single risky task, don't change the cadence — run `/do-it:review <change-id>/<task-id>` by hand. That escape hatch always works, whatever the settings say.

## Commands

All commands are plugin-prefixed (`/do-it:*`) to avoid collisions.

```
/do-it:do        Entry point. Routes to the right step based on project state.
/do-it:prd       Generate or update the PRD (greenfield).
/do-it:map       Map an existing codebase (brownfield) — migrates GSD/Superpowers state if found.
/do-it:grill     Adversarial review of whatever's in front: PRD, change proposal, design spec.
/do-it:design    Generate persona-driven design system + data/contracts.ts. Runs once between PRD and Build.
/do-it:build     Build one task of the next open change. TDD; runs the UI-first gate and the feature review when they fire.
/do-it:review    Feature review — spec compliance + quality/security, two subagents in parallel. `<change-id>/<task-id>` to review one task.
/do-it:iterate   Apply review fixes under root-cause discipline.
/do-it:loop      Build autonomously until the MVP is done. Native loop + deterministic stop. ← recommended
/do-it:ralph     Same job on the legacy Stop-hook driver. Use when the native loop isn't available.
/do-it:retrospect  Mine the run into AGENTS.md + docs/concepts/lessons.md (auto-runs at each change archive).
/do-it:cancel-ralph  Cancel the active loop, either driver. (`/do-it:loop stop` does the same.)
/do-it:status    Read-only project dashboard. Features, current change, gates, spec coverage, next step.
/do-it:statusline  Install/remove the live status line into your settings (one-time).
```

## Architecture: artifacts on disk

Every Do-it project grows two top-level directories:

```
.do-it/                              Spec-driven workspace (Do-it owns this)
├── specs/                           SOURCE OF TRUTH — current behavior
│   ├── _meta.json                   project_name, project_type, branch_name
│   ├── <domain>/spec.md             ### Requirement / #### Scenario (GIVEN/WHEN/THEN) with SHALL keywords
│   └── prd.md                       The original PRD (preserved unchanged)
├── changes/                         Proposed modifications (OpenSpec model)
│   ├── <YYYY-MM-DD-change-id>/      Each change is a folder
│   │   ├── proposal.md              Why & scope
│   │   ├── design.md                Technical approach
│   │   ├── tasks.md                 TDD checklist
│   │   └── specs/<domain>/spec.md   Delta: ## ADDED / ## MODIFIED / ## REMOVED
│   └── archive/                     Completed changes (merged to specs/)
│       └── <YYYY-MM-DD-change-id>/
├── codebase/                        Brownfield map (output of /do-it:map)
│   ├── STACK.md  INTEGRATIONS.md  ARCHITECTURE.md  STRUCTURE.md
│   └── CONVENTIONS.md  TESTING.md  CONCERNS.md
├── design/                          UX/UI artifacts (output of /do-it:design)
│   ├── personas.md                  Behavioral personas (Cooper)
│   ├── tokens.json                  Color + typography + spacing tokens
│   ├── components.md                Component specs
│   └── system.md                    Full design system overview
├── progress.md                      Append-only iteration log
├── loop-memo.md                     Rolling working memory (80-line cap) — read first each iteration
├── loop.log                         Per-iteration metrics (same format from either loop driver)
└── loop-state                       /do-it:loop counters, owned by scripts/loop-guard.sh.
                                     Ephemeral — safe to .gitignore. Cleared by /do-it:loop stop.

.claude/
└── do-it-ralph.local.md             Legacy Stop-hook loop state (frontmatter + iteration contract).
                                     Materialized by /do-it:ralph; read by the bundled Stop hook;
                                     auto-removed on COMPLETE, PAUSE, or max iterations.

docs/                                LLM WIKI — at project root, LLM-owned
├── index.md                         Catalog of every doc page (read first)
├── log.md                           Chronological append-only log
├── overview.md                      One-paragraph project summary, links to entities & concepts
├── entities/                        Per-module pages (auto-updated on /do-it:build)
├── concepts/                        Cross-cutting concepts (data model, auth, etc.)
└── design-system/                   Mirrors .do-it/design/, written for humans
```

The split: **`.do-it/` is the build workspace**, **`docs/` is the read-it-like-a-wiki output**. Karpathy's principle: the LLM writes and maintains the wiki — you read it.

## The Iron Law (software projects)

```
NO PRODUCTION CODE WITHOUT A FAILING TEST FIRST
```

If code is written before the test, **delete it**. Lifted verbatim from obra/superpowers because the discipline is what stops rationalization.

## Autonomous: `/do-it:loop`

```
/do-it:loop          build until the MVP is done, self-paced
/do-it:loop 40       …with the iteration ceiling at 40
/do-it:loop 10m      interval mode — only for waiting on CI/review/deploys
/do-it:loop stop     end the run
```

Built on Claude Code's native loop, following [Getting started with loops](https://claude.com/blog/getting-started-with-loops):

- **The stop condition is a script, not a vibe.** `scripts/loop-guard.sh` reads open changes, unchecked tasks, gate state, the last verdict, PRD features without a change folder, and a content-sensitive repo hash, then exits `0` (keep going), `10` (complete), or `20` (blocked / stalled / ceiling). The loop obeys the exit code. A model that "feels done" is not a completion signal.
- **Verification is encoded.** The guard, `security-check.sh`, and the per-task gates are scripts the model runs — not judgments it reproduces from memory.
- **The re-fed prompt is ~20 lines**, pointing at the guard and the skills, instead of a 130-line contract re-read every iteration.
- **Boundaries are explicit:** iteration ceiling, no-progress breaker, and blocked states (an open `### Decision needed` / `### Needs grill` block, or a REJECT verdict) all live in the guard.

It stops when every PRD feature has a change folder and no changes are open, when something needs a human, or at the ceiling. `.do-it/loop-state` holds the counters; `.do-it/loop.log` gets one line per iteration in the same format the Stop hook writes, so `/do-it:status` and `/do-it:retrospect` read both drivers identically.

For work that should outlive your laptop, move it to a scheduled cloud run (`/schedule`).

### The legacy driver: `/do-it:ralph`

`/do-it:ralph` runs **inside your current Claude Code session** on the plugin's own **Stop hook** (`hooks/stop-hook.sh`): while `.claude/do-it-ralph.local.md` exists, each time Claude tries to end its turn the hook blocks the exit and feeds the **same iteration contract** back. No `bash doit.sh`, no `claude --print`.

Adapted from anthropics/claude-code's `ralph-wiggum` plugin. Still fully supported — use it when the native loop isn't available in your environment. **Don't run both drivers on one project.** `/do-it:cancel-ralph` cancels whichever is active.

## Stop tokens (Ralph driver)

The loop has two grep-checkable, ungame-able exits (plus the `max_iterations` ceiling and, since v0.9.0, a **no-progress circuit breaker** — `no_progress_limit` unchanged-repo iterations, default 3, stop the loop and point at the memo's "Tried & failed"):

- `<promise>COMPLETE</promise>` — every requirement in `.do-it/specs/` is implemented and no open changes remain.
- `<promise>PAUSE</promise>` — a human checkpoint was reached; the loop stops cleanly and you resume with `/do-it:ralph`.

The Stop hook matches the literal tag (scanning the last assistant messages after your last prompt, so a token followed by a short follow-up line still counts), removes the state file, and lets the session exit. Every parse failure fails safe — the state file is kept and you resume with `/do-it:ralph`. Cancel manually any time with `/do-it:cancel-ralph`.

**The loop remembers and improves (v0.9.0):** `.do-it/loop-memo.md` carries what runs 1..N-1 did and ruled out into run N; at every change archive a fresh-context retrospective promotes hard-won lessons into a capped, structured `AGENTS.md` and a `docs/concepts/lessons.md` failure catalog; `.do-it/loop.log` + `scripts/loop-metrics.sh` give `/do-it:status` and `/do-it:retrospect` real numbers (pass rate, revise/reject counts, stalls).

### How far it runs unattended

The loop builds **task after task in the same turn** — it does not stop after one task. (Advancing between tasks is something the model does directly; the Stop hook only re-feeds the contract as a *backstop* if a turn is cut short, and it fails safe — a transient hiccup pauses and keeps the state file rather than killing the loop.) It runs task → task → gate → feature review → archive on its own; the deliberate human checkpoint is **`/do-it:grill`**. Three `_meta.json` settings — asked once at launch and saved — control when it stops:

- **`review_mode`** (`auto` default / `manual`): behavior at the **UI-first gate**. In `auto`, the loop runs the gate itself — mechanical self-check, then drives the real UI with the `ui_verify` driver (argent for mobile, Playwright for web; it asks you once when `platforms` is ambiguous, and degrades to a manual checklist when neither is installed) — writes the gate-passed marker when green, and keeps going. In `manual` it pauses at each gate so you look at the running UI yourself. (The *feature* review is governed by `review_cadence`, not this key.)
- **`safety_stops`** (`true` default / `false`): in `true`, it still pauses before destructive/irreversible actions (data-loss migrations, history rewrites, secrets/payments/external side effects) even in `auto`. In `false`, it stops only for grill, completion, or max iterations.
- **`autonomy_level`** (`cautious`/`balanced`/`autonomous`): how genuine ambiguity is handled — route to `/do-it:grill`, or (in `autonomous`) document an assumption and continue.

If `_meta.json` is missing a setting, the loop asks you once and saves your answer, so it is a one-time choice per project.

**Branching.** `/do-it:build`, `/do-it:loop`, and `/do-it:ralph` work **one branch per change**: before a change's first task they create the branch off the current HEAD and commit all of that change's tasks there. Features **stack** (F1 branches off F0's branch). The branch is **left for you to merge or open a PR** — no auto-merge — unless you set `auto_merge: true` in `_meta.json`.

#### Personalizing the branch name

Branch names are a **template** you control with `branch_template` in `.do-it/specs/_meta.json`. The default is **date-free**: `feat/{feature}-{slug}` → `feat/F3-asset-lifecycle`.

**To change it**, edit `.do-it/specs/_meta.json` and set `branch_template` to any pattern built from these tags (resolved by `scripts/branch-name.sh` and sanitized to a legal git ref):

| Tag | Renders to | From change-id `2026-05-29-F3-asset-lifecycle` |
|---|---|---|
| `{feature}` | feature tag | `F3` |
| `{num}` | feature number only | `3` |
| `{slug}` | kebab feature name | `asset-lifecycle` |
| `{change_id}` | full change folder name | `2026-05-29-F3-asset-lifecycle` |
| `{date}` | change date | `2026-05-29` |
| `{task}` | task id (when applicable) | `T8` |
| `{tnum}` | task number only | `8` |

Anything outside `{...}` is literal — so `/`, `-`, `_`, words, etc. are kept as you write them.

Recipes:

| `branch_template` | Produces |
|---|---|
| `feat/{feature}-{slug}` *(default)* | `feat/F3-asset-lifecycle` |
| `feat/{slug}` | `feat/asset-lifecycle` |
| `feature/{num}-{slug}` | `feature/3-asset-lifecycle` |
| `{feature}/{slug}` | `F3/asset-lifecycle` |
| `feat/{feature}-{task}-{slug}` | `feat/F3-T8-asset-lifecycle` |
| `feature/{change_id}` | `feature/2026-05-29-F3-asset-lifecycle` *(keeps the date)* |

Example `_meta.json`:

```json
{
  "project_name": "Fast Signature",
  "branch_per_change": true,
  "branch_template": "feat/{feature}-{slug}",
  "auto_merge": false
}
```

Notes:

- The branch is **one per feature**, so all of F3's tasks (T1…T9) share it. A `{task}` tag freezes at whichever task created the branch — task-level detail already lives in the commit messages (`feat: [F3/T8] …`).
- Turn branching off entirely with `"branch_per_change": false`.
- `branch_prefix` from ≤ 0.6.x still works as a fallback when `branch_template` is unset (renders `<branch_prefix>{change_id}`).

This is **enforced by a `PreToolUse` hook**, not just instructed: while a change is open, a feature `git commit` on the base branch is refused with a message telling you to create the branch first. Set `branch_per_change: false` to disable. (Note: this only applies from **v0.6.x** — older installed copies of `do-it` never branched, so update the plugin in projects where you don't see branches.)

## Status line

> **One-time setup required.** Claude Code does not let a plugin ship a top-level `statusLine` (only the `agent` and `subagentStatusLine` keys from a plugin's `settings.json` are honored), and it only runs a status-line command from **user** settings — a `statusLine` in a project's `.claude/settings.json` is ignored. So the status line will **not** appear on its own. Run **`/do-it:statusline`** once: it installs into `~/.claude/settings.json` (user scope, which is what works) and shows on your next message. `/do-it:do` also offers to set this up on first run. `/do-it:statusline remove` undoes it.

The plugin ships the status-line script (`statusline.sh`); the command above registers it. It renders up to three lines:

```
◆ my-app ▸ 2026-05-26-add-auth ▸ 3/8   🌿 main ±4
[Opus] ████░░░░░░ 42% · 🕐14:30 · ⏱1h30m · 💰$1.23 · 5h 63%
🔄 RALPH ● iter 3/20 ▰▱▱▱▱▱▱▱ · active · ⏳7m · auto:balanced
└ shown only while a loop is running (LOOP = /do-it:loop, RALPH = /do-it:ralph)
```

Line 1 is project / active change / done-total + git branch and dirty count. Line 2 is the model, a colour-coded context bar (green < 70%, yellow < 90%, red beyond), the wall clock, session duration, cost, and your 5-hour rate-limit usage. Outside a Do-it project, only lines 1–2 show, compactly.

**The Ralph line answers "is it actually running?"** A state file on disk doesn't prove Claude is still working, so the `●` dot is driven by the **transcript's modification time**, which updates while Claude generates and freezes the instant it stops:

- `● active` (green) — transcript touched < 45s ago: the loop is working right now.
- `● quiet 2m` (yellow) — 45s–3m: between steps or on a long single task.
- `● idle 6m — may be stopped` (red) — ≥ 3m: the loop has likely halted; check it.

`refreshInterval: 2` in the plugin's `settings.json` re-runs the status script every couple of seconds, so the dot keeps ageing (green → red) even when the session is idle — a stalled loop becomes visible on its own. The line also shows the iteration count and a progress bar against `max_iterations`, loop elapsed time, and the active `autonomy_level`.

## Quick start

**Greenfield (new project):**

```
/do-it:prd https://notion.so MyNotes      # generate the PRD
/do-it:grill                              # challenge it before any code
/do-it:design                             # persona-driven design system
/do-it:build                              # build the first change
/do-it:review                             # two-stage review
/do-it:iterate                            # apply fixes if REVISE
# … loop /do-it:build → /do-it:review → /do-it:iterate
```

**Brownfield (existing project, possibly using GSD or Superpowers):**

```
cd /path/to/existing/repo
/do-it:map                                # 4 parallel subagents produce .do-it/codebase/
                                         # auto-migrates from .planning/ (GSD) or docs/superpowers/
/do-it:prd                                # PRD against existing system
/do-it:design                             # if UI work is in scope
/do-it:build                              # ship the first change
```

**Hand off to autonomous mode:**

```
/do-it:loop 20                            # recommended. Native loop; scripts/loop-guard.sh decides
                                          # each iteration: keep going, complete, or stop with a reason.
                                          # Ceiling 20, no-progress breaker, blocked-state detection.
/do-it:loop stop                          # end the run

/do-it:ralph 20                           # legacy driver: writes .claude/do-it-ralph.local.md and the
                                          # Stop hook re-feeds the contract until COMPLETE, PAUSE, or 20.
/do-it:cancel-ralph                       # stop either driver
```

Watch `.do-it/progress.md` for the append-only iteration log and `.do-it/loop-memo.md` for what the loop is doing right now. Context accumulates across iterations; on very long runs, cancel, `/clear`, and re-run the loop — the memo restores position in one read.

## Designer-led workflow (UI-first, adapter pattern) — v0.3

If you're a designer who wants to **see the UI before the backend exists**, set `frontend_first: true` in your PRD's §1.0 metadata. Do-it then enforces a per-feature UI-first gate: backend code is blocked until the UI of that feature passes review.

**No throwaway prototypes.** Every component you build is the real, shipping component. The trick is the **adapter pattern**: data-fetching hooks point at a swappable source. Day one, the source is hardcoded fixtures. Day N, the source is the real API. The components above the hook never change.

```
src/
├── components/BoardGameList.tsx       # Real, ships. Imports from hooks/.
├── hooks/useBoardGames.ts             # The swap point — fixtures or api by env var.
└── data/
    ├── types.ts                       # The contract (from /do-it:design)
    ├── fixtures.ts                    # Hardcoded sample data (built first)
    └── api.ts                         # Real API client (built later)
```

The autonomous loop walks each feature through:

```
ui-types → ui-fixtures → ui-component → ui-wire
        ─── UI-first review gate (you click PASS) ───
data-schema → wire-api → wire-swap → archive change
```

`fixtures.ts` is moved (not deleted) to `src/test/fixtures/` after `wire-swap` — it stays useful for tests. Zero token waste, zero rewritten components.

See [`references/adapter-pattern.md`](./references/adapter-pattern.md) and [`references/layer-ordering.md`](./references/layer-ordering.md) for the full convention.

**Status at a glance:** any time you've stepped away, run `/do-it:status` for a read-only briefing — features done, current change, gate state, spec coverage, suggested next command.

---

## Migration from Ralph Loop, GSD, or Superpowers

`/do-it:map` detects and migrates:

- **GSD**: reads `.planning/codebase/*.md` if present, copies into `.do-it/codebase/`.
- **Superpowers**: reads `docs/superpowers/specs/` and `docs/superpowers/plans/`, converts specs to `.do-it/specs/<domain>/spec.md` and active plans to change folders.
- **Ralph Loop v0.1** (plan.json projects): converts each story into an OpenSpec change folder.

It always asks before overwriting and archives the prior layout to `.do-it/migration-backup/`.

## License

MIT. Built on the shoulders of Jesse Vincent, Matt Pocock, Geoffrey Huntley, snarktank, Fission AI, the gsd-build authors, owl-listener, and Andrej Karpathy.

# Do-it

> Spec-driven MVP builder for Claude Code.
> **PRD → Grill → Design → Build → Review → Iterate**, with autonomous loop, brownfield mapping, psychology-driven UX, and self-maintaining LLM Wiki docs.

A productivity plugin that takes you from "I have an idea" to "I have a deployed MVP" without losing the plot in the middle. Distilled from seven reference systems and welded into one disciplined workflow.

## What's distilled from where

| Source | What we took |
|---|---|
| [obra/superpowers](https://github.com/obra/superpowers) | TDD Iron Law, subagent-driven development, anti-rationalization gates, root-cause debugging |
| [mattpocock/skills](https://github.com/mattpocock/skills) | Adversarial grilling, vertical-slice decomposition |
| [snarktank/ralph](https://github.com/snarktank/ralph) | The Ralph loop mechanic (`claude --print` + `<promise>COMPLETE</promise>` stop token) |
| [Fission-AI/OpenSpec](https://github.com/Fission-AI/OpenSpec) | Spec-driven change proposals: `specs/` (source of truth) + `changes/<id>/` (proposals) + archival on completion. RFC 2119 keywords, GIVEN/WHEN/THEN scenarios |
| [gsd-build/get-shit-done](https://github.com/gsd-build/get-shit-done) | The `/do-it:map` brownfield mapper — 4 parallel subagents → 7 codebase files |
| [owl-listener/designer-skills](https://github.com/owl-listener/designer-skills) | Psychology-driven UX/UI: behavioral personas (Cooper), visual hierarchy, accessibility audit, Hicks's/Fitts's laws |
| [Karpathy's LLM Wiki](https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f) | `docs/` is LLM-owned; index + log + entity pages, ingested per build iteration |

## Commands

All commands are plugin-prefixed (`/do-it:*`) to avoid collisions.

```
/do-it:do        Entry point. Routes to the right step based on project state.
/do-it:prd       Generate or update the PRD (greenfield).
/do-it:map       Map an existing codebase (brownfield) — migrates GSD/Superpowers state if found.
/do-it:grill     Adversarial review of whatever's in front: PRD, change proposal, design spec.
/do-it:design    Generate persona-driven design system + data/contracts.ts. Runs once between PRD and Build.
/do-it:build     Build one task of the next open change. TDD; respects UI-first gate.
/do-it:review    Three-stage review (spec / quality / wiki lint). Writes the gate-passed marker on PASS.
/do-it:iterate   Apply review fixes under root-cause discipline.
/do-it:ralph     Hand off to the autonomous Ralph loop. Stops at gates and at completion.
/do-it:status    Read-only project dashboard. Features, current change, gates, spec coverage, next step.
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
├── PROMPT.md                        Ralph loop iteration contract (materialized by /do-it:ralph)
└── doit.sh                          Ralph loop runner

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

## Stop token

The Ralph loop terminates only when the model emits the literal string `<promise>COMPLETE</promise>`. Grep-checkable. Ungame-able. Lifted from snarktank/ralph.

## Status line

The plugin ships a status line that auto-installs. While you work, your Claude Code status bar shows:

```
[Do-it] my-app ▸ 2026-05-26-add-auth ▸ 3/8 ▸ [Sonnet 4.6] 14%
       └ project  └ active change       └ done/total
```

When you're not in a Do-it project, it falls through to a minimal `[Model] {cwd} {ctx%}`.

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
/do-it:ralph 20                           # materializes .do-it/doit.sh and .do-it/PROMPT.md
bash .do-it/doit.sh                      # runs up to 20 iterations, exits on COMPLETE
tail -f .do-it/progress.md               # watch progress in another terminal
```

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

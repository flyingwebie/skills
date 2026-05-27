# Do-it — full package manifest

> Auto-generated version dump of every component shipped with the `do-it` plugin.
> Regenerate by reading the `version:` field from each frontmatter and the `version` from `.claude-plugin/plugin.json`.

## Plugin

| Field       | Value                                                                                       |
| ----------- | ------------------------------------------------------------------------------------------- |
| name        | `do-it`                                                                                     |
| version     | **0.3.2**                                                                                   |
| author      | Flying Web Solutions ([flyingweb.ie](https://www.flyingweb.ie))                             |
| keywords    | prd, spec-driven, openspec, mvp, tdd, ralph, loop, autonomous, agentic, ux, ui-first, adapter-pattern, design-system, llm-wiki, brownfield, migration, react-native, expo, worktrees |
| files       | 52                                                                                          |
| total lines | ~5,650                                                                                       |

## What's new in v0.3.2 — Flat command namespace

- **Commands moved from `commands/doit/` up to `commands/`.** Claude Code already prefixes commands with the plugin name (`do-it`), so the extra `doit/` subdirectory was producing `/do-it:doit:prd` instead of `/do-it:prd`. Now commands invoke as expected.
- **All docs updated.** 182 `/doit:` references rewritten to `/do-it:` across 32 files (commands, skills, references, README, VERSIONS).
- **No behavior change.** Same commands, same skills, same loop discipline — just the right slash-command path.

## What's new in v0.3.1 — Worktrees + expanded `_meta.json`

- **`worktrees` skill (NEW).** Opt-in via `use_worktrees: true` in `_meta.json`. Each open change runs in `.worktrees/<change-id>/`. Lets the autonomous Ralph loop work without disturbing your main checkout; supports parallel feature development.
- **Expanded `_meta.json` schema.** 19 fields covering identity, designer-led mode, tooling commands, git workflow, loop behavior, and adapter-pattern paths. Build-loop reads explicit values instead of re-inferring every iteration — saves tokens, eliminates wrong guesses.
- **New canonical reference: `references/meta-schema.md`.** Field-by-field documentation with defaults, validators, per-platform variants, and anti-patterns.
- **PRD template updated.** §1.0 metadata block now mirrors the full schema; prompts users to fill in package_manager, test_runner, typecheck/lint/test/dev/build commands.
- **Build-loop + PROMPT.md updated.** Both now reference `meta-schema.md` and explicitly tell the loop to *read every field once, don't re-infer*.

## What's new in v0.3.0 — Designer-led UI-first

- **Adapter-pattern UI-first workflow.** Real UI from day one. Hooks route to a swappable data source (fixtures → api). Zero throwaway code.
- **Layer-aware build-loop.** Tasks tagged `ui-types | ui-fixtures | ui-component | ui-wire | data-schema | wire-api | wire-swap | logic`. Build-loop and Ralph loop walk them in order.
- **Per-feature UI-first review gate.** Backend layers blocked until `/do-it:review` returns PASS on the change's UI tasks. Gate marker `<!-- gate-passed -->` written only by `/do-it:review`.
- **`/do-it:status` command.** Read-only project dashboard. Sub-views: full / next / changes / specs / gates.
- **`frontend_first: true`** + **`platforms: [...]`** in `_meta.json` schema.
- **`data/contracts.ts`** emitted by `/do-it:design` — the typed contract shared by fixtures + api + UI.
- **PRD §7 features get a `Layers:` hint column.**
- **Bootstrap step in `/do-it:build`** — creates one change folder per Must Have / Should Have feature.

## Status line

| Component        | Path                                  | Purpose                                                                |
| ---------------- | ------------------------------------- | ---------------------------------------------------------------------- |
| Status script    | `statusline.sh`                       | Reads `.do-it/specs/_meta.json` + `changes/`; renders live progress     |
| Plugin settings  | `.claude-plugin/settings.json`        | Registers `statusLine` so it auto-installs                              |

## Commands (under `commands/doit/`)

Each invokable as `/do-it:<name>`.

| Command         | Description                                                                              |
| --------------- | ---------------------------------------------------------------------------------------- |
| `/do-it:do`      | Entry point. Detects project state and routes.                                            |
| `/do-it:prd`     | Generate a PRD (interactive).                                                             |
| `/do-it:map`     | Brownfield codebase mapper. Migrates GSD/Superpowers/Ralph v0.1 state.                    |
| `/do-it:grill`   | Adversarially challenge a PRD, change proposal, or design.                                |
| `/do-it:design`  | Persona-driven design system + `data/contracts.ts`.                                       |
| `/do-it:build`   | Build one task from the next open change. Respects the UI-first gate.                     |
| `/do-it:review`  | Three-stage review. Writes `<!-- gate-passed -->` on PASS.                                |
| `/do-it:iterate` | Apply review fixes under root-cause discipline.                                           |
| `/do-it:ralph`   | Autonomous Ralph loop. Stops at gates and at completion.                                  |
| `/do-it:status`  | Read-only dashboard. Sub-views: `next`, `changes`, `specs`, `gates`.                      |

## Skills (under `skills/`)

| Skill              | Version | Path                              | Purpose                                                                                  |
| ------------------ | ------- | --------------------------------- | ---------------------------------------------------------------------------------------- |
| `prd-generator`    | 0.2.0   | `skills/prd-generator/SKILL.md`   | Produces `.do-it/specs/prd.md` with OpenSpec metadata.                                    |
| `grill`            | 0.2.0   | `skills/grill/SKILL.md`           | Generalized adversarial review.                                                            |
| `map-codebase`     | 0.1.0   | `skills/map-codebase/SKILL.md`    | 4-agent parallel mapper.                                                                   |
| `design`           | 0.2.0   | `skills/design/SKILL.md`          | Design system + `data/contracts.ts`.                                                       |
| `build-loop`       | 0.3.0   | `skills/build-loop/SKILL.md`      | Layer-aware ordering + UI-first gate + bootstrap + reads full `_meta.json`.                |
| `review-work`      | 0.3.0   | `skills/review-work/SKILL.md`     | Three-stage review + writes `<!-- gate-passed -->`.                                        |
| `iterate-fix`      | 0.1.0   | `skills/iterate-fix/SKILL.md`     | Root-cause fix discipline.                                                                 |
| `loop-runner`      | 0.1.0   | `skills/loop-runner/SKILL.md`     | Sets up `doit.sh` + `PROMPT.md`.                                                            |
| `llm-wiki`         | 0.1.0   | `skills/llm-wiki/SKILL.md`        | Maintains `docs/`. Three ops: Ingest / Query / Lint.                                       |
| `status`           | 0.1.0   | `skills/status/SKILL.md`          | Read-only project dashboard.                                                               |
| `worktrees`        | **0.1.0** | `skills/worktrees/SKILL.md`     | **NEW v0.3.1** — opt-in worktree isolation per change. Borrowed from obra/superpowers.    |

## Skill reference files (loaded on demand)

| Skill         | Reference files                                                                                                          |
| ------------- | ------------------------------------------------------------------------------------------------------------------------ |
| design        | `persona.md`, `visual-hierarchy.md`, `color-system.md`, `typography-scale.md`, `spacing-system.md`, `accessibility-audit.md`, `hicks-law.md`, `fitts-law.md` |
| llm-wiki      | `index-format.md`, `log-format.md`, `page-types.md`                                                                       |
| prd-generator | `prd-template.md` (v0.3.1: expanded metadata block matches meta-schema.md)                                                |

## Plugin-level references & templates

| Path                                                  | Purpose                                                                              |
| ----------------------------------------------------- | ------------------------------------------------------------------------------------ |
| `references/do-it-philosophy.md`                      | The four mantras + Iron Law + stop signal.                                            |
| `references/openspec-model.md`                        | Two-area model. Delta semantics.                                                       |
| `references/adapter-pattern.md`                       | UI-first via swappable hooks.                                                          |
| `references/layer-ordering.md`                        | Layer tags + UI-first gate.                                                            |
| `references/meta-schema.md`                           | **NEW v0.3.1** — canonical `_meta.json` schema, defaults, validators, per-platform overrides. |
| `references/specs-template/spec-example.md`           | Canonical `specs/<domain>/spec.md` shape.                                              |
| `references/specs-template/change-example.md`         | Canonical change folder shape.                                                         |
| `references/docs-template/index.md`                   | Seed `docs/index.md`.                                                                  |
| `references/docs-template/log.md`                     | Seed `docs/log.md`.                                                                    |
| `references/docs-template/overview.md`                | Seed `docs/overview.md`.                                                               |
| `references/docs-template/entities/README.md`         | Placeholder for entity pages.                                                          |
| `references/docs-template/concepts/README.md`         | Placeholder for concept pages.                                                         |

## Loop runner scripts

| File         | Purpose                                                                                                       |
| ------------ | ------------------------------------------------------------------------------------------------------------- |
| `doit.sh`    | The Ralph loop runner. Stops on `<promise>COMPLETE</promise>` or at MAX_ITERATIONS.                            |
| `PROMPT.md`  | Iteration contract — reads `_meta.json` schema fully, layer-aware, gate-aware, worktree-aware.                  |

## Source distillations

| Source                                                                                          | What was taken                                                                                            |
| ----------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------- |
| [obra/superpowers](https://github.com/obra/superpowers)                                         | TDD Iron Law, subagent-driven development, anti-rationalization, root-cause debugging, **worktree skill (v0.3.1)** |
| [mattpocock/skills](https://github.com/mattpocock/skills)                                       | Adversarial grilling, vertical-slice decomposition                                                         |
| [snarktank/ralph](https://github.com/snarktank/ralph)                                           | Ralph loop mechanic (`claude --print` + stop token)                                                        |
| [Fission-AI/OpenSpec](https://github.com/Fission-AI/OpenSpec)                                   | `specs/` + `changes/` model, RFC 2119 keywords, GIVEN/WHEN/THEN scenarios                                  |
| [gsd-build/get-shit-done](https://github.com/gsd-build/get-shit-done)                           | `/do-it:map` 4-parallel-subagent codebase mapper                                                            |
| [owl-listener/designer-skills](https://github.com/owl-listener/designer-skills)                 | Behavioral personas (Cooper), visual hierarchy, accessibility audit, Hicks's & Fitts's laws                |
| [Karpathy's LLM Wiki](https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f)        | `docs/` is LLM-owned                                                                                       |

## The two stop signals

```
<promise>COMPLETE</promise>          Emitted when every spec is satisfied + no open changes.
<!-- gate-passed: YYYY-MM-DD -->     Written only by /do-it:review on PASS of a UI-first gate.
```

## Verification command

```bash
cd do-it/
find . -type f \( -name '*.md' -o -name '*.json' -o -name '*.sh' \) | wc -l
find . -type f \( -name '*.md' -o -name '*.json' -o -name '*.sh' \) -exec wc -l {} + | tail -1
bash -n skills/loop-runner/scripts/doit.sh && echo "doit.sh syntax OK"
bash -n statusline.sh && echo "statusline.sh syntax OK"
python3 -c "import json; json.load(open('.claude-plugin/plugin.json'))" && echo "plugin.json valid"
python3 -c "import json; json.load(open('.claude-plugin/settings.json'))" && echo "settings.json valid"
```

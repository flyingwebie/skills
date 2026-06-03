# Do-it — full package manifest

> Auto-generated version dump of every component shipped with the `do-it` plugin.
> Regenerate by reading the `version:` field from each frontmatter and the `version` from `.claude-plugin/plugin.json`.

## Plugin

| Field       | Value                                                                                       |
| ----------- | ------------------------------------------------------------------------------------------- |
| name        | `do-it`                                                                                     |
| version     | **0.8.0**                                                                                   |
| author      | Flying Web Solutions ([flyingweb.ie](https://www.flyingweb.ie))                             |
| keywords    | prd, spec-driven, openspec, mvp, tdd, ralph, loop, autonomous, agentic, ux, ui-first, adapter-pattern, design-system, llm-wiki, brownfield, migration, react-native, expo, worktrees |
| files       | 54                                                                                          |
| total lines | ~5,700                                                                                       |

## What's new in v0.8.0 — the loop keeps building (no stop after one task)

- **Root cause of "Ralph stops after iteration 1":** the contract told the model to build **one** task, end the turn, and rely on the Stop hook to re-feed — so every step depended on that hook firing, and when the hook deleted the state file on a transient error the loop silently died.
- **Fix 1 — build continuously.** The contract now builds **task after task within the same turn** (each in a fresh subagent for lean context); advancing between tasks is the model's job, not the hook's. It ends a turn only for a real stop: completion, a `PAUSE` handoff, a checkpoint, a manual-mode gate, or optional context hygiene after several tasks. Bootstrap now continues into building instead of ending; a per-task REJECT routes to `/do-it:grill` instead of quietly ending.
- **Fix 2 — the Stop hook fails safe.** On a transient transcript/parse hiccup it **keeps** the state file and pauses (resume with `/do-it:ralph`) instead of deleting it and killing the loop. It still deletes only on a genuine end (COMPLETE / PAUSE / max-iterations / unrecoverable corruption). The hook is now a backstop, not the engine.
- Synced: contract (§ intro, §2, §6, §7, hard rules, success), stop-hook, loop-runner skill, README.

## What's new in v0.7.0 — configurable, date-free branch names

- **`branch_template` replaces `branch_prefix`.** Branch names are now a pattern with tags: `{feature}` (F3), `{num}` (3), `{slug}` (asset-lifecycle), `{change_id}`, `{date}`, `{task}` (T8), `{tnum}`. Default is **date-free**: `feat/{feature}-{slug}` → `feat/F3-asset-lifecycle` (was `feature/2026-05-29-F3-asset-lifecycle`).
- **One shared resolver:** `scripts/branch-name.sh <change-id>` renders the template and sanitizes to a legal git ref. The contract, build-loop, and the PreToolUse guard all call it, so the name they create and the name the guard suggests can never drift.
- **Back-compat:** projects that still have `branch_prefix` (≤ 0.6.x) keep working — the name falls back to `<branch_prefix><change_id>`.
- Synced: contract §3b, build-loop Step 3.5, branch guard suggestion, meta-schema, README.

## What's new in v0.6.1 — branch guard (enforced, not just instructed)

- **New `PreToolUse` hook `hooks/pre-commit-branch-guard.sh`.** Per-change branching in v0.6.0 was a prose instruction the model could skip. This guard makes it deterministic: while a Do-it project has an open change and `branch_per_change` isn't `false`, a feature `git commit` on the base branch is **denied** with a message telling the model to create `feature/<change-id>` first. Tightly scoped and fail-open: it allows non-commits, amends, commits already on a feature branch, the setup phase (no open change yet), non-git/non-Do-it dirs, and anything uncertain.
- **Note on older projects:** per-change branching did not exist before v0.6.0, so projects running an older installed `do-it` never created branches — update the plugin to get this behavior.

## What's new in v0.6.0 — one branch per change

- **`/do-it:build` and `/do-it:ralph` now create a branch per change.** Before a change's first task, the loop creates `feature/<change-id>` (configurable prefix) **off the current HEAD** and commits all of that change's tasks on it. Features **stack** — starting F1 branches off F0's branch. Resuming a change checks out its existing branch.
- **Branches are left for you.** On archive the loop does **not** merge — it reports "Branch `feature/<id>` ready — merge or open a PR when you like." Set `auto_merge: true` to merge into the base on archive instead.
- **New `_meta.json` fields:** `branch_per_change` (default `true`), `branch_prefix` (default `feature/`), `auto_merge` (default `false`). `branch_name` is now documented as the **base** the loop starts on.
- **Worktrees aligned:** worktree mode uses the same `feature/<change-id>` branch name and also leaves the branch unless `auto_merge` is set (no more automatic merge into `production_branch`).
- Synced across contract, build-loop, build/ralph commands, worktrees skill, meta-schema, README.

## What's new in v0.5.0 — auto-review, grill-only stops, settings asked at launch

- **Ralph reviews for you.** New `_meta.json.review_mode`. In `auto` (default), the loop runs the `review-work` discipline itself at each UI-first gate (the same internal spec/quality/wiki check as `/do-it:review`), auto-runs `iterate-fix` on a REVISE verdict, writes the gate-passed marker on PASS, and continues — it only stops on a REJECT, escalating to `/do-it:grill`. `manual` keeps the old pause-for-you behavior. The gate-passed marker is still only written by a real `review-work` PASS.
- **The human checkpoint is `/do-it:grill`.** Stops are reframed: the loop runs unattended through build → review → iterate and only hands back for grilling, completion, or `max_iterations`.
- **`safety_stops` (default `true`).** Destructive/irreversible actions (data-loss migrations, history rewrites, secrets/payments/external side effects, spec contradictions) still pause even in `auto`. Set `false` to stop only for grill/complete/max. `autonomy_level` now governs how *ambiguity* routes to grill.
- **Settings asked once, saved to `_meta.json`.** `/do-it:ralph` resolves `review_mode` and `safety_stops` by reading `_meta.json`; if a value is absent it asks you (`AskUserQuestion`) and persists the choice, creating the file if needed. Never asked twice.
- Docs synced: README, meta-schema, loop-runner, PROMPT contract, stop-hook pause message.

## What's new in v0.4.3 — status line defaults to user scope + offered by `/do-it:do`

- **`/do-it:statusline` now installs to user scope (`~/.claude/settings.json`) by default.** Claude Code only runs a status-line command from user settings; a `statusLine` in a project's `.claude/settings.json` is ignored — so the old project-scope default never showed. `--project` remains as a (not-recommended) opt-in.
- **`/do-it:do` offers to install the status line on first run.** It checks whether `statusline.sh` is already wired into your settings; if not, it asks once (decline = no nagging).
- README status-line note corrected to state user scope is what works.

## What's new in v0.4.2 — `/do-it:statusline` installer

- **The status line is no longer claimed to auto-install — because it can't.** Claude Code only honors the `agent` and `subagentStatusLine` keys from a plugin's `settings.json`; a top-level `statusLine` shipped by a plugin is silently ignored (no error, no bar). v0.4.1 docs were wrong about this.
- **New command `/do-it:statusline`** registers `statusline.sh` into your own settings: `install` (default, project `.claude/settings.json`), `--user` (`~/.claude/settings.json`), `remove`, and `status`. Idempotent `jq` merge that preserves all other keys. Writes the script's absolute installed path; re-run after a plugin update if the path changes.
- README status-line section rewritten to state the one-time setup step.

## What's new in v0.4.1 — Live status line with Ralph-loop liveness

- **Status line rebuilt** (`statusline.sh`). Up to three lines: identity (project ▸ change ▸ done/total + git branch/dirty), vitals (model, colour-coded context bar, wall clock, session duration, cost, 5-hour rate-limit usage), and — while a loop is active — a dedicated **Ralph** line.
- **Liveness signal.** The Ralph line's `●` dot is driven by the **transcript file's mtime**, not the state file's presence — so it actually reflects whether Claude is generating: green `active` (< 45s), yellow `quiet` (< 3m), red `idle — may be stopped` (≥ 3m). Directly answers "the loop says active, but is it really running?"
- **`refreshInterval: 2`** added to `settings.json` so the dot keeps ageing during idle periods; a stalled loop turns red on its own.
- Shows iteration `N/MAX` with a progress bar (or `∞` when unbounded), loop elapsed time, and the active `autonomy_level`.
- Robust `stat` handling (GNU/BSD), non-whitespace cache delimiter (fixes empty-field collapse), and expensive git/change-count work cached 3s per session while clock and liveness stay live.

## What's new in v0.4.0 — In-session Ralph loop (Stop-hook driven)

- **The Ralph loop now runs entirely inside Claude Code.** The external runner (`skills/loop-runner/scripts/doit.sh` + `claude --print` in a bash `for`-loop) is **removed**. In its place, the plugin ships a **Stop hook** that intercepts the session's exit and re-feeds the iteration contract until completion. No second terminal, no `--dangerously-skip-permissions`, no separate process. Adapted from anthropics/claude-code's `ralph-wiggum` plugin over snarktank/ralph's prompt-as-program discipline.
- **New: `hooks/hooks.json` + `hooks/stop-hook.sh`.** The hook activates only while `.claude/do-it-ralph.local.md` exists (materialized by `/do-it:ralph`). It parses the state file's frontmatter, enforces `max_iterations`, matches the stop tokens, and either blocks the stop (re-feeding the contract) or removes the state file and lets the session exit.
- **Two clean exits instead of one.** `<promise>COMPLETE</promise>` (every spec satisfied) and the new `<promise>PAUSE</promise>` (a UI-first gate / checkpoint was reached). The old external loop could only stop on `COMPLETE` — it had no way to halt at a gate for human review. Now the loop pauses cleanly so you can run `/do-it:review`, then `/do-it:ralph` to resume.
- **New command: `/do-it:cancel-ralph`.** Manual off-switch — removes the state file so the next stop exits normally.
- **Subagent-per-task build.** In the loop, each build task is dispatched to a fresh `Task` subagent that does the work and returns a summary — the loop thread's context stays lean across many iterations (the in-session answer to "fresh context per task"). The hook cannot `/clear`, so this is how context growth is bounded.
- **Decision checkpoints + `autonomy_level`.** The loop now pauses (`<promise>PAUSE</promise>`) and hands control back before consequential calls — destructive/irreversible actions always, ambiguity tuned by a new `_meta.json.autonomy_level` field (`cautious` / `balanced` (default) / `autonomous`). It writes a `### Decision needed` block to `progress.md`, asks, and resumes on `/do-it:ralph`.
- **`/do-it:ralph` rewritten.** Preflights, substitutes the contract, writes `.claude/do-it-ralph.local.md`, then begins iteration 1 in-session. State file replaces `.do-it/PROMPT.md` + `.do-it/doit.sh`.
- **`loop-runner` skill + `scripts/PROMPT.md` rewritten** for the in-session mechanism (the hook is the loop; disk is the source of truth across iterations; gate-exit emits `PAUSE`).
- **Docs updated** across README, VERSIONS, `references/meta-schema.md`, and `skills/build-loop/SKILL.md`.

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
| `/do-it:ralph`   | **v0.4.0** — start the in-session autonomous Ralph loop (Stop-hook driven). Stops at gates and at completion. |
| `/do-it:cancel-ralph` | **NEW v0.4.0** — cancel the active in-session loop (removes the state file).                          |
| `/do-it:statusline` | **NEW v0.4.2** — install/remove the live status line into your settings.json (plugins can't ship a top-level statusLine). |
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
| `loop-runner`      | **0.2.0** | `skills/loop-runner/SKILL.md`   | **v0.4.0** — sets up the in-session Stop-hook loop: writes `.claude/do-it-ralph.local.md` from `scripts/PROMPT.md`. |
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

## In-session loop (hook + contract)

| File                        | Purpose                                                                                                       |
| --------------------------- | ------------------------------------------------------------------------------------------------------------- |
| `hooks/hooks.json`          | **NEW v0.4.0** — registers the `Stop` hook.                                                                    |
| `hooks/stop-hook.sh`        | **NEW v0.4.0** — the loop. Reads `.claude/do-it-ralph.local.md`; enforces `max_iterations`; matches `COMPLETE`/`PAUSE`; blocks the stop and re-feeds the contract otherwise. Adapted from ralph-wiggum. |
| `skills/loop-runner/scripts/PROMPT.md` | Iteration contract — reads `_meta.json` schema fully, layer-aware, gate-aware, worktree-aware. Materialized into the state-file body. |

## Source distillations

| Source                                                                                          | What was taken                                                                                            |
| ----------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------- |
| [obra/superpowers](https://github.com/obra/superpowers)                                         | TDD Iron Law, subagent-driven development, anti-rationalization, root-cause debugging, **worktree skill (v0.3.1)** |
| [mattpocock/skills](https://github.com/mattpocock/skills)                                       | Adversarial grilling, vertical-slice decomposition                                                         |
| [anthropics/claude-code · ralph-wiggum](https://github.com/anthropics/claude-code/tree/main/plugins/ralph-wiggum) | **In-session** Ralph loop: Stop hook blocks exit and re-feeds the prompt (v0.4.0)                |
| [snarktank/ralph](https://github.com/snarktank/ralph)                                           | Prompt-as-program discipline + `<promise>…</promise>` stop token                                           |
| [Fission-AI/OpenSpec](https://github.com/Fission-AI/OpenSpec)                                   | `specs/` + `changes/` model, RFC 2119 keywords, GIVEN/WHEN/THEN scenarios                                  |
| [gsd-build/get-shit-done](https://github.com/gsd-build/get-shit-done)                           | `/do-it:map` 4-parallel-subagent codebase mapper                                                            |
| [owl-listener/designer-skills](https://github.com/owl-listener/designer-skills)                 | Behavioral personas (Cooper), visual hierarchy, accessibility audit, Hicks's & Fitts's laws                |
| [Karpathy's LLM Wiki](https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f)        | `docs/` is LLM-owned                                                                                       |

## Loop stop signals

```
<promise>COMPLETE</promise>          Loop exit: every spec satisfied + no open changes.
<promise>PAUSE</promise>             Loop exit: a UI-first gate/checkpoint reached — run /do-it:review, then resume.
<!-- gate-passed: YYYY-MM-DD -->     Written only by /do-it:review on PASS of a UI-first gate (not a loop token).
```

## Verification command

```bash
cd do-it/
find . -type f \( -name '*.md' -o -name '*.json' -o -name '*.sh' \) | wc -l
find . -type f \( -name '*.md' -o -name '*.json' -o -name '*.sh' \) -exec wc -l {} + | tail -1
bash -n hooks/stop-hook.sh && echo "stop-hook.sh syntax OK"
bash -n statusline.sh && echo "statusline.sh syntax OK"
python3 -c "import json; json.load(open('hooks/hooks.json'))" && echo "hooks.json valid"
python3 -c "import json; json.load(open('.claude-plugin/plugin.json'))" && echo "plugin.json valid"
python3 -c "import json; json.load(open('.claude-plugin/settings.json'))" && echo "settings.json valid"
```

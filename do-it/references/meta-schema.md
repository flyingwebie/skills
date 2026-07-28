# `_meta.json` Schema — the project contract

`.do-it/specs/_meta.json` is the single source of truth for **everything Do-it needs to know about your project that isn't in the PRD or the code**. Every skill reads it. The build-loop derives shell commands from it.

If a field is missing, Do-it falls back to detection — but detection wastes tokens and occasionally gets it wrong. **Fill in everything you know.**

## Canonical schema (v0.4.0)

```yaml
# ───────────────── identity ─────────────────
project_type:    software            # software | generic
project_name:    my-app
branch_name:     feature/v1          # software: the working branch for the loop
loop_mode:       interactive         # interactive | autonomous (informational only)

# ──────────── designer-led mode ─────────────
frontend_first:  true                # true → UI-first review gate per feature
platforms:                           # what /do-it:build targets
  - web
  - rn-expo
gate_strictness: per-feature         # strict | per-feature | soft
                                     #   strict       → zero backend code until ALL UI screens approved
                                     #   per-feature  → each feature's UI before its backend (recommended)
                                     #   soft         → UI prioritized but backend can interleave if it blocks

# ───────────────── tooling ──────────────────
package_manager: pnpm                # npm | pnpm | yarn | bun | uv | poetry | cargo | go
test_runner:     vitest              # vitest | jest | playwright | pytest | go-test | swift-test | gradle-test
typecheck_cmd:   "pnpm typecheck"    # explicit shell command — saves the loop guesswork
lint_cmd:        "pnpm lint"
test_cmd:        "pnpm test --run"
dev_cmd:         "pnpm dev"          # used by /do-it:status to suggest how to view UI
build_cmd:       "pnpm build"        # production build verification at archive time

# ───────────── git workflow ─────────────────
commit_convention: conventional       # conventional | gitmoji | freeform
production_branch: main               # for PR/MR targets
branch_per_change: true               # true → one branch per change (Fx), created off current HEAD before its first task
branch_template:   "feat/{feature}-{slug}"  # branch name pattern — tags: {feature} {num} {slug} {change_id} {date} {task} {tnum}. Date-free by default → feat/F3-asset-lifecycle
auto_merge:        false              # false → leave each feature branch for you to merge/PR; true → merge into base on archive
use_worktrees:     false              # true → each open change runs in .worktrees/<change-id>/ on its feature branch

# ─────────── cadence (v0.10 — MVP speed) ────
review_cadence:  per-feature          # per-feature (default) | per-task | off
wiki_cadence:    per-feature          # per-feature (default) | per-task | off
ui_verify:       auto                 # auto | argent | playwright | manual | none
security_scan:   true                 # deterministic diff scan on every task

# ─────────── loop behavior ──────────────────
max_iterations_default:  20           # default for /do-it:ralph if no arg
no_progress_limit:       3            # stop-hook circuit breaker: stop after N iterations with no repo change (0 disables)
tasks_per_turn:          5            # loop contract: optional context-hygiene turn end after N tasks (never after 1)
subagent_concurrency:    4            # parallelism for map-codebase, multi-stage review
autonomy_level:          balanced     # cautious | balanced | autonomous — how the loop treats ambiguity
review_mode:             auto         # auto | manual — at the UI-first gate, run /do-it:review itself, or pause for you
safety_stops:            true         # true | false — pause before destructive/irreversible actions (data-loss, history rewrite, secrets/payments)

# ─────────── adapter pattern paths ──────────
data_source_env:    VITE_DATA_SOURCE  # name of the env var the hook reads
mock_data_dir:      src/data          # where fixtures.ts lives
test_fixtures_dir:  src/test/fixtures # where fixtures.ts moves on wire-swap
hooks_dir:          src/hooks         # the swap point — components import only from here
```

## Field-by-field

### Identity

| Field           | Type     | Required | What reads it                                                                       |
| --------------- | -------- | -------- | ----------------------------------------------------------------------------------- |
| `project_type`  | enum     | yes      | Every skill — branches `software` (TDD) vs `generic` (acceptance-driven)             |
| `project_name`  | string   | yes      | statusline, /do-it:status, commit messages                                            |
| `branch_name`   | string   | software | the **base** branch the loop starts on. With `branch_per_change: true`, each change gets its own `feature/<change-id>` branched off the current HEAD; with it `false`, all work goes on `branch_name` directly. |
| `loop_mode`     | enum     | no       | Informational; doesn't affect behavior                                               |

### Designer-led mode

| Field            | Type    | Default     | What reads it                                                                       |
| ---------------- | ------- | ----------- | ----------------------------------------------------------------------------------- |
| `frontend_first` | bool    | `false`     | build-loop, PROMPT.md, review-work — enables the UI-first review gate                |
| `platforms`      | array   | `[]`        | build-loop (scaffolding choice), design (contracts.ts language)                       |
| `gate_strictness`| enum    | `per-feature` | build-loop — see decision table below                                              |

**`gate_strictness` decision table:**

| Strictness    | Build-loop behavior                                                                                                                                              |
| ------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `strict`      | NO `data-*` / `wire-*` / `logic` task in ANY change starts until EVERY change's UI tasks are gate-passed. Useful for projects where UX is the primary risk.       |
| `per-feature` | (recommended) Each change's UI tasks must be gate-passed before its own backend tasks. Different changes can be at different stages.                              |
| `soft`        | UI tasks scheduled with higher priority but backend can interleave if a change declares a `depends_on` that names a backend prereq from another change.           |

### Tooling

| Field            | Type   | Default        | What reads it                                                       |
| ---------------- | ------ | -------------- | ------------------------------------------------------------------- |
| `package_manager`| enum   | auto-detected  | build-loop — picks `npm i` vs `pnpm add` vs `uv pip install` etc.    |
| `test_runner`    | enum   | auto-detected  | build-loop — knows test file pattern + run command                   |
| `typecheck_cmd`  | string | inferred       | build-loop runs after every code change; failure blocks task         |
| `lint_cmd`       | string | inferred       | build-loop runs after every code change; new warnings blocks task    |
| `test_cmd`       | string | inferred       | build-loop runs after every code change; failures block task         |
| `dev_cmd`        | string | inferred       | /do-it:status suggests this to the designer for visual review         |
| `build_cmd`      | string | inferred       | build-loop runs at change-archive time to verify production build    |

**Why explicit > inferred:** inference re-reads `package.json`/`pyproject.toml` every iteration. Setting these saves tokens.

### Git workflow

| Field               | Type   | Default        | What reads it                                                       |
| ------------------- | ------ | -------------- | ------------------------------------------------------------------- |
| `commit_convention` | enum   | `conventional` | build-loop — commit message format                                   |
| `production_branch` | string | `main`         | When PRs are opened, this is the target                              |
| `branch_per_change` | bool   | `true`         | build-loop / loop contract — when `true`, before a change's first task the loop creates the change's branch **off the current HEAD** and commits all that change's tasks on it. Features stack (F1 branches off F0). `false` keeps the old single-`branch_name` behavior. |
| `branch_template`   | string | `feat/{feature}-{slug}` | build-loop / guard — branch name pattern, resolved by `scripts/branch-name.sh`. Tags: `{feature}` (F3), `{num}` (3), `{slug}` (asset-lifecycle), `{change_id}` (full dated folder), `{date}` (2026-05-29), `{task}` (T8), `{tnum}` (8). Default is **date-free**: `feat/{feature}-{slug}` → `feat/F3-asset-lifecycle`. Names are sanitized to a legal git ref. **Back-compat:** if `branch_template` is unset but `branch_prefix` is set (≤ 0.6.x), the name is `<branch_prefix><change_id>`. |
| `auto_merge`        | bool   | `false`        | build-loop — on change archive, `false` leaves the feature branch for you to merge/PR; `true` merges it into the base branch automatically. |
| `use_worktrees`     | bool   | `false`        | build-loop — see worktrees skill; the worktree uses the same per-change branch name |

**`commit_convention` → message format:**

| Convention     | Example                                                              |
| -------------- | -------------------------------------------------------------------- |
| `conventional` | `feat: [F2/T3] Build BoardGameList component`                         |
| `gitmoji`      | `:sparkles: [F2/T3] Build BoardGameList component`                    |
| `freeform`     | `[F2/T3] Build BoardGameList component`                               |

**`use_worktrees: true`**: when enabled, each open change runs in its own git worktree at `.worktrees/<change-id>/`. See `${CLAUDE_PLUGIN_ROOT}/skills/worktrees/SKILL.md`. Useful for parallel autonomous runs and for keeping your main checkout undisturbed during long Ralph sessions.

### Cadence — how often review and docs run (v0.10)

These four keys are the MVP-speed dials. **The defaults are the fast path**: review and docs run **once per feature**, not once per task. A change with 8 tasks costs 8 build subagents + 2 review subagents + 1 wiki subagent + 1 retrospect, instead of the pre-0.10 32 review dispatches + 8 inline wiki passes.

| Field            | Type | Default       | What reads it |
| ---------------- | ---- | ------------- | ------------- |
| `review_cadence` | enum | `per-feature` | build-loop, review-work, loop contract. `per-feature`: LLM review runs **once**, over the whole change, right before archive. `per-task`: the pre-0.10 behavior — three review subagents after every task. `off`: no LLM review at all; mechanical gates only (`/do-it:review` still works manually). |
| `wiki_cadence`   | enum | `per-feature` | llm-wiki, build-loop. `per-feature`: one merged wiki pass (ingest + consolidate + lint-and-fix) at archive. `per-task`: a wiki pass after every task. `off`: no `docs/` writes during the loop; run `/do-it:review --wiki` or a manual pass when you want them. |
| `ui_verify`      | enum | `auto`        | build-loop Step 4 / `references/ui-verification.md`. Which driver proves the UI renders at the UI-first gate: `auto` resolves from `platforms` (mobile → argent, web → playwright) and **asks once** when it is ambiguous, persisting the answer here. `manual` pauses for your eyes. `none` passes the gate on the mechanical self-check alone. |
| `security_scan`  | bool | `true`        | build-task brief, review-quality brief. Runs `scripts/security-check.sh` on every task's diff (blocking on committed credentials, warning on dangerous sinks) and again over the whole feature diff at review time. |

**What is NOT cadence-controlled** — these run every task regardless, because they are mechanical and cost no tokens:

- the Iron Law (failing test first),
- `test_cmd` / `typecheck_cmd` / `lint_cmd` green before the box is checked,
- `security-check.sh` blocking findings,
- one commit per task.

Turning cadence down changes **when judgment is applied**, never whether the code is tested.

**Trade-off, stated plainly:** at `per-feature`, a design mistake in task 2 is caught at task 8 instead of task 3. That is the deal you are making for speed. If a feature is unusually risky (auth, payments, migrations), set `review_cadence: per-task` for that project, or run `/do-it:review <change-id>/<task-id>` manually at the risky task — the command always works, whatever the cadence.

### Loop behavior

| Field                    | Type   | Default | What reads it                                                       |
| ------------------------ | ------ | ------- | ------------------------------------------------------------------- |
| `max_iterations_default` | number | `20`    | /do-it:ralph — when invoked without an explicit max                   |
| `no_progress_limit`      | number | `3`     | `stop-hook.sh` circuit breaker — consecutive iterations with an unchanged repo-state hash before the loop stops itself (`0` disables). Copied into the state file frontmatter at `/do-it:ralph` launch. |
| `tasks_per_turn`         | number | `5`     | loop contract (PROMPT.md §7) — after this many tasks the loop MAY end the turn for context hygiene (one-line status, no token); the hook re-feeds and the memo restores state. Never after a single task. |
| `subagent_concurrency`   | number | `4`     | map-codebase parallel dispatch; review-work multi-stage              |
| `autonomy_level`         | enum   | `balanced` | loop contract (PROMPT.md) — how ambiguity is handled: `cautious` pauses for `/do-it:grill` on any new architecture/data-model choice or unpinned requirement; `balanced` pauses on genuine ambiguity (spec conflict, missing/contradictory requirement); `autonomous` documents the assumption and proceeds. Subject to `safety_stops` for destructive actions. |
| `review_mode`            | enum   | `auto`  | loop contract — behavior at the **UI-first gate**. `auto`: the loop runs the gate self-check + `ui_verify` driver itself (`references/ui-verification.md`), writes the `<!-- gate-passed -->` marker when green, and continues without stopping; a second consecutive failure escalates to `/do-it:grill` (PAUSE). `manual`: the loop PAUSEs at the gate so you look at the running UI yourself. **Asked at `/do-it:ralph` launch and saved here if absent.** Note: since v0.10 this key governs the *gate*, not the feature review — that is `review_cadence`. |
| `safety_stops`           | bool   | `true`  | loop contract — when `true`, the loop PAUSEs before destructive/irreversible actions (data-loss migrations, git history rewrites, deletions outside the change, secrets/payments/external side effects, spec contradictions) even in `auto` review mode. When `false`, the loop stops only for `/do-it:grill`, completion, or `max_iterations`. **Asked at `/do-it:ralph` launch and saved here if absent.** |

### Adapter pattern paths

| Field               | Type   | Default                                                  | What reads it                                       |
| ------------------- | ------ | -------------------------------------------------------- | --------------------------------------------------- |
| `data_source_env`   | string | per-platform (see below)                                  | The env var name the swap-point hook reads          |
| `mock_data_dir`     | string | `src/data`                                                | Where `types.ts`, `fixtures.ts`, `api.ts` live      |
| `test_fixtures_dir` | string | `src/test/fixtures`                                       | Where `fixtures.ts` moves on `wire-swap`            |
| `hooks_dir`         | string | `src/hooks`                                               | The swap layer — components must import from here   |

**`data_source_env` per-platform defaults:**

| Platform       | Default env var name           |
| -------------- | ------------------------------ |
| `web` (Vite)   | `VITE_DATA_SOURCE`              |
| `web` (Next)   | `NEXT_PUBLIC_DATA_SOURCE`       |
| `web` (Remix)  | `DATA_SOURCE`                   |
| `website` (Astro) | build-time `DATA_SOURCE`     |
| `rn-expo`      | `EXPO_PUBLIC_DATA_SOURCE`       |
| `native-ios`   | build-config flag `DATA_SOURCE` |
| `native-android`| product flavor `dataSource`    |

## How fields are populated

| Workflow                                              | Who writes the field                                                |
| ----------------------------------------------------- | ------------------------------------------------------------------- |
| Greenfield via `/do-it:prd`                            | PRD generator asks the user; writes after grill                     |
| Brownfield via `/do-it:map`                            | map-codebase infers from `STACK.md` (package manager, test runner, etc.) and writes proposed values |
| Manual                                                | Edit `.do-it/specs/_meta.json` directly any time                    |

After any edit to `_meta.json`, run `/do-it:status` to verify nothing's broken — it'll surface missing required fields.

## Validation rules

- `project_type` and `project_name` are required to run any other command.
- `frontend_first: true` requires `platforms` to be non-empty.
- `use_worktrees: true` requires `branch_name` (worktrees branch from it).
- `commit_convention: gitmoji` requires the `gitmoji` CLI on PATH at commit time.
- Paths (`mock_data_dir`, `hooks_dir`, etc.) MUST be repo-relative — absolute paths are rejected.

## Anti-patterns

- ❌ Setting both `gate_strictness: strict` and `loop_mode: autonomous` for a project with > 3 features. Strict + long autopilot = lots of stop-and-wait cycles.
- ❌ Setting `test_cmd: "true"` to bypass tests. The Iron Law isn't optional — and no cadence setting relaxes it.
- ❌ Setting `review_cadence: off` **and** `security_scan: false`. Nothing is then judging the code at all; that isn't "fast MVP", it's unreviewed output.
- ❌ Setting `review_cadence: per-task` to "be safe" on a project with 60 small tasks. Per-task review re-loads the spec and diff from cold 60 times; use it for genuinely risky projects, not as a default.
- ❌ `wiki_cadence: off` on a long autonomous run. `docs/` is what a compacted loop reads to get back up to speed — turning it off makes every later iteration more expensive, not less.
- ❌ Storing secrets in `_meta.json`. It's checked into git. Use `.env` files.
- ❌ Different `data_source_env` per feature. One per platform, applied uniformly.

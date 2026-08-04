# `_meta.json` Schema

`.do-it/specs/_meta.json` is the project contract. Every skill reads it; the build-loop derives its shell commands from it. A missing field falls back to detection, and detection re-runs every iteration — fill in what you know.

Semantics owned elsewhere: gate + layer tags `layer-ordering.md` · preview/scaffold `first-paint.md` · bands + worktrees `parallel-loop.md` · `branch_template` recipes `README.md` · `data_source_env` per platform `adapter-pattern.md`.

## Canonical schema (v0.5.0)

```jsonc
{
  // ─── identity ───
  "project_type":    "software", // software | generic
  "project_name":    "my-app",
  "branch_name":     "feature/v1", // base branch the loop starts from
  "loop_mode":       "interactive", // interactive | autonomous (informational)

  // ─── designer-led mode ───
  "frontend_first":  true, // UI-first review gate per feature
  "platforms":       ["web", "rn-expo"], // web | website | rn-expo | native-ios | native-android
  "gate_strictness": "per-feature", // strict | per-feature | soft

  // ─── first paint ───
  "first_paint":     true, // F0 scaffold + warm preview before F1
  "preview_url":     "http://localhost:5173", // screenshot target

  // ─── tooling ───
  "package_manager": "pnpm", // npm | pnpm | yarn | bun | uv | poetry | cargo | go
  "test_runner":     "vitest", // vitest | jest | playwright | pytest | go-test | swift-test | gradle-test
  "typecheck_cmd":   "pnpm typecheck",
  "lint_cmd":        "pnpm lint",
  "test_cmd":        "pnpm test --run",
  "dev_cmd":         "pnpm dev", // the warm preview command
  "build_cmd":       "pnpm build",

  // ─── git workflow ───
  "commit_convention": "conventional", // conventional | gitmoji | freeform
  "production_branch": "main",
  "branch_per_change": true,
  "branch_template":   "feat/{feature}-{slug}",
  "auto_merge":        false,
  "use_worktrees":     false,

  // ─── cadence ───
  "review_cadence": "per-feature", // per-feature | per-task | off
  "wiki_cadence":   "per-feature", // per-feature | per-task | off
  "ui_verify":      "auto", // auto | argent | playwright | manual | none
  "security_scan":  true,

  // ─── loop behavior ───
  "max_iterations_default": 20,
  "no_progress_limit":      3,
  "tasks_per_turn":         5,
  "subagent_concurrency":   4,
  "autonomy_level":         "balanced", // cautious | balanced | autonomous
  "review_mode":            "auto", // auto | manual — at the UI-first gate
  "safety_stops":           true,

  // ─── adapter pattern paths ───
  "data_source_env":   "VITE_DATA_SOURCE",
  "mock_data_dir":     "src/data",
  "test_fixtures_dir": "src/test/fixtures",
  "hooks_dir":         "src/hooks"
}
```

## Fields

| Field | Type | Default | Who reads it |
| --- | --- | --- | --- |
| `project_type` | enum | *required* | Every skill. Branches `software` (TDD) vs `generic` (acceptance-driven). |
| `project_name` | string | *required* | statusline, `/do-it:status`, commit messages. |
| `branch_name` | string | *(software)* | Base branch. With `branch_per_change: false` all work lands on it directly. |
| `loop_mode` | enum | `interactive` | Nothing — informational. |
| `frontend_first` | bool | `false` | build-loop, PROMPT.md, review-work — enables the UI-first gate. |
| `platforms` | array | `[]` | first-paint.md (scaffold choice), design (per-entity contract language), `ui_verify: auto` resolution. |
| `gate_strictness` | enum | `per-feature` | build-loop task admission; `strict` also forbids cross-change bands (parallel-loop.md). |
| `first_paint` | bool | `true` | build-loop bootstrap — run the `F0-shell` scaffold and warm the preview before F1's first task. `false` starts at F1. |
| `preview_url` | string | from `dev_cmd` | first-paint.md — target for the per-task screenshots; recorded in `.do-it/preview.json`. |
| `package_manager` | enum | detected | build-loop — `npm i` vs `pnpm add` vs `uv pip install`. |
| `test_runner` | enum | detected | build-loop — test file pattern + run command. |
| `typecheck_cmd` | string | inferred | build-loop after every code change; failure blocks the task. |
| `lint_cmd` | string | inferred | build-loop after every code change; new warnings block the task. |
| `test_cmd` | string | inferred | build-loop after every code change; failures block the task. |
| `dev_cmd` | string | inferred | The warm preview command. Started once at the first `ui-*` task, kept alive for the session, handle recorded in `.do-it/preview.json`. Read by first-paint.md and `/do-it:preview`. |
| `build_cmd` | string | inferred | build-loop at archive — production build verification. |
| `commit_convention` | enum | `conventional` | build-loop commit format: `feat: [F2/T3] …` / `:sparkles: [F2/T3] …` / `[F2/T3] …`. |
| `production_branch` | string | `main` | PR/MR target. |
| `branch_per_change` | bool | `true` | build-loop / loop contract — one branch per change, cut off current HEAD before its first task. |
| `branch_template` | string | `feat/{feature}-{slug}` | `scripts/branch-name.sh`. Tag list + recipe table: the plugin `README.md`. `branch_prefix` (≤0.6.x) applies only when this is unset. |
| `auto_merge` | bool | `false` | build-loop at archive — `true` merges the feature branch into the base. |
| `use_worktrees` | bool | `false` | build-loop, worktrees skill. Forced on by `subagent_concurrency > 1` (parallel-loop.md). |
| `review_cadence` | enum | `per-feature` | build-loop, review-work. `per-feature`: LLM review once per change, before archive. `per-task`: after every task. `off`: mechanical gates only; `/do-it:review` still works manually. |
| `wiki_cadence` | enum | `per-feature` | llm-wiki, build-loop. `per-feature`: one merged wiki pass at archive. `per-task`: after every task. `off`: no `docs/` writes during the loop. |
| `ui_verify` | enum | `auto` | build-loop Step 4, first-paint.md — the driver that proves the UI renders. `auto` resolves from `platforms`, asking once if ambiguous and persisting here. Resolution table: ui-verification.md. |
| `security_scan` | bool | `true` | build-task + review-quality briefs — `scripts/security-check.sh` on every task diff and again on the whole feature diff at review. Blocking on committed credentials, warning on dangerous sinks. |
| `max_iterations_default` | int | `20` | `/do-it:ralph` when invoked without an explicit max. |
| `no_progress_limit` | int | `3` | `stop-hook.sh` breaker — consecutive iterations with an unchanged repo hash before the loop stops (`0` disables). |
| `tasks_per_turn` | int | `5` | Loop contract (PROMPT.md §7) — after N tasks the loop MAY end the turn for context hygiene. Never after one task. |
| `subagent_concurrency` | int | `4` | Build band width `min(eligible, this, 5)` (parallel-loop.md); also map-codebase fan-out and review-work multi-stage dispatch. |
| `max_parallel` | int | — | **Deprecated alias.** Fallback only when `subagent_concurrency` is unset. Never write both. |
| `autonomy_level` | enum | `balanced` | Loop contract (PROMPT.md "Hard rules") — ambiguity handling. `cautious` pauses on new architecture/data-model choices, `balanced` on spec conflicts, `autonomous` documents the assumption and proceeds. Subject to `safety_stops`. |
| `review_mode` | enum | `auto` | Loop contract at the **UI-first gate** only (feature review is `review_cadence`). `auto` runs the gate and continues; `manual` PAUSEs even when green. Asked at `/do-it:ralph` launch, saved here. |
| `safety_stops` | bool | `true` | Loop contract — PAUSE before destructive or irreversible actions (data-loss migrations, git history rewrites, deletions outside the change, secrets, payments, external side effects) even in `auto`. Asked at launch, saved here. |
| `data_source_env` | string | per platform | The env var the swap-point hook reads. Per-platform names: adapter-pattern.md. |
| `mock_data_dir` | string | `src/data` | Where `contracts/<entity>.ts` + `contracts/index.ts`, `fixtures.ts`, and `api.ts` live. |
| `test_fixtures_dir` | string | `src/test/fixtures` | Where `fixtures.ts` moves on `wire-swap`. |
| `hooks_dir` | string | `src/hooks` | The swap layer — components import only from here. |

## Who writes it

- Greenfield `/do-it:prd` — the PRD generator asks the user, writes after the grill.
- Brownfield `/do-it:map` — map-codebase infers from `STACK.md`, writes proposed values.
- Manual — edit the file any time, then run `/do-it:status` to surface missing required fields.

## Validation

- `project_type` and `project_name` are required before any other command runs.
- `frontend_first: true` requires a non-empty `platforms`.
- `use_worktrees: true` requires `branch_name`.
- `commit_convention: gitmoji` requires the `gitmoji` CLI on PATH at commit time.
- Paths (`mock_data_dir`, `hooks_dir`, `test_fixtures_dir`) MUST be repo-relative; absolute paths are rejected.

## Anti-patterns

- ❌ Storing secrets here. The file is committed. Use `.env`.
- ❌ `test_cmd: "true"` to bypass tests. The Iron Law is not optional and no cadence setting relaxes it.
- ❌ `review_cadence: off` **and** `security_scan: false` — nothing is judging the code at all.
- ❌ `wiki_cadence: off` on a long autonomous run. `docs/` is what a compacted loop reads to get back up to speed.
- ❌ `gate_strictness: strict` with `loop_mode: autonomous` on more than 3 features — all stop-and-wait.

# `_meta.json` schema

`.do-it/specs/_meta.json` is the project contract. The executable source of truth is `scripts/meta-config.sh`; this file explains it. Run `/do-it:config` to validate or migrate an existing project.

**Current schema:** `0.6.0`

## Canonical shape

The real file is strict JSON — no comments or trailing commas.

```json
{
  "spec_version": "0.6.0",
  "project_type": "software",
  "project_name": "my-app",
  "branch_name": "main",
  "loop_mode": "interactive",

  "frontend_first": true,
  "platforms": ["web"],
  "gate_strictness": "per-feature",
  "first_paint": true,
  "preview_url": "http://localhost:5173",

  "package_manager": "pnpm",
  "test_runner": "vitest",
  "typecheck_cmd": "pnpm typecheck",
  "lint_cmd": "pnpm lint",
  "test_cmd": "pnpm test --run",
  "dev_cmd": "pnpm dev",
  "build_cmd": "pnpm build",

  "commit_convention": "conventional",
  "production_branch": "main",
  "branch_per_change": true,
  "branch_template": "feat/{feature}-{slug}",
  "auto_merge": false,
  "use_worktrees": false,

  "review_cadence": "per-feature",
  "knowledge_maintenance": false,
  "ui_verify": "auto",
  "security_scan": true,

  "max_iterations_default": 20,
  "no_progress_limit": 3,
  "tasks_per_turn": 5,
  "subagent_concurrency": 4,
  "autonomy_level": "balanced",
  "review_mode": "auto",
  "safety_stops": true,

  "data_source_env": "VITE_DATA_SOURCE",
  "mock_data_dir": "src/data",
  "test_fixtures_dir": "src/test/fixtures",
  "hooks_dir": "src/hooks"
}
```

Only `project_type` and `project_name` are universally required. Context-dependent tooling values are added only when detection is unambiguous; an explicit existing value always wins.

## Fields

| Field | Type | Default / rule |
| --- | --- | --- |
| `spec_version` | semver string | `0.6.0`; missing means legacy. Future versions are never downgraded. |
| `project_type` | `software \| generic` | Required. |
| `project_name` | string | Required. |
| `branch_name` | string | Required for software; existing base branch the loop starts from. |
| `loop_mode` | `interactive \| autonomous` | `interactive`; informational. |
| `frontend_first` | boolean | `false`; `true` requires non-empty `platforms`. |
| `platforms` | array | `[]`; `web`, `website`, `rn-expo`, `native-ios`, `native-android`. |
| `gate_strictness` | `strict \| per-feature \| soft` | `per-feature`. |
| `first_paint` | boolean | `true`; controls the deliberate interactive shell reveal. F0 itself is mandatory for UI projects. |
| `preview_url` | string | Detected from an unambiguous dev target. |
| `package_manager` | enum | Detected from one lockfile. |
| `test_runner` | enum | Detected from project configuration. |
| `typecheck_cmd`, `lint_cmd`, `test_cmd`, `dev_cmd`, `build_cmd` | string | Inferred only from unambiguous project scripts. |
| `commit_convention` | `conventional \| gitmoji \| freeform` | `conventional`. |
| `production_branch` | string | `main`. |
| `branch_per_change` | boolean | `true`. |
| `branch_template` | string | `feat/{feature}-{slug}`; rendered by `scripts/branch-name.sh`. |
| `auto_merge` | boolean | `false`. |
| `use_worktrees` | boolean | `false`; parallel bands require worktrees or fall back to width 1. |
| `review_cadence` | `per-feature \| per-task \| off` | `per-feature`; direct `/do-it:review` always works. |
| `knowledge_maintenance` | boolean | `false`; `true` enables automatic wiki + retrospective maintenance. |
| `ui_verify` | `auto \| argent \| playwright \| manual \| none` | `auto`. |
| `security_scan` | boolean | `true`. |
| `max_iterations_default` | nonnegative integer | `20`. |
| `no_progress_limit` | nonnegative integer | `3`; `0` disables the stall breaker. |
| `tasks_per_turn` | nonnegative integer | `5`. |
| `subagent_concurrency` | nonnegative integer | `4`, hard-capped by the build loop. |
| `autonomy_level` | `cautious \| balanced \| autonomous` | `balanced`. |
| `review_mode` | `auto \| manual` | `auto`, for the UI gate. |
| `safety_stops` | boolean | `true`. |
| `data_source_env` | string | Platform-specific and detected only when unambiguous. |
| `mock_data_dir` | repo-relative path | `src/data`. |
| `test_fixtures_dir` | repo-relative path | `src/test/fixtures`. |
| `hooks_dir` | repo-relative path | `src/hooks`. |

## Knowledge compatibility

`wiki_cadence` is a legacy compatibility field; new projects do not emit it.

- `knowledge_maintenance: false` — no automatic wiki, retrospective, AGENTS promotion, or documentation budget in the build-critical path.
- `knowledge_maintenance: true` — run automatic maintenance once per feature; an existing `wiki_cadence` may still choose `per-feature` or `per-task`.
- With no new key, legacy `wiki_cadence: off` resolves false; `per-feature` or `per-task` resolves true.
- When both exist, `knowledge_maintenance` wins.

Direct `/do-it:llm-wiki` and `/do-it:retrospect` ignore the automatic policy and still run on request.

## Deprecated aliases

- `branch_prefix` → `branch_template` as `<prefix>{change_id}`.
- `max_parallel` → `subagent_concurrency`.

Readers accept aliases for old projects. `/do-it:config` backs up the file, writes the canonical key, and removes the alias. If both are present, the canonical value wins. Never write both.

## Validation

`meta-config.sh` preserves unknown/custom fields and every explicit value, including `false`, `0`, empty strings, and empty arrays. It rejects:

- invalid JSON or a non-object root;
- missing required identity;
- wrong types or unsupported enums;
- negative integer settings;
- absolute/traversing adapter paths;
- `frontend_first: true` without platforms;
- incompatible worktree/branch settings;
- invalid or future `spec_version` during migration.

Migration is inspect-first, confirmed, timestamp-backed-up under `.do-it/migration-backup/`, atomically written, and idempotent.

## Ownership

- Greenfield `/do-it:prd` writes the latest canonical shape.
- Brownfield `/do-it:map` proposes detected project values.
- `/do-it:config` validates and migrates existing projects.
- Runtime inference persists through structured edits without deleting unknown keys.

Layer ordering, F0 foundation, preview, bands, worktrees, and per-band memo semantics are workflow invariants owned by `layer-ordering.md`, `first-paint.md`, `parallel-loop.md`, and `build-loop`; they are not additional flags.

## Anti-patterns

- Secrets in `_meta.json`.
- `test_cmd: "true"` to bypass tests.
- `review_cadence: off` together with `security_scan: false`.
- Editing aliases back into a migrated config.
- Rebuilding the object from a whitelist and deleting custom keys.

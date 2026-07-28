# Do-it — full package manifest

> Auto-generated version dump of every component shipped with the `do-it` plugin.
> Regenerate by reading the `version:` field from each frontmatter and the `version` from `.claude-plugin/plugin.json`.

## Plugin

| Field       | Value                                                                                       |
| ----------- | ------------------------------------------------------------------------------------------- |
| name        | `do-it`                                                                                     |
| version     | **0.10.0**                                                                                  |
| author      | Flying Web Solutions ([flyingweb.ie](https://www.flyingweb.ie))                             |
| keywords    | prd, spec-driven, openspec, mvp, tdd, ralph, loop, autonomous, agentic, ux, ui-first, adapter-pattern, design-system, llm-wiki, brownfield, migration, react-native, expo, worktrees, retrospective, memory, self-improving |
| files       | 73                                                                                          |
| total lines | ~7,500                                                                                       |

## What's new in v0.10.0 — MVP cadence: build fast, verify continuously, judge once

**The problem this release fixes.** The loop spent most of its tokens re-reviewing. Every task dispatched three fresh review subagents (spec / quality / wiki-lint) plus an inline wiki Ingest, each one re-reading the same spec, diff, and test output from cold to re-confirm what the test suite had already proved. An 8-task feature cost **32 review dispatches + 8 wiki passes**. Time-to-MVP suffered, and the reviews weren't even catching the most valuable class of defect, because a task-scoped reviewer cannot see across tasks.

**The change.** Judgment now runs **once per feature**; verification still runs every task.

| Every task — mechanical, no LLM reviewers | Every feature — once |
|---|---|
| Iron Law (failing test first) | UI-first gate: mechanical self-check + **real UI driven** by argent (mobile) or Playwright MCP (web) |
| `typecheck_cmd` · `lint_cmd` · `test_cmd` green | feature review — 2 subagents **in parallel**: spec compliance, quality + security |
| `scripts/security-check.sh` (NEW) blocks on committed credentials | one wiki pass — writes, repairs, and verifies `docs/` in a single dispatch |
| one commit · box checked · **one line** of progress · memo | retrospective, then archive |

Same feature: **12 dispatches instead of 40.** Nothing about testing or security got looser — those gates are mechanical, so they cost nothing and run every time.

- **New `_meta.json` cadence keys** (schema v0.4.0), all defaulting to the fast path: `review_cadence` (`per-feature` | `per-task` | `off`), `wiki_cadence` (same), `ui_verify` (`auto` | `argent` | `playwright` | `manual` | `none`), `security_scan` (bool). `review_cadence: per-task` restores pre-0.10 behavior exactly. Existing projects get the fast path automatically — no migration.
- **NEW `scripts/security-check.sh`** — deterministic diff scanner, zero LLM tokens. BLOCK severity (committed credentials: AWS/GitHub/Slack/Stripe/Google/Anthropic/OpenAI/SendGrid keys, private-key blocks, JWTs, basic-auth URLs, hardcoded secret literals, tracked `.env`/`.pem`/`id_rsa`) fails the task; WARN severity (eval, shell exec, SQL string-building, XSS sinks, disabled TLS, weak hashes, unsafe deserialization, CORS wildcards, suppression comments, `Math.random` for secrets) is reported and handed to the feature reviewer to judge in context. Placeholder- and env-reference-aware; suppress a line with `do-it:allow-secret`. Runs `--worktree` per task and `--range base..HEAD` at review.
- **The UI-first gate no longer costs three subagents.** It is now a mechanical self-check (build/tests/types/lint/security/adapter-boundary) plus **actually driving the app**: argent for iOS/Android/Electron, Playwright MCP for web, resolved from `platforms` and **asked once** when ambiguous. Neither tool is required — the gate degrades to the project's own e2e command, then to a manual checklist, and never fails because something isn't installed. Full procedure: `references/ui-verification.md` (NEW).
- **Review is feature-scoped and parallel.** The two stages are dispatched in one message instead of serialized, and Stage 2 no longer waits on (or gets skipped by) Stage 1. Both briefs gained a `{scope}` slot; Stage 1 gained coherence / regression / completeness checks and Stage 2 gained a real security section. Verdicts now carry **Blocking tasks**, so a REVISE or REJECT reopens the two tasks at fault rather than the whole eight-task feature. `/do-it:review <change-id>/<task-id>` remains as the always-available per-task escape hatch.
- **LLM Wiki v0.3.0 — four operations became two.** Ingest + Consolidate + Lint collapse into a single **Pass** (`references/briefs/wiki-pass.md`, NEW) that writes, merges, runs `wiki-check.sh`, and **fixes** contradictions/staleness in the same dispatch. The `review.md` round-trip is gone — it cost a subagent per task and routinely left findings unfixed when a feature ended. `references/briefs/wiki-lint.md` and `skills/llm-wiki/references/ingest-example.md` are removed; `wiki-pass-example.md` replaces the latter.
- **Contract v0.6** — per-task cycle (build → verify mechanical gate → cheap bookkeeping → next task) split from the feature cycle (gate → review → archive → wiki + retrospect). New §5 makes verifying the build subagent's gate report an explicit, non-skippable step, since at per-feature cadence it is the only per-task signal. Read order re-prioritized: memo, meta, changes first; `progress.md` last and tail-only.
- **`progress.md` is one line per task** now, not a multi-line block. Blocks are reserved for gate, review, iteration, and archive events — the file stays skimmable and cheap to re-read.
- **`iterate-fix` v0.3.0** gained a second entry point: a red mechanical gate (with the issue list coming from real command output, not a review block), and a rule that a feature-scope REVISE may only touch the blocking tasks' code.

### New autonomous driver: `/do-it:loop`

`/do-it:ralph` re-fed a 130-line contract every iteration and stopped on a `<promise>` token the model chose to emit — the model was both the worker and the judge of its own doneness. `/do-it:loop` runs on **Claude Code's native loop** and follows [Getting started with loops](https://claude.com/blog/getting-started-with-loops):

- **NEW `scripts/loop-guard.sh` owns the stop decision.** It reads open changes, unchecked task boxes, UI-gate state, the last review verdict, PRD features with no change folder, unresolved `### Decision needed` / `### Needs grill` blocks, and a content-sensitive repo hash (the hardened v0.9.1 logic: per-branch tips, `git worktree list`, `git diff HEAD`, `-uall`, `.do-it/` content, loop bookkeeping excluded). It exits **0** working / **10** complete / **20** stop, and the loop obeys the exit code. Sub-commands: `start --max N`, `check`, `status` (read-only), `stop`.
- **The re-fed prompt is ~20 lines**, not a contract: read the memo, run the guard, do what `next=` names, update the memo. The discipline stays in the skills, read on demand.
- **Ceiling and no-progress breaker moved into the guard**, so they work without the Stop hook. Blocked states are first-class: a REJECT verdict or an open decision block stops the loop with a reason instead of letting it spin.
- **`/do-it:loop stop`** ends a run; **`/do-it:cancel-ralph`** now cancels *either* driver.
- **Same telemetry.** The guard appends the identical `ts | iter | outcome | head | stall` line to `.do-it/loop.log`, so `loop-metrics.sh`, `/do-it:status`, and `/do-it:retrospect` read both drivers without changes. The status line parses both state formats (`[:=]`) and labels the run `LOOP` or `RALPH`.
- **`/do-it:ralph` is unchanged and still supported** — it's the fallback when the native loop isn't available in the environment. Both drivers share the same preflight and settings resolution in `loop-runner` (now v0.4.0), and both drive the same `build-loop` / `review-work` / `llm-wiki` discipline. Running both on one project at once is an anti-pattern.

**What it costs you, stated plainly:** a design mistake in task 2 surfaces at task 8 instead of task 3. Mitigations, in order: keep tasks small; run `/do-it:review <change-id>/<task-id>` by hand at a genuinely risky task; set `review_cadence: per-task` only for projects that are high-risk throughout.

## What's new in v0.9.1 — hardening pass (adversarial review of 0.9.0)

A fresh-context review of the 0.9.0 instruction set and hooks found the new machinery correct in intent but breakable in practice. Everything below is fixed and covered by the two hook suites (13 + 12 cases).

- **The breaker killed working loops and never caught idle ones.** Three separate causes: `git status --porcelain` prints an identical line however much an already-modified file changes (a long uncommitted task looked stalled); it collapses an untracked directory to one `?? .do-it/` line (bootstrap and every pre-commit cycle were invisible); and commits made inside a worktree never move the main tree's HEAD (`use_worktrees: true` tripped at iteration 3 every run). Meanwhile the hook's own `loop.log` write changed the hash every firing, so the breaker could never fire at all. The hash is now content-based (`git diff HEAD` + per-branch tips + `git worktree list` + `-uall` + a content hash of `.do-it/changes|specs` folded in **unconditionally**), with loop bookkeeping explicitly excluded.
- **A fail-safe pause left the loop armed** — the next unrelated turn got the contract re-fed at it. PAUSE_KEEP now writes `paused: true` and the hook stays silent until `/do-it:ralph` resumes (which keeps the iteration count instead of restarting).
- **The setup briefing told the model to print literal promise tags** to the user. The hook takes the newest tag in the turn, so iteration 1 ended by "pausing at a gate" that never existed. User-facing text now names the tokens in prose; the rule is stated where the tags are described.
- **The wiki lint→ingest loop was inert under `/do-it:ralph`:** the contract dispatched only the two review briefs, so nothing ever wrote `review.md` for Ingest Step 0 to read. Wiki lint is now the third dispatch, with the finding-write step spelled out.
- **Metrics read zero on autonomous runs** — `loop-metrics.sh` counts `**Verdict:** X` lines, a format only `/do-it:review` was told to write. The contract now mandates that exact block. (`pass-first-try` was also renamed `pass-rate`: it was never a first-attempt measure.)
- **A REVISE'd fix was never re-reviewed** (the contract moved straight to the next task) and **the build subagent was told to do the dispatcher's bookkeeping and archiving** — so a box could be ticked before review and a change could be archived twice. Ownership is now explicit in the brief; REVISE re-runs review and escalates after 2 consecutive REVISEs.
- **`{PLUGIN_ROOT}` doesn't expand inside subagents**, so `wiki-check.sh` / `loop-metrics.sh` calls in the briefs silently did nothing. Every dispatcher now fills the slot with the resolved path.
- **`gate_strictness` was a documented no-op** — `strict` silently behaved as `per-feature`. Implemented in build-loop Step 4.
- Smaller: frontmatter parser no longer restarts on body `---`; re-fed contract keeps its horizontal rules; missing `shasum`/`perl` degrade with a warning and a fallback instead of silently disabling the breaker or the stop tokens; breaker keys are added per-key (a half-upgraded state file could never persist `stall_count`); `wiki-check.sh` handles spaces and anchored links; greenfield wiki bootstrap stamps its pages; the memo is maintained by manual `/do-it:build` too; `commands/iterate.md` and `prd-generator` lost their last `plan.json`/story-ID vocabulary; branch wording points at `branch-name.sh` everywhere.

## What's new in v0.9.0 — the loop remembers (memory, retrospectives, a hook that can't die silently)

- **Root cause of the unreachable fail-safes:** `stop-hook.sh` ran under `set -e`, so a failing `jq` inside a `VAR=$(…)` assignment aborted the whole script *before* the `$? -ne 0` PAUSE_KEEP check on the next line could ever run. The v0.8.0 fail-safe existed but was dead code. **Fix:** no more `-e`; every parse is an explicit `if ! VAR=$(...)` guard routing to PAUSE_KEEP — proven by a 13-case synthetic-transcript smoke suite (bad hook JSON, missing transcript, stale promise, cut-off turns).
- **Smarter promise detection.** The hook now jq-parses the transcript tail and scans the last 3 assistant messages **after the last genuine user prompt** (tool results don't reset the window): a `<promise>` followed by a short follow-up line is caught; a stale promise from an earlier turn is ignored.
- **No-progress circuit breaker — shipped, not "optional hardening".** The hook hashes repo state (git HEAD + status; `.do-it/changes`+`specs` mtimes on non-git projects) each firing; `no_progress_limit` (new `_meta.json` field, default 3) unchanged hashes in a row stop the loop and point at the memo's "Tried & failed". Old state files get the breaker keys appended in place — no migration needed.
- **Loop memory: `.do-it/loop-memo.md`.** Root cause of slow iterations: the model rebuilt situational awareness from the whole disk every cycle, and "what did runs 1..N-1 already try" lived nowhere. The memo is a rolling 80-line overwrite (Now / Recently done / Tried & failed / Open questions / Next up) written by the loop thread every task cycle, read FIRST every iteration. Template: `references/loop-memo-template.md`.
- **Self-improvement: new `retrospect` skill + `/do-it:retrospect`.** Root cause of "no learning": AGENTS.md had no owner, format, or size cap, and progress.md/loop.log were never mined. At every change archive a fresh subagent computes metrics via `scripts/loop-metrics.sh`, mines verdicts/root-causes/stalls, and promotes lessons that pass a hard admission threshold (cost >1 attempt OR applies to ≥2 future tasks; ≤2 lines, dated) into a templated, 150-line-capped AGENTS.md (`skills/retrospect/references/agents-md-template.md`) and a `docs/concepts/lessons.md` failure-pattern catalog.
- **LLM Wiki v0.2.0 — closed loop, always fresh.** Ingest is per-task and its Step 0 now *reads* `review.md` and fixes the wiki-lint findings (previously written and never read). New **Consolidate** op at change archive (merge/dedupe/repair). Every page carries a `last_verified: <date> @ <sha>` stamp; `scripts/wiki-check.sh` proves orphans/gaps/unstamped deterministically. `/do-it:map` now seeds `docs/` from the codebase map on brownfield projects.
- **Contract v0.5 — 214 → 108 lines.** Root cause of drift (stale `{branch_prefix}` text, diverging gate tables): the contract restated skills instead of pointing at them. It now holds only loop control flow; build/review/gate details are `{PLUGIN_ROOT}`-substituted pointers to `references/briefs/*` (new — the four subagent briefs are single-sourced) and the skills. Vague quantifiers got numbers: context hygiene after `tasks_per_turn` tasks (new `_meta.json` field, default 5).
- **Per-iteration metrics:** the hook appends one line per firing to `.do-it/loop.log` (`ts | iter | outcome | head | stall`); `scripts/loop-metrics.sh` turns it + progress.md into pass-rate/revise/stall counts for `retrospect` and `/do-it:status`.
- **`iterate-fix` v0.2.0:** dead v0.1 vocabulary (Story ID, plan.json, `passes: false`) swept to the change/task model.
- Synced: stop-hook, contract, build-loop (0.4.0), review-work (0.4.0), llm-wiki (0.2.0), map-codebase (0.2.0), loop-runner (0.3.0), iterate-fix (0.2.0), status, ralph/retrospect commands, meta-schema, README, plugin.json.

### Verify v0.9.0

```bash
bash -n do-it/hooks/stop-hook.sh do-it/scripts/*.sh                      # syntax
grep -c branch_prefix do-it/skills/loop-runner/scripts/PROMPT.md         # → 0
grep -c "Story ID\|plan.json" do-it/skills/iterate-fix/SKILL.md          # → 0
ls do-it/references/briefs/                                              # 4 briefs
# fail-safe smoke test (was impossible pre-0.9): bad hook JSON must PAUSE_KEEP, not crash
T=$(mktemp -d) && cd "$T" && mkdir -p .claude .do-it/changes && printf -- '---\niteration: 1\nmax_iterations: 5\ncompletion_promise: "COMPLETE"\npause_promise: "PAUSE"\n---\nBODY\n' > .claude/do-it-ralph.local.md && echo 'NOT JSON' | bash <plugin>/hooks/stop-hook.sh; test -f .claude/do-it-ralph.local.md && echo "state kept ✅"
```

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
| `/do-it:build`   | Build one task from the next open change. Runs the UI-first gate and the feature review when they fire. |
| `/do-it:review`  | **v0.10** — feature review: spec compliance + quality/security, two subagents in parallel. `<change-id>/<task-id>` reviews one task. |
| `/do-it:iterate` | Apply review fixes under root-cause discipline.                                           |
| `/do-it:loop`    | **NEW v0.10** — autonomous build on Claude Code's native loop. Deterministic stop via `scripts/loop-guard.sh`. Args: max-iterations, an interval (`10m`), or `stop`. |
| `/do-it:ralph`   | Legacy driver — the in-session Stop-hook loop. Unchanged; use when the native loop isn't available.          |
| `/do-it:cancel-ralph` | Cancel the active loop, **either driver** (v0.10).                                                      |
| `/do-it:statusline` | **NEW v0.4.2** — install/remove the live status line into your settings.json (plugins can't ship a top-level statusLine). |
| `/do-it:status`  | Read-only dashboard. Sub-views: `next`, `changes`, `specs`, `gates`.                      |

## Skills (under `skills/`)

| Skill              | Version | Path                              | Purpose                                                                                  |
| ------------------ | ------- | --------------------------------- | ---------------------------------------------------------------------------------------- |
| `prd-generator`    | 0.2.0   | `skills/prd-generator/SKILL.md`   | Produces `.do-it/specs/prd.md` with OpenSpec metadata.                                    |
| `grill`            | 0.2.0   | `skills/grill/SKILL.md`           | Generalized adversarial review.                                                            |
| `map-codebase`     | **0.2.0** | `skills/map-codebase/SKILL.md`  | 4-agent parallel mapper + brownfield wiki seeding (v0.9.0).                                |
| `design`           | 0.2.0   | `skills/design/SKILL.md`          | Design system + `data/contracts.ts`.                                                       |
| `build-loop`       | **0.5.0** | `skills/build-loop/SKILL.md`    | **v0.10** — cadence model (per-task mechanical gates vs per-feature judgment), gate self-check + `ui_verify`, feature review before archive. |
| `review-work`      | **0.5.0** | `skills/review-work/SKILL.md`   | **v0.10** — feature-scoped, two stages **in parallel**, Blocking-tasks verdicts, no wiki-lint stage. |
| `iterate-fix`      | **0.3.0** | `skills/iterate-fix/SKILL.md`   | **v0.10** — second entry point for a red mechanical gate; blocking-tasks-only scope on a feature REVISE. |
| `loop-runner`      | **0.4.0** | `skills/loop-runner/SKILL.md`   | **v0.10** — documents both drivers (native `/do-it:loop` vs legacy Stop hook), shared preflight + settings; Stop-hook setup unchanged. |
| `llm-wiki`         | **0.3.0** | `skills/llm-wiki/SKILL.md`      | **v0.10** — two ops: Pass (write + repair + verify, once per feature) / Query. Freshness stamps retained. |
| `retrospect`       | **0.1.0** | `skills/retrospect/SKILL.md`    | **NEW v0.9.0** — mines the run into AGENTS.md + `docs/concepts/lessons.md`; owns the AGENTS.md template. |
| `status`           | 0.1.0   | `skills/status/SKILL.md`          | Read-only project dashboard (counters via `loop-metrics.sh` / `wiki-check.sh`).            |
| `worktrees`        | **0.1.0** | `skills/worktrees/SKILL.md`     | **NEW v0.3.1** — opt-in worktree isolation per change. Borrowed from obra/superpowers.    |

## Skill reference files (loaded on demand)

| Skill         | Reference files                                                                                                          |
| ------------- | ------------------------------------------------------------------------------------------------------------------------ |
| design        | `persona.md`, `visual-hierarchy.md`, `color-system.md`, `typography-scale.md`, `spacing-system.md`, `accessibility-audit.md`, `hicks-law.md`, `fitts-law.md` |
| llm-wiki      | `index-format.md`, `log-format.md` (v0.10 `wiki` entry shape), `page-types.md`, `wiki-pass-example.md` (**NEW v0.10** — replaces `ingest-example.md`) |
| retrospect    | `agents-md-template.md` (v0.9.0 — AGENTS.md owner/cap/sections/admission threshold)                                       |
| prd-generator | `prd-template.md` (v0.10: metadata block gains the cadence keys)                                                          |

## Plugin-level references & templates

| Path                                                  | Purpose                                                                              |
| ----------------------------------------------------- | ------------------------------------------------------------------------------------ |
| `references/do-it-philosophy.md`                      | The four mantras + Iron Law + stop signal.                                            |
| `references/openspec-model.md`                        | Two-area model. Delta semantics.                                                       |
| `references/adapter-pattern.md`                       | UI-first via swappable hooks.                                                          |
| `references/layer-ordering.md`                        | Layer tags + UI-first gate.                                                            |
| `references/meta-schema.md`                           | Canonical `_meta.json` schema, defaults, validators, per-platform overrides. **v0.4.0 (v0.10)** — adds the cadence block: `review_cadence`, `wiki_cadence`, `ui_verify`, `security_scan`. |
| `references/ui-verification.md`                       | **NEW v0.10** — UI-first gate procedure: mechanical self-check, driver resolution (argent / Playwright MCP / manual / none), marker rules, graceful degradation. |
| `references/specs-template/spec-example.md`           | Canonical `specs/<domain>/spec.md` shape.                                              |
| `references/specs-template/change-example.md`         | Canonical change folder shape.                                                         |
| `references/docs-template/index.md`                   | Seed `docs/index.md`.                                                                  |
| `references/docs-template/log.md`                     | Seed `docs/log.md`.                                                                    |
| `references/docs-template/overview.md`                | Seed `docs/overview.md`.                                                               |
| `references/docs-template/entities/README.md`         | Placeholder for entity pages.                                                          |
| `references/docs-template/concepts/README.md`         | Placeholder for concept pages.                                                         |
| `references/docs-template/synthesis/README.md`        | **NEW v0.9.0** — placeholder for synthesis pages.                                      |
| `references/loop-memo-template.md`                    | **NEW v0.9.0** — `.do-it/loop-memo.md` rolling working-memory format (80-line cap).    |
| `references/briefs/{build-task,review-spec-compliance,review-quality}.md` | Single-source subagent briefs shared by the contract and review-work. **v0.10** — build brief gained the mechanical-gate block + security reporting; both review briefs gained a `{scope}` slot and Blocking-tasks output. |
| `references/briefs/wiki-pass.md`                      | **NEW v0.10** — the merged wiki brief (write + repair + verify). Replaces `wiki-lint.md`. |
| `scripts/loop-metrics.sh`                             | **NEW v0.9.0** — deterministic loop metrics from `.do-it/loop.log` + `progress.md`.    |
| `scripts/wiki-check.sh`                               | **NEW v0.9.0** — deterministic wiki checks (orphans, index gaps, unstamped pages).     |
| `scripts/security-check.sh`                           | **NEW v0.10** — deterministic diff scan. BLOCK on committed credentials, WARN on dangerous sinks. `--staged` / `--worktree` / `--range A..B` / `--strict`. |
| `scripts/loop-guard.sh`                               | **NEW v0.10** — `/do-it:loop`'s stop decision. Reads project state; exits 0 working / 10 complete / 20 stop. Owns the ceiling, the no-progress breaker, and blocked-state detection. `start` / `check` / `status` / `stop`. |

## Autonomous drivers

| File                        | Purpose                                                                                                       |
| --------------------------- | ------------------------------------------------------------------------------------------------------------- |
| `commands/loop.md`          | **NEW v0.10** — `/do-it:loop`, the recommended driver. Native loop + `loop-guard.sh`; ~20-line re-fed prompt; falls back to `/do-it:ralph` when the native loop is absent. |
| `scripts/loop-guard.sh`     | **NEW v0.10** — the deterministic stop decision (see references table).                                         |
| `hooks/hooks.json`          | **NEW v0.4.0** — registers the `Stop` hook.                                                                    |
| `hooks/stop-hook.sh`        | The loop (rewritten v0.9.0). Reads `.claude/do-it-ralph.local.md`; enforces `max_iterations` + the no-progress breaker; scans the last 3 assistant messages after the last user prompt for `COMPLETE`/`PAUSE`; logs `.do-it/loop.log`; guards every parse (PAUSE_KEEP keeps the state file); blocks the stop and re-feeds otherwise. Adapted from ralph-wiggum. |
| `skills/loop-runner/scripts/PROMPT.md` | Iteration contract **v0.6** — per-task cycle (build → verify mechanical gate → cheap bookkeeping → next) split from the per-feature cycle (§7 gate, §8 review + archive + wiki + retrospect); cadence table up front; read order re-prioritized (memo → meta → changes; `progress.md` last, tail only). `{PLUGIN_ROOT}`-substituted pointers to skills/briefs. Materialized into the state-file body. |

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
/do-it:loop  (v0.10, recommended) — scripts/loop-guard.sh exit code:
  0   state=working    keep looping
  10  state=complete   every PRD feature has a change folder, none open
  20  state=stop       blocked (REJECT / open decision block), stalled, or at the ceiling

/do-it:ralph (legacy) — literal token grepped from the transcript by the Stop hook:
  <promise>COMPLETE</promise>        every spec satisfied + no open changes
  <promise>PAUSE</promise>           a gate/checkpoint reached, or a REJECT — act, then /do-it:ralph

<!-- gate-passed: YYYY-MM-DD -->     Written only by the UI-first gate procedure (build-loop Step 4) or a /do-it:review PASS.
```

## Verification command

```bash
cd do-it/
find . -type f \( -name '*.md' -o -name '*.json' -o -name '*.sh' \) | wc -l
find . -type f \( -name '*.md' -o -name '*.json' -o -name '*.sh' \) -exec wc -l {} + | tail -1
bash -n hooks/stop-hook.sh && echo "stop-hook.sh syntax OK"
bash -n statusline.sh && echo "statusline.sh syntax OK"
bash -n scripts/security-check.sh && echo "security-check.sh syntax OK"
bash -n scripts/loop-guard.sh && echo "loop-guard.sh syntax OK"
python3 -c "import json; json.load(open('hooks/hooks.json'))" && echo "hooks.json valid"
python3 -c "import json; json.load(open('.claude-plugin/plugin.json'))" && echo "plugin.json valid"
python3 -c "import json; json.load(open('.claude-plugin/settings.json'))" && echo "settings.json valid"
```

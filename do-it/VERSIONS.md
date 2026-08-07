# Do-it — package manifest & release index

> Nothing in the plugin reads this file at runtime; it exists for humans.
> Per-release detail for anything ≤ 0.10 is in git history: `git log -p -- VERSIONS.md`.
> Component versions are the `version:` field of each `SKILL.md`; the plugin version is `.claude-plugin/plugin.json`.

## Plugin

| Field    | Value                                                                                       |
| -------- | ------------------------------------------------------------------------------------------- |
| name     | `do-it`                                                                                     |
| version  | **0.12.0** (source of truth: `.claude-plugin/plugin.json`)                                  |
| author   | Flying Web Solutions ([flyingweb.ie](https://www.flyingweb.ie))                             |
| license  | MIT                                                                                          |
| keywords | prd, spec-driven, openspec, mvp, tdd, ralph, loop, autonomous, agentic, parallel, subagents, worktrees, ux, ui-first, first-paint, preview, adapter-pattern, design-system, llm-wiki, caveman, token-efficiency, brownfield, migration, react-native, expo, retrospective, memory, self-improving |

## What's new in v0.12.0 — code first, foundation first

- **`/do-it:config`** validates and upgrades `_meta.json` to schema 0.6.0 with preserved custom values, alias migration, a shown diff, timestamped backup, and atomic write.
- **F0 UI foundation** is mandatory before F1: runnable shell, warm gallery, tokens/theme, shared primitives, tests, accessibility checks, screenshots. Brownfield reuses existing components.
- **Code-first default:** `knowledge_maintenance: false` removes automatic wiki, retrospective, AGENTS promotion and global doc budgets from product completion. Direct knowledge commands still work.
- **Less loop bookkeeping:** per-task progress stays parser-safe; the loop memo rewrites once per band.

## What's new in v0.11.0 — see it sooner, build it wider, say it shorter

### 1. First paint — a running app in build iteration 1

Do-it never scaffolded anything. It assumed a runnable app already existed, and nothing rendered until the UI-first gate — **31 ordered steps** after "I have an idea", about 5 of them blocking on the user. The adapter-pattern reference admitted it in its own comparison table: *"Time to first visible UI: Same."*

- **NEW `references/first-paint.md`** — the procedure. An `F0-shell` change is now the first change of a greenfield project: scaffold per `platforms` (Vite / Next / Astro / Expo), smoke-test that it boots, start the preview, screenshot, show the user. Native iOS/Android pause with one instruction instead of guessing.
- **NEW `ui-shell` layer tag** — hardcoded inline data is allowed here and nowhere else. The Iron Law holds: its failing test is a smoke test ("app boots, shell route renders").
- **The preview stays warm.** v0.10 booted a dev server or simulator at each gate and tore it down after — the anti-pattern list literally required the teardown. Now it boots once per run, records its handle in `.do-it/preview.json`, and dies at `/do-it:loop stop`. The gate stopped being a boot-verify-teardown cycle and became an assertion over captures that already exist.
- **NEW `/__preview` gallery route** — every `ui-component` task appends its component and screenshots it. Components are visible on the task that builds them instead of invisible until `ui-wire` routes them two tasks later.
- **Every `ui-*` task screenshots itself.** A blank screen, a crash overlay, or a red console is now a failed gate — a component that compiles but does not render is not done. `screenshot:` joined the build-subagent report contract.
- **NEW `/do-it:preview`** — start/reuse/status/stop, by hand, any time.
- **The path itself got shorter:** lazy feature bootstrap (the F0 shell plus the first Must Have only, not 12 markdown files before any code), a `--quick` design fast path that emits only the two artifacts the build loop actually reads, a pre-pixel grill scoped to F1, a frontend-only blocking stack decision with the backend deferred to the first `data-schema` task, and an F1 rule: *the thinnest slice that renders one screen from fixture data.*

### 2. Parallel loop — bands of subagents

`/do-it:loop` was unambiguously serial: *"do exactly one unit of work"*, one `Task` call, one brief, one task. Bootstrap created every change folder up front, so N independent features existed from iteration 1 — and the loop walked them one at a time. Maximum parallelism available, zero used.

- **NEW `references/parallel-loop.md`** — each iteration now dispatches a **band**: N build subagents in ONE message. Width = `subagent_concurrency` (already in the schema, previously wired to nothing; default 4, hard cap 5).
- **The rule that makes it safe:** subagents write **code**, the loop thread writes **bookkeeping**. One writer for shared state.
- **Worktrees are mandatory above width 1** and are now wired into the loop rather than being an orphaned opt-in. Two committers in one tree corrupt the index — and worse, the gates lie, because `security-check.sh --worktree`, typecheck, lint and tests all scan the whole tree and would see a sibling's half-finished edits.
- **Fixed a factual bug in the `worktrees` skill:** it claimed `.do-it/` is shared across worktrees. It is not — `git worktree add` shares the repository, not the working tree, so tracked files under `.do-it/` are a separate diverging copy per worktree. That claim would have made parallel bookkeeping silently lose writes.
- **Independence is declared, never inferred** — the new `<!-- par -->` marker. The old docs' own example was the counterexample: `<BoardGameList>` and `<BoardGameCard>` look like siblings, but List renders Card.
- **Explicit barriers:** UI gate, feature review, archive, spec merge, memo rewrite, dependency installs. A band is awaited in full and every report applied before the next one starts.
- **Parallel bands branch off the merge-base, not current HEAD** — bands cannot stack, so the stacking rule now applies to the serial path only.
- Ambiguous "parallel is fine" wording at the wiki-pass/retrospect dispatch (and "dispatch all 4 at once" in `map-codebase`) became the explicit "in ONE message" phrasing the review dispatch already used.

### 3. Caveman voice — tokens written are tokens re-read

- **NEW `references/voice.md`**, adapting [juliusbrussee/caveman](https://github.com/juliusbrussee/caveman). Three registers: **artifact** (caveman — `progress.md`, the memo, `docs/`, subagent reports, verdicts), **instruction** (distilled English — skills and briefs are *executed*, so ambiguity costs more than it saves), **human** (caveman-lite). Security warnings, decision blocks, destructive-action text, code, paths and error strings are never compressed.
- **NEW `scripts/doc-budget.sh`** — deterministic cap enforcement, zero LLM tokens. Memo 25 lines (was 80), `AGENTS.md` 60 (was 150), entity pages 120, concept pages 150, and one line per task in `progress.md`.
- **The review block stopped pasting both reviewers' full output into `progress.md`** — a file that is re-read forever. It is applied and discarded; the compact block keeps the `**Verdict:**` line anchor `loop-metrics.sh` greps.
- **The re-fed iteration contract: 13,771 → 6,178 bytes.** It is re-fed *verbatim every iteration*, so this is the single largest recurring saving in the plugin.
- **NEW `references/layer-recipes.md`** — the per-layer build recipes, extracted so a build subagent reads ~2.9KB instead of loading the whole build-loop skill.
- Version-history prose was deleted from execution files (skills describe present behavior; this file owns history), duplicated rules were given single owners, and 8 design references were merged into one `design-rules.md`.
- `VERSIONS.md` itself: **45,402 → ~4,200 bytes**. Nothing reads it at runtime; git history holds the detail.

### Fixes

- **Fail-open safety bug in `scripts/loop-guard.sh`.** The open-checkpoint scan read `tail -60` of `progress.md`, so the safety property depended on how verbose the preceding entries were — a long review block appended after a `### Decision needed` pushed that checkpoint out of the window, the guard reported `state=working`, and the loop raced past a decision a human owed. The scan is now whole-file and fails **safe**: a checkpoint is open until a later `### Resolved — …` appears, so an uncleared block keeps the loop stopped.
- **`/do-it:status` read nothing.** It grepped `progress.md` for `^## \[`, a pattern the plugin never writes. Fixed to the headings actually emitted — and it is now a fixed-cost read instead of one that grows with the run.
- **`prd-generator` created `.ralph/`**, the pre-v0.2 directory name, immediately under an instruction to save to `.do-it/specs/`.
- **`/do-it:design --quick` was documented but unimplemented.** It is now the default fast path.
- **`commands/ralph.md` printed literal promise tags** in its Safety section while warning two paragraphs earlier never to print them — the hook cannot tell an example from a real signal.
- `dev_cmd` and `platforms` had `_meta.json` descriptions for behavior that did not exist ("scaffolding choice", "used by /do-it:status to suggest how to view UI"). Both are now real.

## Release index

| Version | Date | Headline |
| --- | --- | --- |
| 0.12.0 | 2026-08-07 | Safe config migration, mandatory F0 UI foundation, code-first delivery, per-band memo. |
| 0.11.1 | 2026-08-07 | Plugin-root hook path fix. |
| 0.11.0 | 2026-08-04 | First paint, parallel bands, caveman-terse artifacts. |
| 0.10.0 | 2026-07-28 | MVP cadence — mechanical gates every task, LLM judgment once per feature. Native `/do-it:loop` + `scripts/loop-guard.sh`, `scripts/security-check.sh`, wiki Pass replaces Ingest/Consolidate/Lint. |
| 0.9.1 | 2026-07-25 | Hardening — content-based no-progress hash, fail-safe pause disarm, wiki-lint loop actually wired, `**Verdict:**` metrics format mandated. |
| 0.9.0 | 2026-07-25 | The loop remembers — `loop-memo.md`, `retrospect` skill → `AGENTS.md` + `docs/concepts/lessons.md`, Stop-hook fail-safes, contract v0.5. |
| 0.8.0 | 2026-06-03 | The loop keeps building — task after task in one turn; the Stop hook becomes a backstop, not the engine. |
| 0.7.0 | 2026-06-03 | Configurable date-free branch names — `branch_template` + `scripts/branch-name.sh`. |
| 0.6.1 | 2026-06-03 | `PreToolUse` branch guard — one-branch-per-change enforced, not just instructed. |
| 0.6.0 | 2026-06-03 | One branch per change; features stack off each other. |
| 0.5.0 | 2026-06-03 | Auto-review inside the loop, grill-only stops, settings asked once at launch. |
| 0.4.3 | 2026-06-03 | Status line defaults to user scope; offered by `/do-it:do`. |
| 0.4.2 | 2026-06-03 | `/do-it:statusline` installer — plugins cannot ship a top-level `statusLine`. |
| 0.4.1 | 2026-06-03 | Live status line with the loop-liveness dot. |
| 0.4.0 | 2026-06-03 | In-session Ralph loop on the plugin's own Stop hook. |
| 0.3.2 | 2026-05-27 | Flat command namespace — commands invoke as `/do-it:<cmd>`. |
| 0.3.1 | 2026-05-27 | `worktrees` skill + expanded `_meta.json` (`references/meta-schema.md`). |
| 0.3.0 | 2026-05-27 | Designer-led UI-first — adapter pattern, layer tags, per-feature UI gate. |

## Where the current shape is documented

| Topic | Canonical file |
| --- | --- |
| Commands, workflow, quick start | `README.md` |
| `_meta.json` schema + migration | `scripts/meta-config.sh`, `references/meta-schema.md` |
| Layer tags + UI-first gate | `references/layer-ordering.md` |
| F0 foundation / warm preview | `references/first-paint.md`, `skills/design/SKILL.md` |
| Parallel bands + worktree safety | `references/parallel-loop.md` |
| Output style for every artifact | `references/voice.md` |
| Verdict semantics (PASS/REVISE/REJECT) | `skills/review-work/SKILL.md` |
| AGENTS.md admission threshold | `skills/retrospect/references/agents-md-template.md` |

## Loop stop signals

```
/do-it:loop   scripts/loop-guard.sh exit code: 0 working · 10 complete · 20 stop (blocked/stalled/ceiling)
/do-it:ralph  literal tokens grepped from the transcript by the Stop hook:
              <promise>COMPLETE</promise>   <promise>PAUSE</promise>
<!-- gate-passed: YYYY-MM-DD -->  written only by the UI-first gate (build-loop Step 4) or a /do-it:review PASS.
```

## Verification

```bash
bash -n hooks/stop-hook.sh statusline.sh
for s in scripts/*.sh hooks/*.sh; do bash -n "$s" || echo "FAIL $s"; done
```

# Do-it — package manifest & release index

> Nothing in the plugin reads this file at runtime; it exists for humans.
> Per-release detail for anything at 0.13 or below is in git history: `git log -p -- VERSIONS.md`.
> Component versions are the `version:` field of each `SKILL.md`; the plugin version is `.claude-plugin/plugin.json`.

## Plugin

<!-- ste:off -->

| Field    | Value                                                                                       |
| -------- | ------------------------------------------------------------------------------------------- |
| name     | `do-it`                                                                                     |
| version  | **0.14.0** (source of truth: `.claude-plugin/plugin.json`)                                  |
| author   | Flying Web Solutions ([flyingweb.ie](https://www.flyingweb.ie))                             |
| license  | MIT                                                                                          |
| keywords | prd, spec-driven, openspec, mvp, tdd, ralph, loop, autonomous, agentic, parallel, subagents, worktrees, ux, ui-first, first-paint, preview, adapter-pattern, design-system, llm-wiki, asd-ste100, simplified-technical-english, token-efficiency, brownfield, migration, react-native, expo, retrospective, memory, self-improving |

<!-- ste:on -->

## What's new in v0.14.0 — one voice, one stop report, fewer reviewers

Three changes. Each one removes a way the loop could waste your attention.

### 1. Every stop says why

`scripts/loop-guard.sh` always computed a good `reason=` and a good `next=`. Nothing made the loop print them.
The command files said "report them verbatim" and gave no template. The model could then paraphrase a stop,
summarize it, or say nothing. A stop the user cannot read is a stop the user cannot clear.

- The guard now prints **`exit_code=`** and **`stop_class=`** beside `reason=` and `next=`. The caller reads
  four lines and prints them. It guesses nothing. `stop_class` values: `blocked` · `rejected` · `empty` ·
  `ceiling` · `stalled` · `none`.
- The "no `.do-it/` directory" branch printed a `reason=` and no `next=`. It now prints the whole quartet.
- **NEW `skills/loop-runner/SKILL.md` § Stop report** holds two mandatory templates. Template 1 covers a stop
  the guard decided. Template 2 covers a stop the loop thread decided · a red gate twice on one task · a report
  that says REJECT · a `checkpoint:` slot that is not `NONE` · `review_mode: manual` at a green gate.
- `commands/loop.md` carries template 1 **inline** in the re-fed prompt, because a re-fed prompt cannot follow a
  file pointer.
- `hooks/stop-hook.sh` gained a `STOP_REPORT` helper. All seven of its exit paths now print three things · a
  headline · a `reason=` line · a `next=` line. That is the shape the native driver uses.
- Every PAUSE in `build-loop`, `iterate-fix`, and the Ralph contract points at the same two templates.

### 2. Fewer review agents, the same measurements

The deterministic scripts find more defects per token than any panel of models, and they cost seconds. So v0.14
cuts model opinions and keeps every measurement.

| Stage | Before | After |
| --- | --- | --- |
| A deep grill | 6 lenses + 1 refuter | **3 lenses + 1 refuter** |
| A feature review | 2 lenses + up to 6 refuters | **2 lenses**, refutation inline |
| A re-review after REVISE | 2 lenses + refuters, over the whole feature | **1 lens**, over the blocking tasks' diff |

- **The grill merges six attacks into three lenses.** `clarity` carries ambiguity and contradiction. `coverage`
  carries edge cases and acceptance sharpness. `shape` carries scope creep and right-sizing. Every hunt and
  every per-target column survives. A lens must run both of its attacks before it returns.
- **`refute_cap` defaults to 3, and the loop thread refutes inline.** It reads each `file:line` itself, under
  `review-refute.md` word for word. It dispatches a subagent only above 5 capped findings. A skeptic removes a
  false finding; it never finds a real one. Fewer skeptics raise the false-REVISE rate. They cannot lower the
  quality of the code.
- **NEW `review-work` Step 3d.** A REVISE names its blocking tasks, and the fix touches those tasks. The
  re-review covers `{fix-base}..HEAD` with one lens. It escalates to the full two-lens review when the fix
  touched a file outside the blocking tasks. A second REVISE still stops the loop for `/do-it:grill`.

**Nothing mechanical changed.** These stay mandatory at every cadence · the Iron Law and its failing test ·
`scripts/verify-report.sh` · `scripts/security-check.sh` · typecheck, lint, tests, `build_cmd` · the UI-first
gate and its screenshots · `security-check` findings never meeting a skeptic · `UNCERTAIN` never demoting a
finding.

### 3. One voice — ASD-STE100, and a script that enforces it

`references/voice.md` used to name three registers and a "caveman" style that drops articles and writes
fragments. Every file that an agent or a human reads is now in
[ASD-STE100 Simplified Technical English](https://www.asd-ste100.org/).

- **`references/voice.md` is a full rewrite.** Two classes replace the three registers. **SENTENCE** covers all
  prose, and it follows 13 STE rules · approved words · the active voice · the imperative · articles kept ·
  simple tenses · no `-ing` verb · 20 words in an instruction · one instruction per sentence · one word for one
  thing. **RECORD** covers the capped data lines. A RECORD is data, not English, so STE does not apply, and the
  token budget does not change.
- **NEW `references/ste-words.md`** holds the substitution list and the exemptions. Both `voice.md` and the
  script read it, so the list has one home.
- **NEW `scripts/ste-check.sh`** reports four classes · `word` · `length` · `passive` · `gerund`. It skips a
  fenced code block, an inline code span, a URL, a link target, the YAML frontmatter, a table delimiter row, a
  middot list, a `**Label:**` field line, and an `<!-- ste:off -->` region. It builds each word's inflections
  itself, so `ensure` also catches `ensures` and `ensuring`. Exit 0 is clean, and exit 1 lists the findings.
- **NEW `tests/ste-check.test.sh`** — 40 assertions.
- `scripts/doc-budget.sh` runs the voice gate over `docs/**` and `AGENTS.md`. An STE finding counts the same as
  an over-cap line.
- The acceptance test for the sweep: `scripts/ste-check.sh` over every Markdown file in the plugin exits 0.

### Schema

`_meta.json` stays at **0.7.0**. Only one default changed: `refute_cap` moved from 6 to 3. An explicit value in
an existing project still wins, so no migration runs.

### What was deliberately not built

- No new config flag for the review cut. A default change and a routing rule cost nothing to carry.
- No STE rewrite of `tests/*.test.sh` or of the internal shell comments. No agent reads them at runtime.
- No rewrite of the `progress.md` line format, the memo rows, or any fixed report block. A script reads those,
  and they are RECORDs.

## Release index

| Version | Date | Headline |
| --- | --- | --- |
| 0.14.0 | 2026-08-22 | Every stop states its reason. Fewer review agents at the same measurement. ASD-STE100 across the plugin, enforced by `scripts/ste-check.sh`. |
| 0.13.0 | 2026-08-10 | Verified edges — build reports re-derived from git, WCAG computed, review findings refuted. Opt-in model tiering. Optional dynamic workflows for three one-shot commands, never the loop. |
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
| Workflow dispatch rules + probe status | `references/workflow-dispatch.md` |
| The `--workflow` build band | `references/workflow-band.md` |
| Model tiers per layer | `references/model-tiers.md`, `agents/` |
| Report verification | `scripts/verify-report.sh`, `references/briefs/build-task.md` |
| Design system gate | `scripts/design-check.sh`, `skills/design/SKILL.md` |
| Output style for every artifact | `references/voice.md`, `references/ste-words.md` |
| The voice gate | `scripts/ste-check.sh`, `scripts/doc-budget.sh` |
| The stop report (both drivers) | `skills/loop-runner/SKILL.md` § Stop report |
| Verdict semantics (PASS/REVISE/REJECT) | `skills/review-work/SKILL.md` |
| AGENTS.md admission threshold | `skills/retrospect/references/agents-md-template.md` |

## Loop stop signals

```
/do-it:loop   scripts/loop-guard.sh exit code: 0 working · 10 complete · 20 stop (blocked/stalled/ceiling)
              every run prints exit_code= stop_class= reason= next=; the caller MUST print the last three
/do-it:ralph  literal tokens grepped from the transcript by the Stop hook:
              <promise>COMPLETE</promise>   <promise>PAUSE</promise>
<!-- gate-passed: YYYY-MM-DD -->  written only by the UI-first gate (build-loop Step 4) or a /do-it:review PASS.
```

## Verification

```bash
for s in scripts/*.sh hooks/*.sh tests/*.sh statusline.sh; do bash -n "$s" || echo "FAIL $s"; done
for t in tests/*.test.sh; do bash "$t" >/dev/null || echo "FAIL $t"; done
```

Six suites · `meta-config` · `verify-report` · `design-check` · `loop-guard-foundation` · `workflows` ·
`ste-check`. The `workflows` suite needs `node`, and it skips without it.

The voice gate runs over the whole plugin:

```bash
find . -name '*.md' -not -path './tests/*' -print0 | xargs -0 scripts/ste-check.sh
```

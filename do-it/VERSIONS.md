# Do-it — package manifest & release index

> Nothing in the plugin reads this file at runtime; it exists for humans.
> Per-release detail for anything ≤ 0.10 is in git history: `git log -p -- VERSIONS.md`.
> Component versions are the `version:` field of each `SKILL.md`; the plugin version is `.claude-plugin/plugin.json`.

## Plugin

| Field    | Value                                                                                       |
| -------- | ------------------------------------------------------------------------------------------- |
| name     | `do-it`                                                                                     |
| version  | **0.13.0** (source of truth: `.claude-plugin/plugin.json`)                                  |
| author   | Flying Web Solutions ([flyingweb.ie](https://www.flyingweb.ie))                             |
| license  | MIT                                                                                          |
| keywords | prd, spec-driven, openspec, mvp, tdd, ralph, loop, autonomous, agentic, parallel, subagents, worktrees, ux, ui-first, first-paint, preview, adapter-pattern, design-system, llm-wiki, caveman, token-efficiency, brownfield, migration, react-native, expo, retrospective, memory, self-improving |

## What's new in v0.13.0 — verified edges, tiered nodes, optional graphs

Read the plugin as a graph and the same defect appears three times: a node hands its output to the next node with **nothing checking that the output is true.** v0.13 is mostly about closing those three edges — and only secondarily about the dynamic-workflow tooling that prompted the review.

Most of what follows needs no Workflow tool at all. That is the finding, not a compromise.

### 1. The build report is now re-derived, not believed

`build-loop` called the report *"the only thing between a defect and the seven tasks built on top of it"* — and it was written by the agent being graded, parsed by eye from free text, with **the Iron Law enforced by nothing at all**.

- **NEW `scripts/verify-report.sh`** — zero agents, zero tokens. Asserts the claimed sha exists; that exactly **one** commit separates it from that task's base; that the diff contains a test file; and that `security-check.sh --range` is clean. Exit 1 is handled exactly as a red gate.
- **The base sha is per task, not per band.** A change's branch gains one commit per task, so one band-wide base would refute every task after the first. Captured at dispatch, one per task.
- The report block's ambiguous slots became **literal enums** (`pass|fail|skipped`, `clean|warn|blocking`), so Step 6 is a lookup rather than an interpretation. A missing or unparseable block is red.
- `--rerun-gates` (from the new `verify_reports`) re-runs typecheck/lint/tests. **Off by default** — it roughly doubles band wall clock on every green task, while the git assertions and the credential scan cost seconds and are always on.
- Honest about its limits, in the script's own output: *a test file in the diff is evidence of test-alongside, not proof of test-first.*
- Fixed: the brief said `ui-component / ui-wire` screenshot, `layer-recipes.md` and `build-loop` said `ui-foundation` too. Two against one; the brief was wrong.

### 2. Review findings survive the turn that produced them, and get refuted

A **shipped contradiction**: `iterate-fix` named the `### Review —` block as its issue list and ordered the fixer to work its issues BLOCKER → MAJOR → MINOR — while the recorded template contains only **counts**, and `review-work` explicitly discards the reviewer text. In the loop the fixer runs a later turn, possibly after compaction, so the findings were gone from disk *and* from context.

- **NEW sidecar** `.do-it/changes/<id>/review-<round>.json` — written once, read once, by the loop thread in the main tree. `progress.md` stays a counts-only summary; the `**Verdict:**` line anchor is untouched.
- **NEW `references/briefs/review-finding-block.md`** — the shared record both lenses emit. Gate words are a **closed enum**: a free-text gate field read by a `/fail|red|error/i` pattern matches the string `0 failures` and turns a green run into a REJECT.
- **NEW Step 2a — refute before folding.** A finding used to travel from *one model said so* straight to an unchecked box, a four-phase iterate cycle, a whole-feature re-review, and on round two a PAUSE plus a human-attended grill. Now the verdict-changing ones meet a read-only skeptic first (`references/briefs/review-refute.md`).
  - `security-check` findings **bypass refutation entirely** and are always confirmed — a model must not talk a leaked credential out of a verdict. Fail-closed on a missing `src:` marker.
  - MINORs are never refuted; they cannot change the verdict.
  - `REFUTED` requires a **named** mitigation with a location. "Seems unlikely" is `UNCERTAIN`.
  - **`UNCERTAIN` never demotes.** Unmitigated means BLOCKER; demoting on confusion is how a real security finding gets waved through as PASS. Security-shaped claims are non-demotable in every case.
  - `refute_cap` (default 6) **limits spend, never severity** — findings past it keep their filed severity and the unrefuted count is logged.
- Thresholds are unchanged; they now apply to confirmed-plus-unrefuted findings. **`scripts/loop-metrics.sh` pass rate will shift upward on the first run after adoption. That is not a quality improvement — it is a change in what a verdict means.** Mark the adoption boundary in `progress.md` so a later retrospective does not read the jump as progress.

### 3. WCAG AA is computed, not asserted

The design skill demanded *"every text-on-surface pair verified WCAG AA before saving"*, listed *"an audit PASS without computed contrast ratios"* as an anti-pattern — and `scripts/` contained nothing that computed a ratio. Roughly 40 hex pairs across light and dark were verified by model assertion.

- **NEW `scripts/design-check.sh`** — sRGB linearization, relative luminance, per-pair ratios, over both the light and `darkMode` trees. Plus the 4px spacing grid, the radius scale, required key paths, and the type/colour budgets. `jq` is hard-required: a contrast gate that can silently skip restores the false PASS it exists to prevent.
- The gate runs **before** `tokens.json` is written. Failure re-dispatches only the color subagent with the computed ratios pasted in, twice at most.
- Its first run on a hand-built fixture caught a pair at **4.47:1**, and a second at **4.34:1 against the off-white subtle surface** that cleared 4.5:1 against pure white. Neither is distinguishable by reading hex.
- `darkMode` is asserted over the **color subtree only**. Typography and spacing have no dark variant, and demanding one would fail every valid file.
- The canonical `tokens.json` shape is now written down, so the generator and the gate cannot drift.

### 4. Model tiering — opt-in, and only downward

`Task` exposes `subagent_type`; `agent()` exposes `agentType`. One set of plugin-shipped definitions therefore serves both dispatch paths, so tiering survives when the Workflow tool is absent.

- **NEW `agents/builder.md`, `builder-cheap.md`, `builder-deep.md`** — thin by design: build discipline stays in the brief and the recipes, and a second copy here would rot.
- **NEW `references/model-tiers.md`.** Shipped defaults move cost in **one direction**: `ui-types` and `ui-fixtures` run cheap because they are verified by a command, not by reading. Everything else inherits the session model. `builder-deep` is reachable only through `_meta.json.model_tiers`.
- No opus defaults anywhere. A plugin update must not silently change what a user's migrations cost.
- `effort` is honoured **only** on the Workflow path — an agent definition has no `effort:` key — so no default tier here is justified by effort.

### 5. Two more fan-outs that were serial only by accident

- **`/do-it:grill --deep`** now runs its six attacks as **six lenses in one message**, then one refuter that must **quote the artifact text answering a finding** before it may drop it. The dominant false positive in spec grilling is a finding whose answer sits in a section that lens did not read. Only kept findings reach `AskUserQuestion`. `commands/grill.md` had no `Task` in its allowed-tools, so the command physically could not fan out. The default first-PRD fast path is untouched: it rations **human interrupts**, not tokens.
- **`/do-it:prd` on a clone URL** reads pricing, docs, changelog and help — not just the landing page — in one read-only band, tagging every feature `observed | claimed | inferred`. §7.1 becomes every change folder's `tasks.md`; building it out of hero copy is how a project inherits marketing language as its backlog. Origin-locked, one round, nothing written by a subagent.

### 6. Dynamic workflows — an optional accelerator, never the loop

Do-it already fanned out. What it lacked was **contracts on the edges**. Three one-shot commands can now dispatch a plugin-shipped orchestration script, and only where `opts.schema` or `opts.model` buys something the `Task` path cannot:

| Script | What is genuinely new |
| --- | --- |
| `workflows/map-codebase.js` | "return ONLY `{files, line_counts}`" stops being a promise in prose. That promise is what makes *"the orchestrator never reads the mapped documents"* true, and nothing enforced it. Plus `CONCERNS.md` deep, manifest-reading focuses cheap. |
| `workflows/retrospect.js` | the AGENTS.md admission threshold's criterion (b) is **comparative across the candidate set**, and one serial agent grading candidates in isolation is exactly the machine that produces the skill's own named anti-pattern. |
| `workflows/build-band.js` | the report edge carries a schema; each task runs on its layer's tier. Opt-in behind `--workflow`. |

**The invariant, stated three ways because each reason is sufficient alone:** under the Ralph Stop hook a background run has nothing to await into, so the guard reads an unchanged repo and the no-progress breaker trips on a band that is building fine; under `/do-it:loop` nothing on disk records a band in flight, so the next iteration dispatches a **second concurrent band into the same worktree**; and a background promoter writing `AGENTS.md` while the loop thread writes bookkeeping is a direct hit on the single-writer rule.

- **NEW `references/workflow-dispatch.md`** — packaging (`scriptPath`, absolute, resolved by the command thread — a plugin cannot write into `.claude/workflows/`), the no-clock rule, prompts-before-dispatch, allowed-tools, background semantics, the invariant, and the degrade contract.
- **NEW `workflows/probe.js`** — the precondition, run once per host. Verified 2026-08-10: a `scriptPath` outside the project root is accepted, `args` round-trips intact, and **subagents run in the project root, not the script's directory**.
- `isolation: 'worktree'` is **never** used. Workflow's worktree is fresh, temporary, and auto-removed if unchanged; Do-it needs a named branch-pinned tree whose commits survive to archive.
- **NEW `tests/workflows.test.sh`** — the plugin ships JavaScript now. A workflow body runs inside an async wrapper, so a bare `node --check` rejects legal top-level `await`/`return`; the harness reproduces the real wrapper, then asserts the `meta` literal, that `meta.phases` matches the `phase()` calls, and that no script reaches for a clock, randomness, `require`, or the filesystem.

### Schema 0.7.0

`verify_reports` (bool, `false`), `refute_cap` (int, `6`), `model_tiers` (object, `{}`). Deliberately **not** added: `orchestrator` and `workflow_max_agents` — nothing reads them, workflow availability is probed per session rather than persisted, and shipping inert config for a topology that may not exist is the complexity this release spent its verifier budget rejecting.

`/do-it:config` now warns, in plain English, that an older Do-it build reading a 0.7.0 file hits `EX_FUTURE` on every `resolve` — and that `loop-guard.sh` swallows it silently, losing both `no_progress_limit` and F0-required detection.

### What was deliberately not built

16 of 30 proposals were killed by adversarial verifiers before implementation. Notable rejections: replacing the authored report block with fenced JSON (more tokens on an edge the parent pays for verbatim, and exactly as unvalidated on the Task path); an agent to run the four report assertions (they are four shell commands); a `sources >= 2` corroboration route into `AGENTS.md` (a policy change smuggled into a plumbing filter); widening the design fan-out to five with a subagent writing `foundation.json` (a subagent writing `.do-it/**`); a frontier-crawling PRD recon with a `.do-it/specs/` sidecar; and a red-gate-to-REJECT escalation that would have added a halt-the-run failure mode dressed as plumbing.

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
for s in scripts/*.sh hooks/*.sh tests/*.sh statusline.sh; do bash -n "$s" || echo "FAIL $s"; done
for t in tests/*.test.sh; do bash "$t" >/dev/null || echo "FAIL $t"; done
```

Five suites: `meta-config`, `verify-report`, `design-check`, `loop-guard-foundation`, `workflows`. The last one needs `node` and skips without it.

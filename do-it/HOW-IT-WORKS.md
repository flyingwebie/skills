# Your Coding Agent Doesn't Know When to Stop

### Three failures kill every "build me an MVP" run. Do-it fixes them with files on disk, arithmetic instead of assertions, and an exit code.

![Do-it: spec-driven MVP builder for Claude Code and Codex CLI](./assets/feature-image.png)

---

Everyone has now had the same afternoon.

You point a coding agent at an idea. The first hour is genuinely thrilling. Scaffolding appears, components render, tests get written. Somewhere in the second hour it starts re-explaining a decision it already made. By the third it has quietly stopped running the test suite and started saying "tests should pass." By the fourth you are reading a diff you don't recognise, in a repo you no longer trust, wondering whether it would have been faster to type it yourself.

It usually would have been.

The interesting part is that this is not a model problem. Models got dramatically better and the afternoon stayed the same. It's a **harness** problem: everything around the model that decides what it remembers, what it checks, and when it is allowed to say it's done.

Do-it is an attempt at that harness. It's a plugin for Claude Code and Codex CLI, it's MIT-licensed, and it exists because three specific things break in every long agent run.

---

## Failure one: it forgets

An agent's memory is its context window, and a context window is a bucket with a hole in it. Twenty iterations into a build, the reasoning from iteration three is gone. So the agent re-derives it, differently. Two files now disagree about how auth works, and neither of them is wrong on its own terms.

The fix isn't a bigger window. It's not putting the state in the window at all.

Do-it keeps everything on disk, in one directory:

```
.do-it/
├── specs/          _meta.json · prd.md · <domain>/spec.md   ← source of truth
├── changes/        one folder per feature: proposal, tasks, spec delta
├── progress.md     append-only log, one line per task
└── loop-memo.md    rolling working memory, capped at 25 lines
```

The memo is the load-bearing piece and the smallest. It's rewritten once per band and capped at 25 lines by a script, not by good intentions. That cap is the whole trick: you can `/clear` the conversation mid-project, walk away for a week, come back, and the loop reads one short file and knows exactly where it was.

There is a related idea here that took a while to earn. Tokens written are tokens **re-read**. `progress.md` and the memo come back on every future iteration, forever. So Do-it enforces a compressed register on artifacts:

```
- 05-29 F2/T3 ui-component BoardGameList — 4f a1b2c3d 47t ✓
```

Thirty-seven tokens of prose became twelve. Same facts, and every future iteration pays the smaller bill. Security warnings and human decision blocks are explicitly exempt. Those get written long, because a misread there costs more than the tokens ever could.

---

## Failure two: it grades its own homework

This is the one that actually hurts.

A subagent finishes a task and reports back: tests pass, typecheck clean, committed as `a1b2c3d`. The orchestrating agent reads that, ticks the box, and builds the next seven tasks on top.

Nobody checked. The agent producing the report is the agent being evaluated, the report is free text, and "the tests pass" is a claim about the world made by something with no particular incentive to be right about it.

Do-it's answer is boring and it works: **if a claim can be checked by a script, it is not allowed to be a judgment.**

```bash
scripts/verify-report.sh --cwd <worktree> --base <sha> --commit <sha>
```

That runs after every single task, costs zero tokens, and re-derives the report from git itself:

- the claimed commit **exists**
- **exactly one** commit separates it from that task's base (one task, one commit)
- the diff **contains a test file**
- `security-check.sh --range` over that range is clean

A refutation is treated exactly like a red gate: the box doesn't get ticked, and the fixer goes after the root cause.

Note what it says about itself when it passes:

> a test file in the diff is evidence of test-alongside, not proof of test-first

That line is in the script's own output on purpose. A gate that overclaims what it proved is worse than no gate, because you stop looking.

The same principle killed a second piece of theatre. Do-it's design skill demanded that "every text-on-surface pair is verified WCAG AA before saving," and listed *"an audit PASS without computed contrast ratios"* as an explicit anti-pattern, while nothing in the repo computed a ratio. Roughly forty hex pairs were being checked by a language model looking at them.

Contrast is arithmetic on hex. It's the single worst thing to ask a model for and the easiest thing for twenty lines of `jq`. So now `scripts/design-check.sh` computes sRGB linearisation, relative luminance and every pair ratio across both the light and dark token trees.

The first time it ran against a hand-built palette it caught a pair at **4.47:1**, under the 4.5:1 threshold by three hundredths. Then a second one at **4.34:1**, from a colour that comfortably cleared 4.5:1 against pure white but failed against the slightly off-white "subtle" surface.

No human and no model reads that off two hex codes. That's the category of check that should never have been a judgment in the first place.

![What checks what: mechanical checks every task, model judgment once per feature](./assets/verification.png)

The general shape: **verify continuously, judge once.** Deterministic checks are nearly free, so they run on every task. Model judgment is expensive and fallible, so it runs once per feature. Even then, any finding that would change the verdict has to survive a read-only skeptic that must name a *specific* mitigation, with a file and a line, before the finding can be dropped.

That last piece matters more than it sounds. Before it existed, one reviewer saying "this looks like an authorization bug" would uncheck a task box, trigger a four-phase fix cycle, force a re-review of the whole feature, and on the second round pause the run for a human. All from a single unverified claim. Now it costs one cheap read-only agent to check first, and findings from the deterministic credential scanner bypass the skeptic entirely, because a model must never be able to talk a leaked key out of the verdict.

---

## Failure three: it never stops, or stops on a feeling

"I believe that satisfies the requirements" is not a completion criterion. Neither is running until you get bored and hit Ctrl-C.

Do-it's autonomous mode has a stop condition that is a shell script:

```bash
scripts/loop-guard.sh check --root .
#   exit 0  → keep going
#   exit 10 → complete
#   exit 20 → blocked / stalled / ceiling
```

The guard reads real state off disk: open changes, unchecked tasks, gate markers, the last verdict, PRD features with no change folder, and a content-sensitive hash of the repo. Then it returns a number. The loop obeys the number. The model does not get a vote on whether it's finished.

The same script owns the iteration ceiling and a no-progress breaker: if the repo content hash doesn't move for N iterations, the run stops, because an agent going in circles is indistinguishable from an agent working until you check the hash.

And when something genuinely needs a human, the loop writes a `### Decision needed` block in plain, uncompressed English and stops. The guard scans the whole file and treats that block as open until someone appends `### Resolved`. You can't accidentally race past a decision you owe it.

---

## How it works, in simple words

*This section is written in [ASD-STE100 Simplified Technical English](https://www.asd-ste100.org/): short sentences, active voice, one idea per sentence, and the same word for the same thing every time. It is the standard aircraft manuals use. If the sections above were dense, start here.*

### The problem

An AI agent writes software for you. The agent has a memory. The memory is small.

After many steps, the agent forgets the first steps. Then the agent makes new decisions. The new decisions do not agree with the old decisions.

The agent also writes a report about its own work. The report can be wrong. No person and no program reads the report again to check it.

The agent does not know when the work is complete. The agent can stop too soon. The agent can also continue for a long time and do no useful work.

### The solution

Do-it is a plugin. You install the plugin in Claude Code or in Codex CLI. The plugin adds new commands.

Do-it keeps all project data in files. The files are on your disk, in one directory with the name `.do-it/`. The agent reads these files at the start of each step. Thus the agent does not need a large memory.

Do-it also uses small programs to check the work. These programs are scripts. A script gives the same result every time. A script does not make a judgment.

### The steps

1. Write the requirements. Use the command `/do-it:prd`.
2. Find the problems in the requirements. Use the command `/do-it:grill`. Six agents look for different problems at the same time.
3. Make the design. Use the command `/do-it:design`. A script calculates the colour contrast. The script refuses a colour pair that is too weak.
4. Build the software. Use the command `/do-it:build`. You see the application on the screen after the first step.
5. To do steps 1 to 4 again and again without you, use the command `/do-it:loop`.

### The rules for each task

The agent must write a test first. The test must fail. Then the agent writes the code. Then the test must pass.

After each task, a script reads the git history. The script checks three facts:

- The commit exists.
- The task made only one commit.
- The commit contains a test file.

If one check fails, the task is not complete. The agent must find the cause. Then the agent must correct the cause.

### The rule for the end

One script decides when the work is complete. The name of the script is `scripts/loop-guard.sh`. The script reads the project files. Then the script gives one of three results.

| Result | Action |
| --- | --- |
| `0` | Continue the work. |
| `10` | Stop. The work is complete. |
| `20` | Stop. A person must look at the problem. |

The agent follows the result. The agent cannot say that the work is complete.

### When Do-it asks you

Do-it stops and asks you in three conditions:

- The requirements are not clear.
- A review finds a serious problem.
- An operation can delete data.

In all other conditions, Do-it continues without you.

---

## What a run actually looks like

![How Do-it builds: the delivery loop](./assets/workflow.png)

```
/do-it:prd https://notion.so MyNotes
```

Given a URL, it doesn't just fetch the landing page. It reads pricing, docs, changelog and help centre in one parallel pass, and tags every feature it found as `observed`, `claimed`, or `inferred`. That tag exists because the PRD's feature list becomes every future task list, and a landing page is marketing, not a spec. Seeing which features are only *claimed* lets you fix the backlog in thirty seconds instead of discovering it in week three.

```
/do-it:grill
```

Six adversarial lenses attack the spec at once: ambiguity, contradictions, edge cases, scope creep, right-sizing, acceptance sharpness. Then a refuter has to **quote the text in the artifact that already answers a finding** before it's allowed to drop it, because the most common false positive in spec review is a complaint whose answer is three sections further down. Only survivors become questions for you.

```
/do-it:design  →  /do-it:build
```

Here's the part people notice first: **the running app appears in build iteration 1.** Not after five tasks. The `F0-foundation` change scaffolds a real shell, smoke-tests that it boots, starts a dev preview, screenshots it, and shows you.

That preview then stays warm for the entire run. Every UI task screenshots itself against it. A component that compiles but renders a blank screen is a **failed gate** on the task that built it, not a discovery three tasks later when you finally look.

```
/do-it:loop 20
```

Walk away.

---

## Going wide without corrupting the repo

![Parallel bands: subagents write code, the loop thread writes bookkeeping](./assets/parallel-bands.png)

Each iteration dispatches a **band**: several subagents in one message, building different features at once. One rule makes that safe:

```
Subagents write CODE. The loop thread writes BOOKKEEPING.
```

A build subagent touches source, tests, its own commit and its own screenshot, inside **its own git worktree**. It never writes shared state. The loop thread verifies every report and rewrites the shared files once per band.

This isn't fussiness, and the reason is genuinely counterintuitive. `git worktree add` shares the *repository*, not the *working tree*. So `.do-it/` is a **separate, diverging copy** in every worktree. Two subagents ticking boxes in "the same" `tasks.md` are ticking two different files, and one branch's copy silently wins at merge, with no conflict, no warning, and a task list that's quietly wrong.

There's a second reason, and it's worse. In a shared tree the gates *lie*: `typecheck`, `lint`, `test` and the credential scanner all scan the whole tree, so each worker's "green" includes its siblings' half-finished edits. Isolated worktrees are what make a per-worker green mean anything at all.

---

## Who this is for

**Use it if you're building an MVP with an agent and you've been burned.** If you've ever merged a branch an agent swore was tested, or watched a loop spin for forty minutes on nothing, the machinery here is aimed directly at you.

**Use it if you work in bursts.** State on disk means an interrupted project is a resumable project. `/do-it:status` briefs you cold.

**Use it on brownfield code.** `/do-it:map` walks an existing repo into a structured context map with parallel subagents, and migrates GSD, Superpowers or older Ralph layouts if it finds them.

**Use it if you're design-led.** Set `frontend_first: true` and backend work is blocked until the UI passes its gate, with no throwaway prototypes. Components import from a hook; the hook points at fixtures on day one and the real API on day N, and nothing above the hook changes.

**Skip it for a one-file script.** The ceremony costs more than the task. Skip it if you don't want TDD, because the Iron Law is not negotiable and half the guarantees evaporate without it. And skip it if you want an agent that never asks you anything. Do-it deliberately stops at grill, at ambiguity, and before anything destructive.

---

## The honest part

Do-it is opinionated in ways that will annoy some people.

It will delete code you wrote before the test. It will refuse to archive a feature that reviewed REVISE. It will stop and ask rather than guess on a data-loss migration. It writes its own logs in a compressed register that looks strange the first time you read it.

Those aren't accidents; they're the load-bearing parts. Every one of them exists because the alternative failed in a real run.

It's also not magic. It won't rescue a bad idea, and a model that can't build your feature won't build it with better bookkeeping. What it does is stop you losing a good idea to the middle of a run: the part where context rolls over, claims go unchecked, and nobody can say whether the thing is done.

---

## Getting started

```bash
claude plugin marketplace add flyingwebie/skills
claude plugin install do-it
```

Then:

```
/do-it:prd     # or /do-it:map on an existing codebase
/do-it:grill
/do-it:design
/do-it:loop 20
```

Codex CLI users get the same workflows as `$do-it build`, `$do-it loop`, and so on.

Do-it is distilled from eight systems that solved pieces of this before it: the TDD Iron Law and subagent discipline from **obra/superpowers**; adversarial grilling from **mattpocock/skills**; the in-session loop from **ralph-wiggum** and the prompt-as-program discipline from **snarktank/ralph**; the `specs/` + `changes/` model from **Fission-AI/OpenSpec**; parallel codebase mapping from **gsd-build**; behavioural personas and a11y rigour from **owl-listener/designer-skills**; the LLM-owned wiki from **Karpathy**; and the compressed voice from **caveman**.

The best idea in it isn't any single one of those. It's the boring one underneath: **anything a script can check should never be something a model asserts.**

---

*Do-it is MIT-licensed and built by [Flying Web Solutions](https://flyingweb.ie). Issues and PRs welcome.*

---

<!-- ============================================================
     PUBLISHING NOTES - delete this whole block before publishing
     ============================================================ -->

## Publishing notes (not part of the article)

**Suggested title:** Your Coding Agent Doesn't Know When to Stop
**Alternates:** *The Three Ways Every AI Coding Agent Fails* · *Anything a Script Can Check Should Never Be a Judgment*

**Subtitle:** Three failures kill every "build me an MVP" run. Do-it fixes them with files on disk, arithmetic instead of assertions, and an exit code.

**Tags (Medium allows 5):** `AI` · `Programming` · `Software Development` · `Developer Tools` · `Open Source`

### Em dashes

The article body is free of em dashes, with **one deliberate exception**:

```
- 05-29 F2/T3 ui-component BoardGameList — 4f a1b2c3d 47t ✓
```

That line is do-it's real `progress.md` output format, and the em dash is part of the format the plugin writes and `loop-metrics.sh` reads. Changing it would misrepresent the tool. Leave it.

### Images

Medium does not accept SVG uploads. Upload the PNGs; the SVGs in `assets/` are the editable source. Regenerate the PNGs any time with:

```bash
./assets/render-png.sh            # all four, 2x
SCALE=3 ./assets/render-png.sh    # if you want more resolution
```

| Position in article | File | Rendered size |
| --- | --- | --- |
| Feature image (top) | `assets/feature-image.png` | 2400 × 1260 |
| After "grades its own homework" | `assets/verification.png` | 2800 × 1900 |
| Opening "What a run actually looks like" | `assets/workflow.png` | 2800 × 1500 |
| Opening "Going wide without corrupting the repo" | `assets/parallel-bands.png` | 2800 × 1800 |

`assets/feature-image-alt.png` is a second, plainer hero (pipeline strip plus three stat callouts) if the terminal treatment is too dark for the publication.

The feature image is 1200×630 at 1×, the standard OG-card ratio, so it also works as the social preview.

**Alt text** is already written into each Markdown image tag. Keep it: Medium exposes it to screen readers and it is the only description a text-only reader gets.

### Before publishing, re-check these three claims

They are specific enough to be worth re-verifying against the repo at publish time:

- the version number (`v0.13.0`) in the body and in every image's credit line;
- the marketplace path `flyingwebie/skills`;
- the contrast figures (4.47:1 and 4.34:1). These came from a real `design-check.sh` run against the test fixture and should not be rounded or restated.

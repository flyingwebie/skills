# Your Coding Agent Doesn't Know When to Stop

### Three failures kill every "build me an MVP" run. Do-it fixes them with files on disk, arithmetic instead of assertions, and an exit code.

![Do-it: spec-driven MVP builder for Claude Code and Codex CLI](./assets/feature-image.png)

---

Everyone has now had the same afternoon.

You point a coding agent at an idea. The first hour thrills you. Scaffolding appears. Components render. Tests get written. Somewhere in the second hour the agent explains a decision it already made. By the third hour it has quietly stopped running the test suite, and it says "tests should pass". By the fourth hour you read a diff you do not recognise, in a repo you no longer trust. You wonder whether you could have typed it faster yourself.

It usually would have been.

The interesting part: this is not a model problem. Models got much better, and the afternoon stayed the same. It is a **harness** problem. The harness is everything around the model that decides three things · what it remembers · what it checks · when it may say it finished.

Do-it is one try at that harness. It is a plugin for Claude Code and Codex CLI. It carries the MIT licence. It exists because three specific things break in every long agent run.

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

The memo carries the load, and it is the smallest file. The loop rewrites it once per band. A script caps it at 25 lines, and good intentions do not. That cap is the whole trick. You can `/clear` the conversation mid-project, walk away for a week, and come back. The loop reads one short file, and it knows exactly where it was.

There is a related idea here that took a while to earn. Tokens written are tokens **re-read**. `progress.md` and the memo come back on every future iteration, forever. So Do-it enforces a compressed register on artifacts:

```
- 05-29 F2/T3 ui-component BoardGameList — 4f a1b2c3d 47t ✓
```

Thirty-seven tokens of prose became twelve. Same facts, and every future iteration pays the smaller bill. Security warnings and human decision blocks are explicitly exempt. Those get written long, because a misread there costs more than the tokens ever could.

---

## Failure two: it grades its own homework

This is the one that actually hurts.

A subagent finishes a task and reports back: tests pass, typecheck clean, committed as `a1b2c3d`. The orchestrating agent reads that, ticks the box, and builds the next seven tasks on top.

Nobody checked. The agent that produces the report is the agent under evaluation. The report is free text. "The tests pass" is a claim about the world. The thing that made it has no strong reason to be right.

Do-it's answer is boring, and it works. **A claim a script can check is never a judgment.**

```bash
scripts/verify-report.sh --cwd <worktree> --base <sha> --commit <sha>
```

That runs after every single task, costs zero tokens, and re-derives the report from git itself:

- the claimed commit **exists**
- **exactly one** commit separates it from that task's base (one task, one commit)
- the diff **contains a test file**
- `security-check.sh --range` over that range is clean

A refutation counts as a red gate. Nobody ticks the box, and the fixer goes after the root cause.

Note what it says about itself when it passes:

> a test file in the diff is evidence of test-alongside, not proof of test-first

That line is in the script's own output on purpose. A gate that overclaims what it proved is worse than no gate, because you stop looking.

The same principle killed a second piece of theatre. Do-it's design skill demanded a WCAG AA check on every text-on-surface pair before a save. It listed *"an audit PASS without computed contrast ratios"* as an explicit anti-pattern. Meanwhile nothing in the repo computed a ratio. A language model looked at about forty hex pairs and judged them by eye.

Contrast is arithmetic on hex. It's the single worst thing to ask a model for and the easiest thing for twenty lines of `jq`. So now `scripts/design-check.sh` computes sRGB linearisation, relative luminance and every pair ratio across both the light and dark token trees.

It ran against a hand-built palette for the first time. It caught a pair at **4.47:1**, three hundredths under the 4.5:1 threshold. Then it caught a second at **4.34:1**. That colour cleared 4.5:1 against pure white with room to spare. It failed against the slightly off-white "subtle" surface.

No human and no model reads that off two hex codes. That's the category of check that should never have been a judgment in the first place.

![What checks what: mechanical checks every task, model judgment once per feature](./assets/verification.png)

The general shape: **check continuously, judge once.** A deterministic check costs almost nothing, so it runs on every task. Model judgment costs a lot and it fails sometimes, so it runs once per feature. Even then, a finding that would change the verdict must survive a read-only skeptic. That skeptic must name a *specific* mitigation, with a file and a line, before it may drop the finding.

That last piece matters more than it sounds. Before it existed, one reviewer could say "this looks like an authorization bug". That unchecked a task box. It triggered a four-phase fix cycle. It forced a re-review of the whole feature. On the second round it paused the run for a human. All of that came from one unchecked claim. Now the loop thread checks the claim first, inline, at three findings or fewer. A finding from the deterministic credential scanner skips the skeptic completely. No model may ever talk a leaked key out of the verdict.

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

The guard reads the real state off the disk · open changes · unchecked tasks · gate markers · the last verdict · PRD features with no change folder · a content-sensitive hash of the repo. Then it returns a number. The loop obeys that number. The model gets no vote on whether the work is finished.

The same script owns the iteration ceiling and a no-progress breaker. When the repo content hash does not move for N iterations, the run stops. An agent that goes in circles looks the same as an agent that works, until you check the hash.

And when something genuinely needs a human, the loop writes a `### Decision needed` block in plain, uncompressed English and stops. The guard scans the whole file and treats that block as open until someone appends `### Resolved`. You can't accidentally race past a decision you owe it.

---

## How it works, in simple words

*The whole of this document, and the whole of Do-it, uses [ASD-STE100 Simplified Technical English](https://www.asd-ste100.org/) · short sentences · the active voice · one idea in one sentence · the same word for the same thing every time. Aircraft manuals use this standard. `scripts/ste-check.sh` enforces it. This section restates the mechanism in the shortest form.*

### The problem

An AI agent writes software for you. The agent has a memory. The memory is small.

After many steps, the agent forgets the first steps. Then the agent makes new decisions. The new decisions do not agree with the old decisions.

The agent also writes a report about its own work. The report can be wrong. No person and no program reads the report again to check it.

The agent does not know when the work is complete. The agent can stop too soon. The agent can also continue for a long time and do no useful work.

### The solution

Do-it is a plugin. You install the plugin in Claude Code or in Codex CLI. The plugin adds new commands.

Do-it keeps all project data in files. The files are on your disk, in one directory with the name `.do-it/`. The agent reads these files at the start of each step. The agent needs no large memory.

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

With a URL, it fetches more than the landing page. It reads the pricing, the docs, the changelog, and the help centre, in one parallel pass. It tags each feature it found as `observed`, `claimed`, or `inferred`. That tag exists for one reason. The PRD's feature list becomes every future task list, and a landing page is marketing, not a spec. When you see which features are only *claimed*, you fix the backlog in thirty seconds. Otherwise you discover the gap in week three.

```
/do-it:grill
```

Three adversarial lenses carry six attacks against the spec at once · `clarity` (ambiguity, contradiction) · `coverage` (edge cases, acceptance sharpness) · `shape` (scope creep, right-sizing). Then a refuter must **quote the text in the artifact that already answers a finding** before it may drop that finding. One false positive dominates a spec review: a complaint whose answer sits three sections further down. Only a survivor becomes a question for you.

```
/do-it:design  →  /do-it:build
```

Here's the part people notice first: **the running app appears in build iteration 1.** Not after five tasks. The `F0-foundation` change scaffolds a real shell, smoke-tests that it boots, starts a dev preview, screenshots it, and shows you.

That preview then stays warm for the whole run. Every UI task screenshots itself against it. A component that compiles and renders a blank screen is a **failed gate** on the task that built it. It is not a discovery three tasks later, when you finally look.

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

A build subagent touches the source, the tests, its own commit, and its own screenshot, inside **its own git worktree**. It never writes shared state. The loop thread checks every report, and it rewrites the shared files once per band.

This is not fussiness, and the reason surprises people. `git worktree add` shares the *repository*, not the *working tree*. `.do-it/` is a **separate, diverging copy** in every worktree. Two subagents that tick a box in "the same" `tasks.md` tick two different files. At the merge, one branch's copy quietly wins · no conflict · no warning · a task list that is quietly wrong.

There is a second reason, and it is worse. In a shared tree the gates *lie*. `typecheck`, `lint`, `test`, and the credential scanner all scan the whole tree. Each worker's "green" covers its siblings' half-finished edits too. An isolated worktree is what makes a per-worker green mean anything.

---

## Who this is for

**Use it when you build an MVP with an agent, and it burned you before.** Did you ever merge a branch an agent swore it tested? Did you ever watch a loop spin for forty minutes on nothing? The machinery here aims at you.

**Use it if you work in bursts.** State on disk means an interrupted project is a resumable project. `/do-it:status` briefs you cold.

**Use it on brownfield code.** `/do-it:map` walks an existing repo into a structured context map, with parallel subagents. It also migrates a GSD, Superpowers, or older Ralph layout when it finds one.

**Use it when you are design-led.** Set `frontend_first: true`. The backend work then waits until the UI passes its gate, and you build no throwaway prototype. A component imports from a hook. The hook points at fixtures on day one, and at the real API on day N. Nothing above the hook changes.

**Skip it for a one-file script.** The ceremony costs more than the task. Skip it when you do not want TDD, because the Iron Law is not negotiable, and half the guarantees go without it. Skip it when you want an agent that never asks you anything. Do-it stops on purpose · at the grill · at an ambiguity · before anything destructive.

---

## The honest part

Do-it is opinionated in ways that will annoy some people.

It will delete code you wrote before the test. It will refuse to archive a feature that reviewed REVISE. It will stop and ask rather than guess on a data-loss migration. It writes its own logs in a compressed register that looks strange the first time you read it.

Those aren't accidents; they're the load-bearing parts. Every one of them exists because the alternative failed in a real run.

It is also not magic. It does not rescue a bad idea. A model that cannot build your feature does not build it with better bookkeeping. What it does is stop you from losing a good idea in the middle of a run. In that part the context rolls over, nobody checks a claim, and nobody can say whether the thing works.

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

Do-it distils eight systems that solved pieces of this first · the TDD Iron Law and the subagent discipline from **obra/superpowers** · adversarial grilling from **mattpocock/skills** · the in-session loop from **ralph-wiggum** · the prompt-as-program discipline from **snarktank/ralph** · the `specs/` and `changes/` model from **Fission-AI/OpenSpec** · parallel codebase mapping from **gsd-build** · behavioural personas and accessibility rigour from **owl-listener/designer-skills** · the LLM-owned wiki from **Karpathy** · the compression behind the RECORD class from **caveman**.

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

That line is Do-it's real `progress.md` output format. The em dash is part of the format the plugin writes and `loop-metrics.sh` reads. A change to it would misrepresent the tool. Leave it.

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

`assets/feature-image-alt.png` is a second, plainer hero: a pipeline strip plus three stat callouts. Use it when the terminal treatment is too dark for the publication.

The feature image is 1200×630 at 1×, the standard OG-card ratio, so it also works as the social preview.

**Alt text** is already written into each Markdown image tag. Keep it: Medium exposes it to screen readers and it is the only description a text-only reader gets.

### Before publishing, re-check these three claims

They are specific enough to be worth re-verifying against the repo at publish time:

- the version number (`v0.13.0`) in the body and in every image's credit line;
- the marketplace path `flyingwebie/skills`;
- the contrast figures (4.47:1 and 4.34:1). These came from a real `design-check.sh` run against the test fixture and should not be rounded or restated.

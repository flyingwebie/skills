---
description: Build the next band of tasks. TDD for software, acceptance-driven for generic, with product review per feature and optional knowledge maintenance.
argument-hint: "[change-id/task-id] [--workflow]"
allowed-tools: Read, Write, Edit, Bash, Grep, Glob, Task, Workflow, AskUserQuestion, TodoWrite
---

# /do-it:build — build the next band

One iteration of the loop. It reads `.do-it/specs/` (the current truth) and `.do-it/changes/` (the open
proposals). It selects the next buildable **band** and builds it. When that band finishes a feature, it reviews
and archives the whole change. Knowledge maintenance runs only when the config asks for it.

A band is one task, or N tasks dispatched to subagents in a single message. The same logic runs autonomously
under `/do-it:loop`.

## Process

Follow `${CLAUDE_PLUGIN_ROOT}/skills/build-loop/SKILL.md`.

**Argument** `$1` (optional): one `change-id/task-id`, such as `2026-05-26-add-oauth/T2`. When you omit it,
select the band per build-loop Step 3.

**`--workflow`** (optional): dispatch the band through `workflows/build-band.js` in place of `Task` calls. A
schema then validates the report each subagent returns, in place of a prose block. Each task also runs on the
tier its layer resolves to. Everything else is the same · the same brief · the same gates · the same
`verify-report.sh` · the same bookkeeping by this thread. You get a run id now, and the band report on
completion.

It is opt-in on purpose, and **interactive only**. `/do-it:loop` and `/do-it:ralph` never use it. A missing tool,
a failed probe, or any error falls back to the normal path, and says so once.

## Prerequisites

- `.do-it/specs/` with at least `_meta.json` and `prd.md` (`/do-it:prd`, or `/do-it:map` for a brownfield repo).
- No open change: the skill bootstraps from the PRD. Software with UI scope always finishes `F0-foundation`
  first · a runnable shell · a warm preview · tokens and shared primitives (`references/first-paint.md`).

## Discipline

Per task, mechanically. No LLM reviewer, and no token cost:

- **Software** — the Iron Law. Write the failing test first. Watch it fail. Write the minimal implementation.
  Watch it pass. `typecheck_cmd`, `lint_cmd`, `test_cmd`, and `scripts/security-check.sh` must all be green
  before anyone checks the box. One commit per task. One branch per change (`scripts/branch-name.sh`, with
  `branch_template` default `feat/{feature}-{slug}`), left for you to merge unless `auto_merge: true`.
- **Generic** — produce the artifact section by section, and check each one against the change's acceptance
  criteria.
- **Both** — a fresh subagent per task, so the context stays lean. No "should I continue?" pause.
- **A UI task** also screenshots against the warm preview. A blank screen or a red console is a failed gate.

Once per feature · the UI-first gate · the product review · the build · the spec merge and the archive. The wiki
pass and the retrospective run only when the effective `knowledge_maintenance` enables them.

## Outcome

Per task: the box is checked with a note of 6 words or fewer · one progress line · one commit (software). After
you applied every report in the band, refresh the memo once. Automatic AGENTS promotion needs knowledge
maintenance.

When the band finished the change's **last** task, two review subagents inspect the whole change. Refutation
runs inline, so the review costs 2 agents. A REVISE goes to `/do-it:iterate`. Then the narrow re-review runs
(`review-work` Step 3d), and it costs 1 agent. A REJECT reopens the blockers only. A PASS merges the delta and
archives the change. It also runs the wiki pass and the retrospective when the config asks for them.

When the band finished the change's **UI** work, the UI-first gate runs instead. That is a mechanical self-check
plus the screenshots each UI task already captured.

## Next step

```
Band {n}: {k} tasks — {ids}
Next: /do-it:build for {next}   |   UI-first gate on {change-id}   |   feature review
```

When you finished every change and the code satisfies every spec, emit the COMPLETE promise token.

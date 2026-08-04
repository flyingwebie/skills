---
description: Build the next band of tasks from the current open change. TDD for software, acceptance-driven for generic. Reviews and documents once per feature.
argument-hint: [change-id/task-id-optional]
allowed-tools: Read, Write, Edit, Bash, Grep, Glob, Task, AskUserQuestion, TodoWrite
---

# /do-it:build — build the next band

One iteration of the loop. Reads `.do-it/specs/` (current truth) and `.do-it/changes/` (open proposals), selects the next buildable **band**, builds it, and — when that finishes a feature — reviews, documents, and archives the whole change.

A band is one task or N tasks dispatched to subagents in a single message. The same logic runs autonomously under `/do-it:loop`.

## Process

Follow `${CLAUDE_PLUGIN_ROOT}/skills/build-loop/SKILL.md`.

**Argument** `$1` (optional): a specific `change-id/task-id` (e.g. `2026-05-26-add-oauth/T2`). Omitted → select the band per build-loop Step 3.

## Prerequisites

- `.do-it/specs/` with at least `_meta.json` and `prd.md` (`/do-it:prd`, or `/do-it:map` for brownfield).
- No open change → the skill bootstraps one from the PRD first. No runnable app → it creates the `F0-shell` change and puts the app on screen before anything else (`references/first-paint.md`).

## Discipline

Per task, mechanically — no LLM reviewers, no token cost:

- **Software** — Iron Law: failing test first, watch it fail, minimal implementation, watch it pass. `typecheck_cmd`, `lint_cmd`, `test_cmd`, and `scripts/security-check.sh` all green before the box is checked. One commit per task. One branch per change (`scripts/branch-name.sh`, `branch_template` default `feat/{feature}-{slug}`), left for you to merge unless `auto_merge: true`.
- **Generic** — produce the artifact section by section, validated against the change's acceptance criteria.
- **Both** — a fresh subagent per task so context stays lean. No "should I continue?" pauses.
- **UI tasks** additionally screenshot against the warm preview; a blank screen or a red console is a failed gate.

Once per feature (`review_cadence` / `wiki_cadence`, both default `per-feature`): the UI-first gate, the review, the docs pass, the retrospective, the archive.

## Outcome

Per task: box checked with a ≤6-word note · one line in `.do-it/progress.md` · `AGENTS.md` only at the admission threshold · memo refreshed · (software) one commit.

If the band finished the change's **last** task, the feature completes: two review subagents in parallel over the whole change. REVISE → `/do-it:iterate`, then re-review. REJECT → only the blocking tasks reopen. PASS → the spec delta merges, the change moves to `archive/`, and the wiki pass + retrospective run in parallel.

If the band finished the change's **UI** work, the UI-first gate runs instead — mechanical self-check plus the screenshots each UI task already captured.

## Next step

```
Band {n}: {k} tasks — {ids}
Next: /do-it:build for {next}   |   UI-first gate on {change-id}   |   feature review
```

All changes done and all specs satisfied → emit the COMPLETE promise token.

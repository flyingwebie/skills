---
description: Build the next band of tasks. TDD for software, acceptance-driven for generic, with product review per feature and optional knowledge maintenance.
argument-hint: "[change-id/task-id] [--workflow]"
allowed-tools: Read, Write, Edit, Bash, Grep, Glob, Task, Workflow, AskUserQuestion, TodoWrite
---

# /do-it:build — build the next band

One iteration of the loop. Reads `.do-it/specs/` (current truth) and `.do-it/changes/` (open proposals), selects the next buildable **band**, builds it, and — when that finishes a feature — reviews and archives the whole change. Knowledge maintenance runs only when configured.

A band is one task or N tasks dispatched to subagents in a single message. The same logic runs autonomously under `/do-it:loop`.

## Process

Follow `${CLAUDE_PLUGIN_ROOT}/skills/build-loop/SKILL.md`.

**Argument** `$1` (optional): a specific `change-id/task-id` (e.g. `2026-05-26-add-oauth/T2`). Omitted → select the band per build-loop Step 3.

**`--workflow`** (optional): dispatch the band through `workflows/build-band.js` instead of `Task` calls. The report each subagent returns is then schema-validated rather than requested in prose, and each task runs on the tier its layer resolves to. Everything else is identical — same brief, same gates, same `verify-report.sh`, same bookkeeping by this thread. You get a run id now and the band report on completion.

Opt-in on purpose, and **interactive only**: `/do-it:loop` and `/do-it:ralph` never use it. Missing tool, failed probe, or any error falls back to the normal path and says so once.

## Prerequisites

- `.do-it/specs/` with at least `_meta.json` and `prd.md` (`/do-it:prd`, or `/do-it:map` for brownfield).
- No open change → the skill bootstraps from the PRD. Software with UI scope always completes `F0-foundation` first: runnable shell, warm preview, tokens and shared primitives (`references/first-paint.md`).

## Discipline

Per task, mechanically — no LLM reviewers, no token cost:

- **Software** — Iron Law: failing test first, watch it fail, minimal implementation, watch it pass. `typecheck_cmd`, `lint_cmd`, `test_cmd`, and `scripts/security-check.sh` all green before the box is checked. One commit per task. One branch per change (`scripts/branch-name.sh`, `branch_template` default `feat/{feature}-{slug}`), left for you to merge unless `auto_merge: true`.
- **Generic** — produce the artifact section by section, validated against the change's acceptance criteria.
- **Both** — a fresh subagent per task so context stays lean. No "should I continue?" pauses.
- **UI tasks** additionally screenshot against the warm preview; a blank screen or a red console is a failed gate.

Once per feature: UI-first gate, product review, build, spec merge and archive. Wiki/retrospective run only when effective `knowledge_maintenance` enables them.

## Outcome

Per task: box checked with a ≤6-word note · one progress line · (software) one commit. After every report in the band is applied, refresh the memo once. Automatic AGENTS promotion requires knowledge maintenance.

If the band finished the change's **last** task, two review subagents inspect the whole change. REVISE → `/do-it:iterate`, then re-review. REJECT → reopen only blockers. PASS → merge the delta, archive, and optionally run wiki + retrospective when configured.

If the band finished the change's **UI** work, the UI-first gate runs instead — mechanical self-check plus the screenshots each UI task already captured.

## Next step

```
Band {n}: {k} tasks — {ids}
Next: /do-it:build for {next}   |   UI-first gate on {change-id}   |   feature review
```

All changes done and all specs satisfied → emit the COMPLETE promise token.

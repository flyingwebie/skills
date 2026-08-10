---
description: "Mine the run's evidence into AGENTS.md + lessons — the loop's ITERATE stage"
argument-hint: "(no arguments)"
allowed-tools: Read, Write, Edit, Bash, Glob, Grep, Task, Workflow
---

# /do-it:retrospect

Covers everything since the last `### Retrospective` marker in `.do-it/progress.md`.

Follow `@${CLAUDE_PLUGIN_ROOT}/skills/retrospect/SKILL.md`. Either way the maker does not grade its own lessons, and the resolved absolute plugin root is passed explicitly — `${CLAUDE_PLUGIN_ROOT}` does not expand inside a subagent or a workflow script.

| Path | When | What you see |
|---|---|---|
| `workflows/retrospect.js` | manual run, Workflow tool present, probe passed, no loop in flight | a run id now; the report block on completion |
| `Task` — one fresh subagent, the skill end to end | everything else, **and always** the loop's automatic archive-barrier run | the Step 5 report relayed verbatim, inline |

The barrier run stays on `Task` permanently: a background promoter writing `AGENTS.md` while the loop thread writes bookkeeping is the one race the parallel loop is built to prevent.

No `.do-it/` → say so, suggest `/do-it:do`.

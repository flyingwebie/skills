---
description: "Mine the run's evidence into AGENTS.md + lessons — the loop's ITERATE stage"
argument-hint: "(no arguments)"
allowed-tools: Read, Write, Edit, Bash, Glob, Grep, Task
---

# /do-it:retrospect

Run the retrospective over everything since the last `### Retrospective` marker in `.do-it/progress.md`.

Dispatch a **fresh subagent** via `Task` that follows the `retrospect` skill at `@${CLAUDE_PLUGIN_ROOT}/skills/retrospect/SKILL.md` end to end (the maker must not grade its own lessons — even in a manual run, the retro happens in a cold context). Relay its Step 5 report back to the user verbatim.

If there is no `.do-it/` directory, say so and suggest `/do-it:do`.

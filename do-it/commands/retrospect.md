---
description: "Mine the run's evidence into AGENTS.md + lessons — the loop's ITERATE stage"
argument-hint: "(no arguments)"
allowed-tools: Read, Write, Edit, Bash, Glob, Grep, Task
---

# /do-it:retrospect

Covers everything since the last `### Retrospective` marker in `.do-it/progress.md`.

Dispatch a **fresh subagent** via `Task` following `@${CLAUDE_PLUGIN_ROOT}/skills/retrospect/SKILL.md` end to end — the maker does not grade its own lessons. Pass the resolved absolute plugin root in the prompt; `${CLAUDE_PLUGIN_ROOT}` does not expand inside a subagent. Relay its Step 5 report verbatim.

No `.do-it/` → say so, suggest `/do-it:do`.

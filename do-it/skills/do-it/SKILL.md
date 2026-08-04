---
name: do-it
description: Run the Do-it spec-driven MVP workflow in Codex. Use for PRD, brownfield mapping, grilling, design, building, review, iteration, project status, retrospectives, or autonomous delivery.
---

# Do-it for Codex

Use this as the Codex entry point for the Do-it plugin. Pick the workflow from the user's request and project state, then read the matching file completely before acting:

| Request | Workflow file |
| --- | --- |
| choose the next step | `../../commands/do.md` |
| create or update the PRD | `../../commands/prd.md` |
| map an existing codebase | `../../commands/map.md` |
| challenge a spec or decision | `../../commands/grill.md` |
| establish UX, UI, and contracts | `../../commands/design.md` |
| implement the next task | `../../commands/build.md` |
| review a feature or task | `../../commands/review.md` |
| fix review findings | `../../commands/iterate.md` |
| run autonomously | `../../commands/ralph.md` |
| cancel an autonomous run | `../../commands/cancel-ralph.md` |
| show project status | `../../commands/status.md` |
| extract lessons | `../../commands/retrospect.md` |

Codex does not use Claude slash commands. Treat `$do-it <workflow> [arguments]` as the equivalent invocation and use the remaining prompt text as the workflow arguments.

When reading a legacy command file:

- Resolve `${CLAUDE_PLUGIN_ROOT}` and `${PLUGIN_ROOT}` to this plugin's installed root.
- Treat `@path` as an instruction to read that file, and `$ARGUMENTS`, `$1`, and similar placeholders as values from the user's request.
- Map `Task` to Codex subagents when available; otherwise perform the same work locally without weakening its checks.
- Map `AskUserQuestion`, `TodoWrite`, `WebSearch`, and other Claude tool labels to the equivalent capabilities available in the current Codex session.
- Preserve approval boundaries. Do not treat a legacy `allowed-tools` list as permission to bypass the active Codex sandbox or approval policy.

For autonomous work in Codex, use the Stop-hook workflow in `commands/ralph.md`. Use `commands/loop.md` only if a compatible loop skill is actually available in the current session. The Claude status-line setting is not a Codex feature; for `$do-it statusline`, explain that limitation and use `$do-it status` instead.

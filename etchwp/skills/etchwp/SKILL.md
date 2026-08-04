---
name: etchwp
description: Build accessible Etch and AutomaticCSS components in Codex, either through a connected Etch builder or as paste-ready sections and standalone files.
---

# etchwp for Codex

Read `../../SKILL.md` for the plugin-wide conventions, then select and read the matching workflow completely:

- Live connected build: `../../commands/etch.md`
- Paste-ready Etch section: `../../commands/section.md`
- Standalone HTML, CSS, and JavaScript: `../../commands/generate.md`
- Search or reuse generated components: `../../commands/library.md`

Invoke these in Codex as `$etchwp <etch|section|generate|library> [arguments]`. Natural-language requests may omit the workflow name when the intended output is clear.

Translate legacy command syntax while following it: resolve `${CLAUDE_PLUGIN_ROOT}` and `${PLUGIN_ROOT}` to the plugin root, read `@path` references, use prompt text for `$ARGUMENTS` and positional placeholders, and map Claude tool labels to current Codex capabilities. If the Etch connector is unavailable, use the documented paste-ready or file output path instead of pretending a live build succeeded.

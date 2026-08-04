---
name: magic-ui-ux
description: Run psychology-led branding, page design, iteration, image specification, motion, sync, and export workflows in Codex.
---

# Magic UI/UX for Codex

Read `../../SKILL.md` for the plugin-wide design philosophy. Choose and read the complete workflow from `../../commands/`:

- `branding`, `design`, `iterate`, `image`, `video`, `sync`, or `export`

Invoke a workflow as `$magic-ui-ux <workflow> [arguments]`. Resolve `${CLAUDE_PLUGIN_ROOT}` and `${PLUGIN_ROOT}` to the installed plugin root, treat `@path` as a file reference, and map legacy arguments and Claude tool labels to current Codex capabilities.

When a workflow references the UX or UI agent, read the corresponding file under `../../agents/` and apply its role. Use Codex subagents when available, otherwise preserve the UX-before-UI sequence locally. Google Stitch is optional at runtime: if its MCP tools are absent, still produce the UX brief, design tokens, copy, and implementation-ready visual specification, and clearly mark screen generation or synchronization as pending rather than fabricating results.

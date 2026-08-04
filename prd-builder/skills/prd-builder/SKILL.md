---
name: prd-builder
description: Analyze an existing product and create a comprehensive product requirements document with a modern implementation plan in Codex.
---

# PRD Builder for Codex

Read `../prd-generator/SKILL.md` and follow it end to end. Use `../../commands/prd.md` as the command-style orchestration reference.

Invoke this workflow as `$prd-builder <product URL> <new product name>` or describe the target product naturally. Resolve `${CLAUDE_PLUGIN_ROOT}` and `${PLUGIN_ROOT}` to this plugin's root, treat `@path` as a file reference, and use the current prompt for legacy argument placeholders. Map Claude-specific tool names to the equivalent current Codex capabilities without weakening the required technology-choice checkpoint or evidence standards.

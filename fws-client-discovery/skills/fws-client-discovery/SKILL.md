---
name: fws-client-discovery
description: Run a complete or focused client discovery in Codex, including sitemap, competitors, personas, keywords, UX research, FAQs, copy, and content planning.
---

# FWS Client Discovery for Codex

For a complete discovery, read `../../commands/discovery.md`. For a focused task, read the matching file completely:

- `sitemap`, `competitors`, `personas`, `keywords`, `ux-research`, `faqs`
- `content-plan`, `copywrite`, or `blog-content`

The files live under `../../commands/<workflow>.md`. Invoke them as `$fws-client-discovery <workflow> [arguments]` or describe the desired outcome naturally.

Resolve `${CLAUDE_PLUGIN_ROOT}` and `${PLUGIN_ROOT}` to this plugin's root, treat `@path` as a file reference, and use prompt text for legacy argument placeholders. Map Claude tool labels to current Codex capabilities. Optional third-party research tools are accelerators, not hard requirements: when they are unavailable, use current web research and state which quantitative metrics could not be verified. Preserve the context-file and output-folder contracts across every step.

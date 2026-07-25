---
description: "Generate paste-into-Etch Section > Container markup with Etch builder metadata"
allowed-tools: Read, Write, Edit, Bash(bun:*,ls:*,mkdir:*), Glob, Grep
argument-hint: "<section purpose> [--site <path-to-site-html-or-css>] [--save <file>]"
---

# /section

Generate a single **paste-into-Etch** section: a `Section > Container` block whose `<section>` and
Container `<div>` carry the `data-etch-element` + base64 `data-etch-context` metadata the Etch
builder needs to render a properly named layer tree. The section body (semantic HTML, flat BEM,
ACSS utility classes, accessibility) comes from the etchwp generation pipeline; this command only
adds the builder metadata and assembles the final block.

## Purpose

The `/section` command is a thin wrapper. It sequences inputs and output; all domain logic lives in
the `section` skill, which reuses the rest of the etchwp pipeline (it never re-implements
generation). Style is ACSS utility classes in the markup — **no separate stylesheet**.

## Arguments

- `$ARGUMENTS` — parsed as `<section purpose> [flags]`
- `section purpose` (required): natural-language description of the section, e.g.
  `hero for a careers page`, `3-tier pricing`; if omitted, ask the user before generating
- `--site <path>`: HTML/CSS file to scan for fonts (heading / body / mono roles)
- `--save <file>`: also write the assembled block to this file

## Pipeline

**ACSS mode gate first**: read `.etch-components/config.json`; if it has no `acss` key, run the
`acss-detection` skill (offline path) and persist the result. `/section` styles with ACSS utility
classes, so `acss.present: true` enforces the forced-ACSS rule (every utility verified in
`acss-classes.md`; invented names are generation errors). If ACSS is absent, warn the user that
pasted utilities will not resolve on their site and offer `/generate` (fallback CSS) instead;
proceed only if they confirm.

Then follow the `section` skill at `@${CLAUDE_PLUGIN_ROOT}/skills/section/SKILL.md` end to end, passing
`$ARGUMENTS` through as the section purpose and flags. The skill covers: loading the sibling etchwp
references, generating the section body, resolving fonts, wrapping Section + Container via
`scripts/etch-attrs.ts`, printing the copy-paste block, and registering the component in
`.etch-components/registry.json` through the `persistence` skill.

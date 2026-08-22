---
description: Emit tokens, the F0 foundation manifest, and entity contracts so the UI base can render before F1.
argument-hint: [--full] [--refresh]
allowed-tools: Read, Write, WebFetch, WebSearch, AskUserQuestion, TodoWrite, Bash, Task
---

# /do-it:design — psychology-driven UX/UI

Generate a design system grounded in user psychology, not framework defaults. Distilled from [owl-listener/designer-skills](https://github.com/owl-listener/designer-skills): behavioral personas (Cooper), Hicks's and Fitts's laws, visual hierarchy, accessible color, typography and spacing scales.

Runs **once per project**, between PRD and the first Build. `/do-it:build` reads the artifacts every iteration but never regenerates them.

## Flags

| Flag | What it does |
|---|---|
| (default) | **Fast path.** `tokens.json`, compact `foundation.json`, and per-entity data contracts. No narrative docs. |
| `--full` | Deferred polish, run **after F1 renders**: personas, component specs, accessibility audit, `system.md`, and the `docs/design-system/` mirror. |
| `--refresh` | Re-run after the PRD changed. Diffs existing files, preserves manual edits, surfaces conflicts. |

## Prerequisites

- `.do-it/specs/prd.md` exists (run `/do-it:prd` first).
- The PRD declares `project_type: software` with at least one UI-touching feature, or `project_type: generic` with a visual deliverable.

Pure backend / API / library / CLI projects skip this command.

## Process

Read `${CLAUDE_PLUGIN_ROOT}/skills/design/SKILL.md` and follow it. Budgets and rules live in one file: `${CLAUDE_PLUGIN_ROOT}/skills/design/references/design-rules.md`. The WCAG checklist (`--full` only) is `references/accessibility-audit.md`.

The three token sections are independent — dispatch color, typography, and spacing as parallel subagents in one message, then merge. They **return** JSON; this thread merges and writes it, which is what keeps the fan-out inside the single-writer rule.

A gate protects the merge. Before anything writes `tokens.json`:

```bash
"${CLAUDE_PLUGIN_ROOT}/scripts/design-check.sh" <merged-tokens.json>
```

It computes five things, and asserts none of them · contrast · the 4px spacing grid · the radius scale · the required key paths · the type and colour budgets. Exit 1 dispatches **only** the color subagent again, with the failing pairs and their ratios pasted in. That happens twice at most. Then it stops with the raw output.

## Output

```
.do-it/design/tokens.json                 colors, type, spacing, radii (+ darkMode)
.do-it/design/foundation.json             F0 shell + primitive contract
<mock_data_dir>/contracts/<entity>.ts     one file per entity
<mock_data_dir>/contracts/index.ts        barrel
```

Before the app is scaffolded, contracts stage at `.do-it/design/data/contracts.ts`; the first `ui-types` task splits them per entity.

`--full` adds `personas.md`, `components.md`, `audit.md`, `system.md`, and the `docs/design-system/` mirror.

## Quality bar

**Squint test** — blur your eyes: is the hierarchy still clear, is there exactly one primary action per view?

**The accessibility baseline** · 4.5:1 text contrast (AA) · 3:1 for large text and UI components · never colour alone · dark-mode tokens defined · keyboard navigable · focus indicators visible.

## Anti-patterns

- ❌ Personas, components, or docs on the default run. They delay the first pixel and unblock nothing.
- ❌ One shared `contracts.ts` — a write-conflict between parallel features.
- ❌ Demographic personas ("25-34 urban professional"). Behavioral only.
- ❌ Framework defaults with no rationale. Every token choice serves the primary persona.
- ❌ Treating the accessibility audit as polish.

## Next step

> Foundation inputs saved. Next: `/do-it:build` to render F0. Run `/do-it:design --full` after the first domain screen renders.

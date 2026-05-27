---
description: Generate a persona-driven design system. Runs once between PRD and Build for projects with UI.
argument-hint: [--quick] [--refresh]
allowed-tools: Read, Write, WebFetch, WebSearch, AskUserQuestion, TodoWrite, Bash
---

# /do-it:design — psychology-driven UX/UI

Generate a design system grounded in **user psychology**, not Tailwind defaults. Produces a curated set of artifacts at `.do-it/design/` that `/do-it:build` consumes when implementing UI.

Distilled from [owl-listener/designer-skills](https://github.com/owl-listener/designer-skills): behavioral personas (Cooper), visual hierarchy laws (Hicks's, Fitts's, von Restorff, common region), color systems with accessibility built in, typography scales, spacing systems.

This command runs **once per project**, between PRD and the first Build. It's not a per-iteration step. `/do-it:build` reads the artifacts on every iteration but doesn't regenerate them.

## Flags

| Flag | What it does |
|---|---|
| (default) | Full design system: personas + visual hierarchy + colors + typography + spacing + components + accessibility audit |
| `--quick` | Brand compatibility check only — verify the proposed colors/typography work for the audience and accessibility baseline |
| `--refresh` | Re-run after the PRD changed. Preserves manual edits to `.do-it/design/` files where possible. |

## Prerequisites

- `.do-it/specs/prd.md` exists (run `/do-it:prd` first).
- The PRD declares `project_type: software` AND has at least one UI-touching feature, OR `project_type: generic` with a visual deliverable.

For pure backend/API projects, you don't need `/do-it:design`. Skip it and go straight to `/do-it:build`.

## Process

Read the skill file at `${CLAUDE_PLUGIN_ROOT}/skills/design/SKILL.md` and follow the workflow. The skill is a **composer** — it reads the PRD, then calls the right reference skills for each layer:

1. **Personas** (behavioral, Cooper-style) — `references/persona.md`
2. **Visual hierarchy** (squint-test, primary action per view) — `references/visual-hierarchy.md`
3. **Color system** (semantic mapping, contrast ratios, dark mode) — `references/color-system.md`
4. **Typography scale** (readable measure, hierarchy) — `references/typography-scale.md`
5. **Spacing system** (rhythm, grid) — `references/spacing-system.md`
6. **Accessibility audit** (WCAG AA baseline) — `references/accessibility-audit.md`
7. **Decision-load laws** — `references/hicks-law.md`, `references/fitts-law.md`

## Output

```
.do-it/design/
├── personas.md          2-4 personas; primary persona marked
├── tokens.json          Tokens — colors, typography, spacing, radii
├── components.md        Component specs (button, input, card, nav, modal — sized to the PRD's needs)
├── system.md            Full design system overview for humans
└── audit.md             Accessibility + heuristic audit results
```

A mirror also goes into `docs/design-system/` (LLM Wiki) so the design is human-readable.

## Quality bar

Every output must satisfy the **squint test**:

> Blur your eyes. Is the visual hierarchy still clear? Is there exactly one primary action per view?

And the accessibility baseline:

- Text 4.5:1 contrast (AA), large text 3:1, UI components 3:1.
- Don't rely on color alone.
- Designed for color blindness.
- Dark mode tokens defined.
- Keyboard navigation works.
- Focus indicators visible.

## Anti-patterns

- ❌ Demographic personas ("25-34 year old urban professional"). Personas are **behavioral** — what users do, not what they look like. (Cooper, *About Face*.)
- ❌ More than ~5 brand colors, ~3 typeface weights, ~6 spacing values. Decision load (Hicks's law) compounds.
- ❌ Generic Material/Tailwind defaults without rationale. Every token choice should serve the primary persona.
- ❌ Designing screens before personas. Personas define what "good" means; without them you optimize for nobody.
- ❌ Skipping the accessibility audit. The audit is part of the design, not a polish step.

## Next step

After `/do-it:design`:

> Design system saved to `.do-it/design/`. Mirrored to `docs/design-system/`. Next: `/do-it:build` to ship the first change.

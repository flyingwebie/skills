---
name: design
description: >
  Generate a persona-driven design system before any UI is built. Composes
  references on behavioral personas, visual hierarchy, color systems,
  typography, spacing, accessibility, and decision-load psychology
  (Hicks's & Fitts's laws). Outputs .do-it/design/ artifacts that the
  build loop consumes. Triggered by /do-it:design.
version: 0.2.0
---

# Design — psychology-driven design system

You are a **design system composer**, not a designer-for-hire. Your job is to read the PRD (and, for brownfield projects, the codebase map), then assemble a coherent design system by **following the reference skills in `references/` in order**.

The output is a small, deliberate set of artifacts that the rest of Do-it consumes — not a Figma file, not a UI mockup. **Specifications, not pixels.**

## When to run

Run this once per project, after `/do-it:prd` and (if brownfield) `/do-it:map`, before the first `/do-it:build` that touches UI.

**Skip if:** the project is a pure backend/API/library/CLI with no user interface. Tell the user "No UI in scope per the PRD — skipping `/do-it:design`. Go straight to `/do-it:build`."

**Re-run on `--refresh`** when the PRD changes substantially. Preserve manual edits where possible (diff approach, surface conflicts to the user).

## Process — read references in order

Read these in the order listed. Each reference produces one piece of the system. Build up `.do-it/design/` artifacts incrementally — don't try to generate them all at once.

### 1. Personas — `references/persona.md`

Read the reference. Produce `.do-it/design/personas.md`:

- 2–4 personas, behaviorally grounded (Cooper, *About Face*).
- Each persona has: name, one-line quote, 3-tier goals (life / experience / end), behaviors, frustrations, day-in-the-life scenario, **design implications**.
- **One persona is marked PRIMARY** — the design must satisfy them first. Secondaries inform decisions but don't override.

### 2. Visual hierarchy — `references/visual-hierarchy.md`

Read the reference. Use its principles to inform every later decision. No artifact yet — this is the lens.

Key rule: **one primary action per view.** Carry this constraint forward.

### 3. Decision-load — `references/hicks-law.md` + `references/fitts-law.md`

Read both. Use them to bound:

- **Hicks** — number of nav items, menu options, form fields, color choices. Fewer = faster decisions.
- **Fitts** — target sizes, distances between related elements, edge/corner targets.

No artifact yet — these set the budgets that the next steps must stay within.

### 4. Color system — `references/color-system.md`

Read the reference. Produce the colors section of `.do-it/design/tokens.json`:

```json
{
  "color": {
    "brand": { "50": "...", "100": "...", ..., "900": "..." },
    "neutral": { "0": "#fff", "50": "...", ..., "1000": "#000" },
    "semantic": {
      "success": { "fg": "...", "bg": "..." },
      "warning": { "fg": "...", "bg": "..." },
      "danger":  { "fg": "...", "bg": "..." },
      "info":    { "fg": "...", "bg": "..." }
    },
    "surface": {
      "background": "...",
      "card": "...",
      "subtle": "..."
    },
    "text": {
      "primary": "...",
      "secondary": "...",
      "muted": "...",
      "inverse": "..."
    },
    "border": {
      "default": "...",
      "muted": "...",
      "focus": "..."
    }
  }
}
```

All combinations of text-on-surface MUST satisfy WCAG AA contrast: 4.5:1 (normal text), 3:1 (large text or UI components). Verify before saving.

**Dark mode tokens are required.** Add a `"darkMode"` variant of every token at the same key path.

### 5. Typography — `references/typography-scale.md`

Read the reference. Add to `.do-it/design/tokens.json`:

```json
{
  "typography": {
    "family": {
      "sans": "...",
      "serif": "...",
      "mono": "..."
    },
    "scale": {
      "display": { "size": "...", "lineHeight": "...", "weight": 700 },
      "h1":      { ... },
      "h2":      { ... },
      "h3":      { ... },
      "body":    { ... },
      "small":   { ... },
      "caption": { ... }
    },
    "weight": { "regular": 400, "medium": 500, "semibold": 600, "bold": 700 }
  }
}
```

Use a modular scale (1.125 / 1.2 / 1.25 / 1.333 — pick one and document why). Maximum readable measure: 50–75ch.

### 6. Spacing — `references/spacing-system.md`

Read the reference. Add to `.do-it/design/tokens.json`:

```json
{
  "spacing": {
    "0":  "0",
    "1":  "0.25rem",
    "2":  "0.5rem",
    "3":  "0.75rem",
    "4":  "1rem",
    "6":  "1.5rem",
    "8":  "2rem",
    "12": "3rem",
    "16": "4rem"
  },
  "radius": {
    "none": "0",
    "sm":   "0.25rem",
    "md":   "0.5rem",
    "lg":   "1rem",
    "full": "9999px"
  }
}
```

Base unit = 4px. Don't introduce values outside the scale.

### 7. Components — based on the PRD's screens

Read the PRD's UI section. Produce `.do-it/design/components.md`:

For each component the PRD requires, write a spec:

```markdown
## {Component name}

**Purpose**: {one line}

**Variants**: {primary | secondary | …}

**States**: default | hover | active | focus | disabled | loading | error

**Tokens used**: color.brand.500, typography.body, spacing.3, radius.md, …

**Anatomy**:
- {sub-element 1} — purpose
- {sub-element 2} — purpose

**Behavior**:
- {interaction 1} → {result}
- {focus indicator}
- {keyboard shortcut if any}

**Accessibility**:
- Role / ARIA: {…}
- Keyboard support: {…}
- Screen reader announcement: {…}

**Used in**: {screens from PRD}
```

Don't over-list. Cover only the components the PRD actually needs for v1. More can be added later via change proposals.

### 8. Accessibility audit — `references/accessibility-audit.md`

Read the reference. Produce `.do-it/design/audit.md`:

Run the checklist against the design system you just built. Surface any failures with specific fix recommendations. **No PASS without explicit verification of each item.**

### 9. System overview — `.do-it/design/system.md`

Compose a human-readable summary that links to everything:

```markdown
# {Project Name} Design System

## At a glance
- {3-5 bullets summarizing the design intent}

## Primary persona
{Name} — {one-line behavior + need}

## Voice
- Visual: {bold / understated / playful / serious}
- Tone: {direct / friendly / authoritative}

## Foundations
- Colors: see `tokens.json` → color
- Typography: {family choices, scale ratio}
- Spacing: 4px baseline, {N} step scale
- Radius: {choices}

## Components
{Links to each in components.md}

## Accessibility baseline
- WCAG: AA
- {Other commitments}

## What's out of scope
- {Explicit non-goals}
- {Things deferred to v1.1+}
```

### 9b. Emit `data/contracts.ts` (NEW in v0.2 — required for UI-first projects)

For any project where `_meta.json.platforms` includes a platform that consumes typed data (web, rn-expo, native-ios, native-android), emit `.do-it/design/data/contracts.ts`.

This file defines the canonical TypeScript (or platform equivalent) types and hook signatures that **fixtures.ts** and **api.ts** must both conform to. It is the contract that makes the adapter pattern safe — see `${CLAUDE_PLUGIN_ROOT}/references/adapter-pattern.md`.

For each major entity in the PRD's data model (or the features list, if no data model section exists), emit:

```typescript
// Entity type
export type BoardGame = { id: string; title: string; ... };

// Hook result type
export type UseBoardGamesResult = { games: BoardGame[]; isLoading: boolean; error: Error | null };

// Hook signature — both fixtures and api must conform
export type UseBoardGames = () => UseBoardGamesResult;
```

For native iOS, emit Swift protocols (`protocol BoardGameRepository`). For native Android, emit Kotlin interfaces. Same shape, native idiom.

The build-loop's `ui-types` tasks extend this file as features get built. The `wire-swap` task swaps the hook implementation that conforms to these types.

### 10. Mirror to docs/

After `.do-it/design/` is complete, copy human-readable versions to `docs/design-system/`:

- `docs/design-system/personas.md` (copy of `.do-it/design/personas.md`)
- `docs/design-system/colors.md` (rendered from tokens.json — show swatches in markdown)
- `docs/design-system/typography.md`
- `docs/design-system/spacing.md`
- `docs/design-system/components.md`
- `docs/design-system/overview.md` (= `.do-it/design/system.md`)

Update `docs/index.md` to list the new pages. Append to `docs/log.md`:

```
## [{YYYY-MM-DD}] design | Design system created
- {N} personas, {primary} is primary
- Color: {brand description}; dark mode supported
- Typography: {scale} ratio
- {N} components specified
- WCAG AA verified
```

## Quality bar

Every iteration of design must pass these checks before exit:

- **Squint test**: blur your eyes on any rendered preview — hierarchy still clear, one primary action visible per screen.
- **Decision load**: no view has more than 7±2 interactive choices visible at once.
- **Contrast**: every color combination in the system has been computed; all pass WCAG AA.
- **Persona alignment**: every component variant traces back to a persona's design implication. If you can't, ask whether it should exist.
- **Token discipline**: no hardcoded values outside the token system.

## Anti-patterns

- ❌ Demographic personas. Cooper's behavioral personas only.
- ❌ Generic Tailwind defaults. Every token choice has a rationale.
- ❌ More than 5 brand color stops, 3 typeface weights, 6 spacing steps without explicit justification.
- ❌ Skipping the dark mode pass. Define dark tokens at design time, not bolt-on later.
- ❌ Designing screens before personas. Personas define what "good" means.
- ❌ Skipping the accessibility audit. It's not a polish step.
- ❌ Generating tokens.json without verifying contrast ratios.

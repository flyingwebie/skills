---
name: section
description: >
  Generate paste-into-Etch section markup. Runs the etchwp generation pipeline, then wraps the
  <section> and its Container <div> with data-etch-element + base64 data-etch-context (readable
  layer name + unique ref). BEM classes for naming, ACSS utility classes for styling, no
  stylesheet. Use when the user says "etch section", "paste into etch", "build a section",
  "etch markup", or wants Section > Container builder output for the Etch WordPress builder.
argument-hint: "<section purpose> [--site <path-to-site-html-or-css>] [--save <file>]"
---

# section

Produces **paste-into-Etch** section markup. This skill does **not** re-implement component
generation — it **orchestrates the rest of the `etchwp` plugin** and then adds the Etch-builder
metadata that `etchwp` deliberately strips. Output is a single HTML block the user can paste
straight into the Etch builder, where it shows up as a properly named `Section > Container`
layer tree.

## What this skill adds on top of the etchwp pipeline

1. `data-etch-element` + base64 `data-etch-context` on the **`<section>` and its Container
   `<div>` only** (never on inner elements).
2. A **readable layer name** per wrapped element (`Section Hero`, `Container`).
3. **ACSS utility classes for styling, kept in the markup** — no separate stylesheet.
4. **Site fonts** applied via ACSS font tokens/utilities.

## Hard rules

- **Reuse the etchwp pipeline. Do not duplicate it.** The section body (semantic HTML, BEM classes,
  ACSS utilities, accessibility) comes from etchwp's generation. This skill only injects two
  attributes and assembles the final block.
- **Root is always `Section > Container`.** Content nests inside the Container.
- **data-etch on Section + Container only.** Inner elements (heading, text, anchor, image, svg)
  get **BEM class + ACSS utility classes**, nothing else.
- **BEM = naming, ACSS = styling.** `class="<block>__<elem> <acss-utilities>"`. **Block is always
  `<kebab-purpose>-section`** (e.g. `hero` → `hero-section`, `pricing` → `pricing-section`). The
  root `<section>` carries the bare block (`hero-section`); **every structural element below it
  MUST carry its own readable `<block>__<elem>` class** — the Container (`hero-section__container`),
  every wrapper (`__header`, `__body`, `__footer`, `__grid`), and every leaf (`__heading`,
  `__eyebrow`, `__cta`). No structural element ships ACSS-only without a BEM hook. Elements stay
  flat (`__header`, never `__header__title`); the suffix matches the element's role. **Never invent
  ACSS class names — look them up** in the etchwp `acss-classes.md` catalog.
- **No stylesheet.** Style with ACSS utility classes in the markup. If a value genuinely cannot
  be expressed with ACSS (e.g. a bespoke grid ratio or animation), **stop and ask the user**
  before writing any CSS or `<style>`.
- **No HTML comments** in the output.

## Workflow

### 1. Load the etchwp pipeline references (siblings)

This skill lives inside the `etchwp` plugin and reads its sibling skills directly:

```
${CLAUDE_PLUGIN_ROOT}/commands/generate.md
${CLAUDE_PLUGIN_ROOT}/skills/html-generation/SKILL.md
${CLAUDE_PLUGIN_ROOT}/skills/etch-conventions/SKILL.md
${CLAUDE_PLUGIN_ROOT}/skills/css-generation/references/acss-classes.md
${CLAUDE_PLUGIN_ROOT}/skills/css-generation/references/acss-tokens.md
${CLAUDE_PLUGIN_ROOT}/skills/etch-conventions/references/section-patterns.md
```

### 2. Generate the section body via the etchwp pipeline

Follow the etchwp generation pipeline (`${CLAUDE_PLUGIN_ROOT}/commands/generate.md` +
`${CLAUDE_PLUGIN_ROOT}/skills/html-generation`, `${CLAUDE_PLUGIN_ROOT}/skills/etch-conventions`)
for the requested section, with these constraints:

- **ACSS utility classes in the markup** (spacing, typography, color, layout) — use the ACSS
  catalog from `${CLAUDE_PLUGIN_ROOT}/skills/css-generation/references/acss-classes.md`; reference
  tokens from `${CLAUDE_PLUGIN_ROOT}/skills/css-generation/references/acss-tokens.md`. Never guess
  a class.
- **Skip css-generation** — do not produce a separate stylesheet.
- **Skip generate.md Steps 8–10** (write files / registry entry / summary printout). This skill owns
  output and registration: nothing is written to `components/<name>/` unless the user passed
  `--save`, and the registry entry is created here (step 5) with `files: {}` when no files exist.
- Keep etchwp's `Section > Container > content` structure, flat BEM, and accessibility defaults
  (`aria-label` on the section, one `<h1>` only for a page hero else `<h2>`, sequential headings,
  `alt`/`loading`/`decoding`/`width`/`height` on images, `aria-hidden="true"` on icon SVGs).

### 3. Resolve fonts

- If `--site <path>` is given, or a site HTML/CSS file is open, scan it for fonts: `<link
  href="…fonts.googleapis…">`, `@font-face`, or `--*-font` CSS variables. Map to
  heading / body / mono roles.
- Otherwise **ask the user** for heading, body, and (optional) mono font families.
- Apply fonts via **ACSS font tokens/utilities** (e.g. the heading/body font tokens), **not** a
  new `@font-face` or `<style>` block. If the fonts aren't already loaded on the site and a
  `<link>`/`@font-face` is genuinely required, ask the user first.

### 4. Wrap Section + Container with Etch metadata

Generate the two attribute strings with the bundled helper (handles base64 + unique refs
deterministically — this is the only error-prone part). The helper lives at
`${CLAUDE_PLUGIN_ROOT}/skills/section/scripts/etch-attrs.ts`:

```sh
bun ${CLAUDE_PLUGIN_ROOT}/skills/section/scripts/etch-attrs.ts '[{"element":"section","name":"Section <Role>"},{"element":"container","name":"Container"}]'
```

It prints one line per element, e.g.:

```
data-etch-element="section" data-etch-context="<base64>"
data-etch-element="container" data-etch-context="<base64>"
```

Insert the first line's attributes into the root `<section>` tag and the second into the
Container `<div class="…__container">` tag. Choose a meaningful `Section <Role>` name (e.g.
`Section Hero`, `Section Pricing`); the Container is named `Container`.

**Manual fallback (if Bun is unavailable):** for each element build the compact JSON
`{"name":"<name>","structureState":"open","ref":"<ref>"}` with **exactly that key order and no
spaces**, where `<ref>` is a fresh 7-char `[a-z0-9]` id unique within the document, then base64-
encode the UTF-8 bytes. (Verified: `{"name":"Section","structureState":"open","ref":"evm5ug8"}` →
`eyJuYW1lIjoiU2VjdGlvbiIsInN0cnVjdHVyZVN0YXRlIjoib3BlbiIsInJlZiI6ImV2bTV1ZzgifQ==`.)

### 5. Output and register

- Print the wrapped HTML as one copy-paste block. If `--save <file>` is given, also write it there.
- Register the component in etchwp's `.etch-components/registry.json` using the etchwp
  `persistence` skill at `${CLAUDE_PLUGIN_ROOT}/skills/persistence/SKILL.md` (reuse it — do not
  hand-roll registry writes). Without `--save` this section has no local files: register it with
  `files: {}` rather than inventing `components/<name>/…` paths.

## Example output shape

```html
<section data-etch-element="section" data-etch-context="<base64 name:Section Hero>"
         class="hero-section section--l" aria-label="Open positions">
  <div data-etch-element="container" data-etch-context="<base64 name:Container>"
       class="hero-section__container">
    <div class="hero-section__header gap--s">
      <span class="hero-section__eyebrow text--primary">Career opportunities</span>
      <h1 class="hero-section__heading">Build a career that means something.</h1>
    </div>
    <a class="hero-section__cta btn--primary btn--l" href="#positions">See the positions</a>
  </div>
</section>
```

Only `<section>` and the Container `<div>` carry `data-etch-*`. Block is `<purpose>-section`; every
structural element below carries a readable `<block>__<elem>` BEM class plus ACSS utilities.
Fonts come through ACSS font utilities/tokens — no hardcoded families, no stylesheet.

Every ACSS class above is real; treat the example as a **shape**, not a class list — resolve the
actual utilities for your section against `acss-classes.md` (then the full ACSS docs) each time.
Note the Container carries no width/padding utility: Etch's Section > Container already applies
content width and gutter.

## Self-check before returning

1. Exactly two elements carry `data-etch-element` (`section`, `container`); no inner element has
   `data-etch-context`.
2. Each injected `data-etch-context` base64-decodes to valid JSON `{name, structureState:"open",
   ref}` with a 7-char ref; the two refs differ.
3. Zero `<style>`/`.css` emitted (unless the user explicitly approved CSS).
4. Every ACSS class in the markup was confirmed in `acss-classes.md` — or, failing that, in
   `docs/automaticcss-docs.md` (and then added to `acss-classes.md`). No invented classes.
5. Block is `<kebab-purpose>-section`, and **every** structural element (section, container,
   wrappers, leaves) carries a readable `<block>__<elem>` BEM class — no element is ACSS-only.
6. The section body came from the etchwp pipeline, and the component is registered in
   `.etch-components/registry.json`.

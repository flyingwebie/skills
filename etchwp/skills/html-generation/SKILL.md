---
name: html-generation
description: >
  Generates semantic HTML for Etch components. Handles element mapping, landmark selection,
  heading hierarchy, placeholder content, and accessibility attributes. Class output is
  ACSS-mode-aware: BEM hooks always; ACSS utility classes added when AutomaticCSS is detected,
  BEM-only markup (styling in CSS) when it is not.
---

# HTML Generation Skill

Produces semantic HTML output for Etch components. Class output follows the canonical Class Convention in `etch-conventions`: **BEM names everything, ACSS styles when present.**

## ACSS mode gate (read first)

Before generating, read the ACSS mode from `.etch-components/config.json` (established by the `acss-detection` skill — run it if the file or `acss` key is missing):

- **ACSS mode ON** — every structural element carries its BEM class **plus** the ACSS utility classes that style it (padding, gap, grid, button variants, widths). Utilities are lookup-only, via a two-step check: `@${CLAUDE_PLUGIN_ROOT}/skills/css-generation/references/acss-classes.md` first, then grep `docs/automaticcss-docs.md` (full ACSS 4.x docs — the authority) and add the confirmed class to the reference file. A class you cannot confirm in either file does not exist — never invent one. BEM hook comes first in the class attribute: `class="pricing-table__grid grid--3 gap--m"`.
- **ACSS mode OFF** — BEM classes only; all visual styling is handled in CSS by the css-generation skill. Zero ACSS utility classes.

## Purpose

This skill generates component HTML. It is responsible for:

- Selecting the correct semantic HTML element for the component type (`<section>`, `<article>`, `<nav>`, `<header>`, `<footer>`)
- Applying classes per the ACSS mode gate above
- Generating contextual placeholder content from the component name and description
- Using placehold.co URLs for all images
- Setting accessibility attributes: `aria-label` on landmarks, `alt` on images, `role` where needed
- Adding performance attributes: `loading="lazy" decoding="async"` on images (`loading="eager"` for hero images)
- Producing no HTML comments in output

## Algorithm

When generating HTML for a component:

### Step 1 — Determine outer semantic element

Select based on component type:

- `hero`, `features`, `testimonials`, `pricing`, `cta`, `custom` → `<section>`
- `header` → `<header>`
- `footer` → `<footer>`
- Standalone card or article → `<article>`

Always add `aria-label` with a descriptive label derived from the component description.

### Step 2 — Apply BEM block class

The component name in kebab-case becomes the block class on the outer element:

```html
<section class="pricing-table" aria-label="Pricing plans">
```

ACSS mode ON: add section-level utilities here when needed (e.g. section padding variants from `acss-classes.md`). ACSS mode OFF: this stays the only class.

### Step 3 — Add container wrapper

Nest a `<div class="{block}__container">` inside the outer element. This div constrains content width. In Etch output paths the Section/Container pair already carries Etch's default layout — do not add width/padding utilities that duplicate it.

```html
<section class="pricing-table" aria-label="Pricing plans">
  <div class="pricing-table__container">
    ...
  </div>
</section>
```

### Step 4 — Map content to semantic elements

| Content | HTML | BEM class | Typical ACSS utilities (mode ON) |
|---------|------|-----------|----------------------------------|
| Main heading (hero) | `<h1>` | `{block}__heading` | — |
| Main heading (non-hero) | `<h2>` | `{block}__heading` | — |
| Subheading | `<p>` | `{block}__subheading` | — |
| Body text | `<p>` | `{block}__text` | — |
| Primary CTA | `<a href="#">` | `{block}__cta` | `btn--primary` (+ size variant) |
| Secondary CTA | `<a href="#">` | `{block}__cta-secondary` | `btn--outline` or none (text link) |
| Unordered list | `<ul role="list">` | `{block}__list` | gap utilities |
| List item | `<li>` | `{block}__item` | — |
| Image | `<img>` | `{block}__image` | width utilities if needed |
| Icon (SVG) | `<svg aria-hidden="true">` | `{block}__icon` | — |
| Card/item wrapper | `<article>` or `<div>` | `{block}__card` / `{block}__item` | padding utilities |
| Grid wrapper | `<div>` or `<ul role="list">` | `{block}__grid` / `{block}__list` | `grid--*` + `gap--*` (see `etch-conventions/references/grid-system.md`) |
| Actions wrapper | `<div>` | `{block}__actions` | flex + gap utilities |

The utilities column is indicative — always resolve the actual class names against `acss-classes.md`. ACSS mode OFF: the utilities column does not apply.

### Step 5 — Generate contextual placeholder content

Infer content from the component name and description:

- **Headings:** Use contextual text appropriate to the section type:
  - Pricing: "Simple, Transparent Pricing"
  - Features: "Why Choose Us"
  - Testimonials: "What Our Customers Say"
  - CTA: "Ready to Get Started?"
  - Hero: "Build Something Amazing"
  - When no description provided or description is generic: "Everything you need to succeed"

- **Images:** Always use `https://placehold.co/{width}x{height}` URLs with dimensions appropriate to context:
  - Hero backgrounds: `https://placehold.co/1920x1080`
  - Feature icons: use inline `<svg>` placeholders with `aria-hidden="true"` (not img)
  - Avatars: `https://placehold.co/64x64`
  - Card images: `https://placehold.co/600x400`
  - Logos: `https://placehold.co/120x40`

- **Pricing:** Use realistic tiers — Starter $19/mo, Pro $49/mo, Enterprise Custom
- **Testimonials:** Use realistic names and roles — Jane Doe, CEO at Acme Corp; John Smith, Marketing Director at Example Inc; Sarah Wilson, Product Manager at Tech Co
- **Repeating items:** Claude decides item count per section type based on what looks complete for that layout (typically 3 for features, testimonials, pricing; 4 nav columns in footer)

### Step 6 — Add accessibility attributes

- Every `<section>`, `<nav>`, `<header>`, `<footer>` must have `aria-label`
- All `<img>` elements must have descriptive `alt` text (empty `alt=""` for decorative images)
- All `<img>` elements must have `loading="lazy" decoding="async" width="{w}" height="{h}"` (hero images use `loading="eager"`)
- Feature lists and nav lists use `role="list"` on `<ul>`
- Price amounts use `aria-label` with full text ("19 dollars per month")
- Mobile toggle buttons use `aria-expanded`, `aria-controls`, `aria-label`
- Hidden content panels use `aria-hidden="true"` and `hidden` attribute
- Icon SVGs always have `aria-hidden="true"`

## Output Rules

- ACSS mode ON: every utility class in the output must exist in `acss-classes.md` — an unverifiable class is a generation error; fix before shipping.
- ACSS mode OFF: generated HTML must contain ZERO ACSS utility classes; all styling goes to the CSS generation skill.
- The legacy double-class convention (global + BEM) belongs only to the legacy Etch-JSON path — never here.
- No HTML comments in output — BEM class names are self-documenting.
- Use standard `<svg>` elements with placeholder paths for icons, not `<etch:svg />` (which is builder-specific, not valid in standalone HTML).

## Section Templates Reference

For complete HTML templates per section type, read `@${CLAUDE_PLUGIN_ROOT}/skills/etch-conventions/references/section-patterns.md`.

Templates show the exact BEM class structure, semantic elements, and accessibility attributes for each of the 7 section types: hero, features grid, testimonials, pricing, CTA, footer, and header/navigation.

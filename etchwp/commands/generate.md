---
description: "Generate a production-ready Etch component from a name and description"
allowed-tools: Read, Write, Edit, Bash(ls:*,mkdir:*), Glob, Grep
argument-hint: "<component-name> [description] [--type <section|card|form|nav|footer|hero|custom>] [--no-js]"
---

# /generate

Generate a production-ready Etch + ACSS component from a name and description. Produces `index.html`, `style.css`, and optionally `script.js` in `components/{component-name}/` and updates the component registry.

## Purpose

The `/generate` command orchestrates the full component generation pipeline. It delegates all domain knowledge to skills — it never contains generation logic directly. The command handles: reading inputs, sequencing skill invocations, writing output files, and updating the registry. Skills handle: HTML semantics, CSS patterns, and Etch conventions.

## Arguments

- `$ARGUMENTS` — parsed as `<component-name> [description] [flags]`
- `component-name` (required): kebab-case name, e.g., `pricing-table`, `hero-split`
- `description` (optional): natural language description; if omitted, ask the user before generating
- `--type <type>`: hint the component type (`hero`, `features`, `testimonials`, `pricing`, `cta`, `footer`, `header`, `custom`); if omitted, infer from name/description
- `--no-js`: skip JS generation for purely static components

## Pipeline

### Step 1 — Pre-flight

1. Read `@${CLAUDE_PLUGIN_ROOT}/skills/persistence/SKILL.md`
2. Initialize `.etch-components/` if it does not exist (follow the persistence skill's Initialization flow)
3. Read `registry.json`
4. Check if component name already exists — if so, display warning and proceed automatically (warn-but-proceed per persistence skill — no confirmation prompt)
5. **ACSS mode gate**: read `.etch-components/config.json`. If it has no `acss` key, run the `acss-detection` skill (offline path — filesystem check, else ask the user) and persist the result. Then:
   - `acss.present: true` → the forced-ACSS rule applies to every following step: utilities verified in `acss-classes.md`, custom CSS only with verified `var(--token)` values; hardcoded design values or invented names are generation errors — correct before presenting.
   - `acss.present: false` → use css-generation's Non-ACSS fallback and warn the user once.
   Announce the mode in one line.
6. Load project ACSS context by reading `@${CLAUDE_PLUGIN_ROOT}/skills/css-generation/references/acss-tokens.md` (skip when ACSS mode is OFF)

### Step 2 — Validate inputs

1. Validate `component-name` is kebab-case: lowercase letters and hyphens only, no leading or trailing hyphens, no consecutive hyphens
2. If no description was provided in the arguments, ask the user:
   > "Please provide a brief description of the {component-name} component (e.g., 'A pricing comparison table with 3 tiers'):"

   Wait for the user's response before continuing. Use the description they provide for all subsequent steps.
3. Normalize the component name for use as the BEM block class (it is already kebab-case at this point)

### Step 3 — Resolve type

1. If `--type` flag was provided, use that value directly
2. Otherwise, infer from the component name:
   - Name contains "hero" → `hero`
   - Name contains "nav" or "header" → `header`
   - Name contains "footer" → `footer`
   - Name contains "pricing" → `pricing`
   - Name contains "feature" → `features`
   - Name contains "testimonial" → `testimonials`
   - Name contains "cta" or "call-to-action" → `cta`
3. If the name does not match, infer from description keywords using the same mapping above
4. If still unclear, ask the user to select from: `hero`, `features`, `testimonials`, `pricing`, `cta`, `footer`, `header`, `custom`

**Two vocabularies — keep them straight.** The values above are *generation types*: they drive section-pattern selection, heading level, and JS interactivity. The registry stores a smaller *catalog type* (the schema enum). Map before writing the registry in Step 9:

| Generation type | Registry `type` |
|---|---|
| `hero` | `hero` |
| `header` | `nav` |
| `footer` | `footer` |
| `features`, `testimonials`, `pricing`, `cta` | `section` |
| `custom` | `section`, or `card` / `form` / `nav` when the component clearly is one |

Record the generation type as a tag (Step 9 `tags`) so `/library --tag pricing` still finds it.

### Step 4 — Load conventions

1. Read `@${CLAUDE_PLUGIN_ROOT}/skills/etch-conventions/SKILL.md`
2. Read `@${CLAUDE_PLUGIN_ROOT}/skills/etch-conventions/references/section-patterns.md`
3. Determine the section structure and grid pattern for this component type
4. Note the Section > Container > Content hierarchy requirement — every component must follow this

### Step 5 — Generate HTML

1. Read `@${CLAUDE_PLUGIN_ROOT}/skills/html-generation/SKILL.md`
2. Generate semantic HTML following the skill's algorithm (class output follows the ACSS mode gate from Step 1):
   - ACSS mode ON → BEM hook on every structural element **plus** ACSS utility classes (verified in `acss-classes.md` — never invented)
   - ACSS mode OFF → **only BEM classes**, no ACSS utility classes in markup at all
   - Use `https://placehold.co/800x600` URLs for all image `src` attributes (adjust dimensions to fit the context, e.g., `400x400` for square, `1200x400` for wide banners)
   - Include contextual placeholder text inferred from the component name and description
   - When no description was provided and the user supplied one in Step 2, use that description for all content context
   - Use generic-contextual text when description is vague (e.g., "Build Something Amazing", "Simple, Transparent Pricing")
   - **No HTML comments** in generated output — BEM class names are self-documenting
   - Hero sections use `<h1>` for the main heading; all other section types use `<h2>`
   - Add descriptive `alt` text to all images; add `loading="lazy"` to non-hero images

### Step 6 — Generate CSS

1. Read `@${CLAUDE_PLUGIN_ROOT}/skills/css-generation/SKILL.md`
2. Read `@${CLAUDE_PLUGIN_ROOT}/skills/css-generation/references/acss-tokens.md`
3. Generate BEM-scoped CSS:
   - Use `&__element` and `&--modifier` nesting syntax (no repeated block name)
   - Use `:has(> &) { container-type: inline-size; }` pattern on the block to enable container queries from the parent
   - ACSS mode ON: **all design values must use verified ACSS custom properties via `var(--token)`** — zero hardcoded colors, spacing, or typography values; write CSS only for what no utility class already covers. ACSS mode OFF: use the Non-ACSS fallback (component-local custom-property block) per the css-generation skill
   - Use `@container` queries for responsive behavior — not `@media` (exception: `prefers-reduced-motion`)
   - Include `:focus-visible` styles on all interactive elements (buttons, links, inputs)
   - Include `@media (prefers-reduced-motion: reduce)` rule if the component includes animations or CSS transitions

### Step 7 — Generate JS (conditional)

1. If `--no-js` flag is present, skip this step entirely
2. Read `@${CLAUDE_PLUGIN_ROOT}/skills/js-generation/SKILL.md`
3. Classify the component's interactivity level using the decision tree:
   - `hero`, `features`, `cta`, `footer` → Level 0, skip JS generation
   - `header` → Level 1 (mobile nav toggle)
   - `pricing` → Level 1 (monthly/annual toggle) by default; drop to Level 0 only when the description explicitly implies a single static tier list (e.g. "one plan", "no billing toggle")
   - `testimonials` → Level 1 (carousel navigation — generate by default)
   - `custom` → Check description for keywords: toggle, menu, dropdown, carousel, slider, accordion, tab, form, filter, sort → Level 1; otherwise Level 0
4. If Level 0, skip — no `script.js` will be generated
5. If Level 1+, generate `script.js` following the matching pattern from js-generation SKILL.md
6. If generating JS, also apply the "HTML Requirements for Interactive Patterns" from js-generation SKILL.md — add the required data attributes and interactive HTML elements to the HTML generated in Step 5
7. If generating JS, also apply the "CSS Requirements for Interactive Patterns" from js-generation SKILL.md — add `:focus-visible`, active states, and scroll-snap CSS to the CSS generated in Step 6

### Step 8 — Write files

1. Create `components/{component-name}/` directory
2. Write `index.html` with the generated HTML
3. Write `style.css` with the generated CSS
4. If JS was generated in Step 7, write `script.js` with the generated JavaScript

### Step 9 — Update registry

1. Read `@${CLAUDE_PLUGIN_ROOT}/skills/persistence/SKILL.md` (Register Component section)
2. Build the registry entry:
   - `name`: the kebab-case component name
   - `description`: the description used during generation
   - `type`: the **registry type** from Step 3's mapping table — one of `section`, `card`, `form`, `nav`, `footer`, `hero`, `custom` (the schema enum). Writing a generation type like `pricing` here fails schema validation.
   - `tags`: inferred from name, description, and generation type — always include the generation type itself (e.g., `["pricing", "comparison", "tiers"]`)
   - `files`: object with `html` and `css` paths; `js` set to `components/{component-name}/script.js` if JS was generated, `null` otherwise
   - `hasJs`: `true` if JS was generated in Step 7, `false` otherwise
   - `acssTokensUsed`: array of all ACSS custom property names referenced in the generated CSS (e.g., `["--primary", "--space-l", "--text-m"]`)
   - `createdAt`: current ISO 8601 datetime (or keep existing value if overwriting)
3. If overwriting an existing component, replace the matching entry in the `components` array
4. Write back to `.etch-components/registry.json` following the Write Registry procedure

### Step 9b — Validate before presenting

Run the mechanical check on the written component:

```bash
node ${CLAUDE_PLUGIN_ROOT}/scripts/validate.js components/{component-name}/ --html   # add --acss when ACSS mode is ON
```

`--acss` enforces the hard gate: hardcoded design values and unconfirmed ACSS class names are errors. **Fix every error and re-run before Step 10** — do not present output that fails its own gate. Warnings are advisory; mention them in the summary if they matter.

### Step 10 — Present summary

Present the full output in this order:

1. **Generated HTML** — fenced code block:
   ````html
   <!-- generated HTML -->
   ````

2. **Generated CSS** — fenced code block:
   ````css
   /* generated CSS */
   ````

3. **Generated JS** (if JS was generated in Step 7) — fenced code block:
   ````javascript
   // generated JS
   ````

4. **ACSS Tokens Used** — list all ACSS custom properties referenced in the CSS:
   ```
   --primary, --space-l, --text-m, ...
   ```

5. **Files written** — show the paths (include `script.js` if generated):
   ```
   components/{component-name}/index.html
   components/{component-name}/style.css
   components/{component-name}/script.js  (if generated)
   ```

6. If the component type was classified as Level 0 and no JS was generated, note:
   > "This component type does not require JavaScript interactivity."

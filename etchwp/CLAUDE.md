# Etch WP Component Builder — Project Rules

Single source of truth for markup/CSS/JS rules lives in the skills. This file is a router plus the few non-negotiables that apply everywhere. When anything here seems to conflict with a skill, the skill wins.

## Output paths (pick by situation)

| Path | Command | When | Skill chain |
|------|---------|------|-------------|
| **Live build** | `/etch` | An Etch builder tab is (or can be) connected via the Etch Connector | `etch-connector` + `acss-detection` + generation skills |
| **Paste markup** | `/section` | No connector; user pastes Section > Container markup into Etch | `section` + `html-generation` + `etch-conventions` |
| **Offline component** | `/generate` | Standalone HTML/CSS/JS component files | `html-generation` + `css-generation` + `js-generation` |
| **Legacy Etch-JSON import** | manual | Only when the user explicitly asks for an `etch-import.json` | `docs/instructions.md` + `scripts/html-to-json.js` |

## Class convention (canonical — details in `skills/etch-conventions`)

- **BEM names everything.** Block = `<purpose>-section` (or component name); flat `__elem` on every structural element; `--modifier` for variants. Never `&__parent__child`.
- **ACSS mode ON** (AutomaticCSS detected — see `skills/acss-detection`): styling comes from **ACSS utility classes** in the markup; custom CSS only where no utility exists, and then only with `var(--acss-token)` values. Never invent a utility or token name — verify in `skills/css-generation/references/acss-classes.md` / `acss-tokens.md`.
- **ACSS mode OFF**: BEM-only markup, styling in a BEM-scoped stylesheet with a local custom-property block (see `skills/css-generation`, "Non-ACSS fallback").

## Non-negotiables (all paths)

1. **Section > Container root.** Every section is `<section>` containing exactly one Container `<div>`; content lives in the container. In Etch these carry `data-etch-element="section|container"` and Etch's default layout — never hand-roll section widths, side padding, or inter-section margins.
2. **Text always in `etch/text`** (JSON/live paths) — never in an element's `innerHTML`.
3. **Never hardcode design values** (hex colors, px spacing) — always `var(--token)`. Exception: pure layout math (`fr`, `aspect-ratio`, `z-index`).
4. **Verify token names before use.** Common traps: `--border-radius` (wrong) → `--radius`; `--space-xxl` (3.x) → `--space-2xl` (4.x); `--primary-trans-20` (removed) → `color-mix(in oklch, var(--primary) 20%, transparent)`.
5. **Saving in live mode**: authored changes stay in the builder buffer — call `etch.saveAsync()` only when the user explicitly asks to save.

## Reference files

| Priority | File | Usage |
|----------|------|-------|
| 1 | `skills/css-generation/references/acss-tokens.md` | All ACSS 4.x tokens — check BEFORE choosing any token |
| 1 | `skills/css-generation/references/acss-classes.md` | All ACSS 4.x utility classes |
| 1 | `skills/etch-conventions/references/section-patterns.md` | 7 structural HTML templates |
| 1 | `skills/etch-conventions/references/grid-system.md` | ACSS 12-column grid |
| 1 | `skills/etch-connector/references/` | Connector CLI, `etch.*` API, eval recipes |
| 2 | `docs/instructions.md` | Legacy Etch-JSON: components, props, conditions, slots, loops, animations, sliders |
| 2 | `docs/patterns/INDEX.md` | 51 official Etch patterns (JSON) |
| 3 | `docs/automaticcss-docs.md` | Full ACSS 4.x docs — fallback only when priority-1 files don't answer |
| 3 | `docs/etchwp-docs.md` | Full Etch docs (incl. `_etch-connector_*`, `_public-api_*`) — fallback |

Never load the two priority-3 mega-files whole; search them for the specific section.

## CLI

```bash
node scripts/validate.js <component-dir> --html --acss   # HTML+CSS check with the ACSS hard gate enforced (run when ACSS mode is ON)
node scripts/validate.js <component-dir> --html          # same, without ACSS enforcement (ACSS mode OFF)
node scripts/validate.js <file.json|dir>                 # validate legacy Etch JSON
node scripts/html-to-json.js <component-dir>             # legacy: HTML → etch-import.json
node scripts/registry.js init|add|list|search|info|stats
```

`--acss` is the only mechanical enforcement of the hard gate: it fails on hardcoded design values and on classes that are neither BEM nor confirmed ACSS utilities. Run it before presenting `/generate` output whenever ACSS mode is ON.

## Legacy Etch-JSON import (only on explicit request)

The pre-connector JSON pipeline (`scripts/html-to-json.js` + `docs/instructions.md` + `docs/global-styles.json`) uses its own conventions that apply **nowhere else**:
- Double class on children: global + BEM (`heading about__heading`); the 31 global classes' CSS is copied verbatim from `docs/global-styles.json`.
- Style IDs: 7 lowercase alphanumeric chars; native readonly `etch-section-style` / `etch-container-style` / `etch-flex-div-style`; `s4gkacs` figure reset.
- One BEM parent style per section holding all layout/overrides with `&__` nesting, `:has(> &) { container-type: inline-size }`, `@container` queries.
- Validate with `node scripts/validate.js <file> --legacy-json`.
Outputs go to `output/components/{name}/` (`index.html`, `style.css`, `script.js`, `etch-import.json`).

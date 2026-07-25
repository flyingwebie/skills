---
name: etchwp
description: >
  Etch + AutomaticCSS component generator with live Etch Connector building. Builds directly
  in a connected Etch builder tab (/etch), or produces paste-ready section markup (/section)
  and standalone components (/generate) — always with correct BEM naming, enforced ACSS 4.x
  tokens/utilities when AutomaticCSS is detected, semantic structure, container-query responsive
  design, and accessibility defaults. Use when user mentions "etch", "etch connector", "component",
  "generate", "section", "hero", "pricing", "card", "nav", "footer", "acss", "automatic css",
  or any component generation task.
---

# etchwp

Generates production-ready Etch + ACSS components — live in the builder via the Etch Connector, or as paste-ready markup/files — with correct BEM naming, enforced ACSS token usage (when ACSS is detected), semantic HTML, vanilla JS, and container-query responsive design.

## Commands

| Command | Description | File |
|---------|-------------|------|
| `/etch` | Build live in a connected Etch builder tab via the Etch Connector (ACSS enforced) | `commands/etch.md` |
| `/section` | Generate paste-into-Etch Section > Container markup with builder metadata | `commands/section.md` |
| `/generate` | Generate a production-ready Etch component (HTML/CSS/JS files) | `commands/generate.md` |
| `/library` | Search, filter, paste, or push previously generated components | `commands/library.md` |

## Skills

| Skill | Description | File |
|-------|-------------|------|
| `etch-connector` | Transport layer for the Etch Connector CLI: lifecycle, eval contract, saveAsync rules, verification loop | `skills/etch-connector/SKILL.md` |
| `acss-detection` | Detects AutomaticCSS (connector skills registry / filesystem / ask) and persists the forced-ACSS mode | `skills/acss-detection/SKILL.md` |
| `etch-conventions` | Canonical Class Convention + Etch best practices: Section > Container, AutoBEM, container queries, accessibility | `skills/etch-conventions/SKILL.md` |
| `html-generation` | Semantic HTML, ACSS-mode-aware classes (BEM + verified utilities, or BEM-only) | `skills/html-generation/SKILL.md` |
| `css-generation` | BEM-scoped CSS with ACSS Hard Gate (verified tokens only) and non-ACSS fallback | `skills/css-generation/SKILL.md` |
| `js-generation` | Vanilla ES2020+ JavaScript with event delegation and async patterns | `skills/js-generation/SKILL.md` |
| `section` | Wraps generated sections with `data-etch-element` + base64 `data-etch-context` builder metadata | `skills/section/SKILL.md` |
| `persistence` | `.etch-components/` registry + config.json (ACSS mode, push-state) | `skills/persistence/SKILL.md` |

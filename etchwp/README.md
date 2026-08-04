# 🧱 etchwp

**Etch + AutomaticCSS component builder for WordPress**

Builds live in a connected Etch tab · or hands you paste-ready markup · always BEM, always verified ACSS tokens

[![Version](https://img.shields.io/badge/version-2.0.0-3F7EE0?style=flat-square)](./.claude-plugin/plugin.json)
[![Type](https://img.shields.io/badge/type-plugin-8A4FFF?style=flat-square)](https://docs.claude.com/en/docs/claude-code/plugins)
[![Commands](https://img.shields.io/badge/commands-4-16A34A?style=flat-square)](#-commands)
[![Skills](https://img.shields.io/badge/skills-8-EA580C?style=flat-square)](#-skills)
[![ACSS](https://img.shields.io/badge/AutomaticCSS-4.x%20hard%20gate-DC2626?style=flat-square)](#-the-acss-hard-gate)
[![Patterns](https://img.shields.io/badge/official%20patterns-51-F59E0B?style=flat-square)](./docs/patterns/INDEX.md)
[![Author](https://img.shields.io/badge/by-Flying%20Web%20Solutions-0EA5E9?style=flat-square)](https://flyingweb.ie)

> **Codex CLI:** invoke `$etchwp <etch|section|generate|library> [arguments]`. Claude Code keeps the existing `/etchwp:<workflow>` commands.

---

## 🧭 What it does

Describe a section in plain English; etchwp produces **production-ready Etch markup** — semantic HTML, flat BEM naming, container-query responsive design, accessibility defaults, and vanilla JS where interaction is needed.

The thing that makes it different: **when AutomaticCSS is installed, ACSS usage is not a preference — it is enforced.** Every utility class and every token is verified against the shipped 4.x reference before it reaches your site. Hardcoded hex values and invented token names are treated as generation errors, not style choices.

---

## 🔀 Three output paths

Pick by situation. Same generation pipeline, different delivery.

```mermaid
flowchart TD
    A["💬 describe a section"] --> B{"Etch tab connected?"}
    B -->|yes| C["⚡ /etch — live build via Connector"]
    B -->|no| D{"files or paste markup?"}
    D -->|paste| E["📋 /section — Section then Container + metadata"]
    D -->|files| F["📁 /generate — html · css · js"]
    C --> G["🔍 detect ACSS"]
    E --> G
    F --> G
    G --> H["🧱 html-generation → 🎨 css-generation → ⚙️ js-generation"]
    H --> I["🗄️ .etch-components/registry.json"]
    I --> J["📚 /library — search · paste · push"]
```

| Path | Command | When | Output |
|---|---|---|---|
| ⚡ **Live build** | `/etch` | A builder tab is (or can be) connected | Blocks created in the tab via the `etch.*` API |
| 📋 **Paste markup** | `/section` | No connector; you paste into Etch | `Section > Container` with base64 `data-etch-context` |
| 📁 **Offline component** | `/generate` | Standalone files | `index.html`, `style.css`, `script.js` |
| 🗃️ **Legacy JSON** | manual | Only on explicit request | `etch-import.json` |

---

## 📋 Commands

| Command | Does | Args |
|---|---|---|
| ⚡ `/etchwp:etch` | Build live in a connected Etch tab (ACSS enforced) | `<what to build> \| status \| connect` |
| 📋 `/etchwp:section` | Paste-into-Etch `Section > Container` markup with builder metadata | `<section purpose> [--site <path>] [--save <file>]` |
| 📁 `/etchwp:generate` | Full component as HTML/CSS/JS files + registry entry | `<component-name> [description] [--type <t>] [--no-js]` |
| 📚 `/etchwp:library` | Search, filter, paste, or push previously generated components | `[term] [--type] [--tag] [--paste <name>] [--push <name>]` |

---

## 🚨 The ACSS hard gate

When [AutomaticCSS](https://automaticcss.com) is detected, generation switches into enforced mode:

| Rule | Meaning |
|---|---|
| 🎨 **Styling lives in utility classes** | Every utility verified in [`acss-classes.md`](./skills/css-generation/references/acss-classes.md) |
| 🎯 **Custom CSS only where no utility exists** | And then only with verified `var(--acss-token)` values |
| 🚫 **No hardcoded design values** | No hex, no px spacing. Exception: pure layout math (`fr`, `aspect-ratio`, `z-index`) |
| ✅ **No invented names** | Class or token not in the reference = generation error |

> [!WARNING]
> Common token traps, all silently wrong if you guess.

| ❌ Wrong | ✅ Correct |
|---|---|
| `--border-radius` | `--radius` |
| `--space-xxl` (3.x) | `--space-2xl` (4.x) |
| `--primary-trans-20` (removed) | `color-mix(in oklch, var(--primary) 20%, transparent)` |

**ACSS off?** Markup stays BEM-only and styling drops into a BEM-scoped stylesheet with a local custom-property block.

The gate is mechanically enforced — not just prompted:

```bash
node scripts/validate.js <component-dir> --html --acss
```

---

## 🧩 Non-negotiables

Applied on every path, regardless of ACSS mode:

1. 🏗️ **Section > Container root** — every section is a `<section>` containing exactly one Container `<div>`. Never hand-roll section widths, side padding, or inter-section margins.
2. 📝 **Text always in `etch/text`** — never in an element's `innerHTML`.
3. 🎨 **Never hardcode design values** — always `var(--token)`.
4. 🔍 **Verify token names before use** — check the priority-1 references first.
5. 💾 **Never auto-save in live mode** — `etch.saveAsync()` runs only when you explicitly ask. Changes stay live-but-unsaved in the builder buffer.

---

## 🏷️ Naming convention

```
Block      →  <purpose>-section    (or the component name)
Element    →  block__elem          flat, on every structural element
Modifier   →  block--variant
```

> Flat elements only. `&__parent__child` is never correct.

---

## 📚 Skills

| Skill | Responsibility |
|---|---|
| 🔌 [`etch-connector`](./skills/etch-connector/SKILL.md) | Transport for the Etch Connector CLI — lifecycle, eval contract, `saveAsync` rules, verification loop |
| 🔍 [`acss-detection`](./skills/acss-detection/SKILL.md) | Detects AutomaticCSS (connector registry → filesystem → ask) and persists the forced mode |
| 📐 [`etch-conventions`](./skills/etch-conventions/SKILL.md) | Canonical class convention, Section > Container, AutoBEM, container queries, accessibility |
| 🧱 [`html-generation`](./skills/html-generation/SKILL.md) | Semantic HTML, landmarks, heading hierarchy, ACSS-mode-aware classes |
| 🎨 [`css-generation`](./skills/css-generation/SKILL.md) | BEM-scoped CSS with the ACSS hard gate, non-ACSS fallback |
| ⚙️ [`js-generation`](./skills/js-generation/SKILL.md) | Vanilla ES2020+, event delegation, async patterns |
| 📋 [`section`](./skills/section/SKILL.md) | Wraps output with `data-etch-element` + base64 `data-etch-context` builder metadata |
| 🗄️ [`persistence`](./skills/persistence/SKILL.md) | `.etch-components/` registry + `config.json` (ACSS mode, push state) |

---

## 📖 Reference library

| Priority | File | Use |
|:--:|---|---|
| 1️⃣ | [`acss-tokens.md`](./skills/css-generation/references/acss-tokens.md) | All ACSS 4.x tokens — check **before** choosing any token |
| 1️⃣ | [`acss-classes.md`](./skills/css-generation/references/acss-classes.md) | All ACSS 4.x utility classes |
| 1️⃣ | [`section-patterns.md`](./skills/etch-conventions/references/section-patterns.md) | 7 structural HTML templates |
| 1️⃣ | [`grid-system.md`](./skills/etch-conventions/references/grid-system.md) | ACSS 12-column grid |
| 1️⃣ | [`etch-connector/references/`](./skills/etch-connector/references/) | Connector CLI, `etch.*` API, eval recipes |
| 2️⃣ | [`docs/patterns/INDEX.md`](./docs/patterns/INDEX.md) | **51 official Etch patterns** (JSON) |
| 2️⃣ | [`docs/instructions.md`](./docs/instructions.md) | Legacy Etch-JSON: props, conditions, slots, loops, animations, sliders |
| 3️⃣ | `docs/automaticcss-docs.md` | Full ACSS 4.x docs — fallback only |
| 3️⃣ | `docs/etchwp-docs.md` | Full Etch docs — fallback only |

Never load the priority-3 mega-files whole — search them for the specific section.

### 🎠 Bundled pattern categories

`hero` (9) · `interactive` (10) · `features` (5) · `pricing` (4) · `testimonials` (5) · `content` (4) · `blog` (4) · `footer` (2) · `avatars` (2) · `team` · `headers` · `ctas` · `process` · `introductions` · `squeeze-pages` · `animations`

Plus **20 Swiper.js slider effects** in [`docs/patterns/sliders/`](./docs/patterns/sliders/) — coverflow, tinder, panorama, cards-stack, material, shutters, super-flow, expo — with their minified CSS/JS.

---

## 🛠️ CLI

```bash
node scripts/validate.js <component-dir> --html --acss   # HTML+CSS with the ACSS hard gate (ACSS mode ON)
node scripts/validate.js <component-dir> --html          # same, without ACSS enforcement
node scripts/validate.js <file.json|dir>                 # validate legacy Etch JSON

node scripts/html-to-json.js <component-dir>             # legacy: HTML → etch-import.json
node scripts/registry.js init|add|list|search|info|stats # component registry
```

---

## 🗄️ Persistence

```
.etch-components/
├── config.json        # ACSS mode, push state
└── registry.json      # component metadata: name, type, description, tags, tokens used
```

Every command reads the registry before operating and writes back after completing. `/library` queries it instead of scanning the filesystem — so search returns rich metadata instantly.

---

## 🚀 Install

```bash
claude plugin marketplace add flyingwebie/skills
claude plugin install etchwp
```

Single session, no install:

```bash
claude --plugin-dir /path/to/skills/etchwp
```

### Requirements

| Need | Why |
|---|---|
| WordPress + [Etch](https://etchwp.com) | Target builder |
| [AutomaticCSS 4.x](https://automaticcss.com) | Optional — enables the hard gate when present |
| `@digital-gravy/etch-connector` (via `npx`) | Only for `/etch` live building |
| Node 18+ | `scripts/validate.js`, `registry.js` |

---

## 🗂️ Structure

```
etchwp/
├── .claude-plugin/plugin.json
├── commands/
│   └── etch.md  section.md  generate.md  library.md
├── skills/
│   ├── etch-connector/      # + references: connector-cli, eval-recipes, public-api
│   ├── acss-detection/
│   ├── etch-conventions/    # + references: grid-system, section-patterns
│   ├── html-generation/
│   ├── css-generation/      # + references: acss-tokens, acss-classes
│   ├── js-generation/
│   ├── section/             # + scripts: etch-attrs.ts (+ tests)
│   └── persistence/         # + schemas: registry.json
├── docs/
│   ├── patterns/            # 51 official patterns + 20 slider effects
│   ├── automaticcss-docs.md
│   ├── etchwp-docs.md
│   ├── swiperjs.md
│   └── instructions.md      # legacy Etch-JSON pipeline
├── scripts/
│   └── validate.js  html-to-json.js  registry.js  split-patterns.js
├── CLAUDE.md                # project rules router
└── SKILL.md
```

---

Part of [**FWS Skills & Plugins**](../README.md) · built by [Flying Web Solutions](https://flyingweb.ie)

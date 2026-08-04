# 🎨 magic-ui-ux

**Psychology-driven UI/UX design for Codex CLI and Claude Code**

Cognitive psychology decides the structure · Google Stitch executes the pixels · your design tokens keep it coherent

[![Version](https://img.shields.io/badge/version-1.2.0-3F7EE0?style=flat-square)](./.claude-plugin/plugin.json)
[![Type](https://img.shields.io/badge/type-plugin-8A4FFF?style=flat-square)](https://docs.claude.com/en/docs/claude-code/plugins)
[![Commands](https://img.shields.io/badge/commands-7-16A34A?style=flat-square)](#-commands)
[![Skills](https://img.shields.io/badge/skills-7-EA580C?style=flat-square)](#-skills)
[![Psychology](https://img.shields.io/badge/psychology%20skills-14-EC4899?style=flat-square)](#-the-14-psychology-skills)
[![MCP](https://img.shields.io/badge/MCP-Google%20Stitch-F59E0B?style=flat-square)](#-requirements)
[![Author](https://img.shields.io/badge/by-Flying%20Web%20Solutions-0EA5E9?style=flat-square)](https://flyingweb.ie)

> **Codex CLI:** invoke `$magic-ui-ux <branding|design|iterate|image|video|sync|export> [arguments]`. Claude Code keeps `/magic-ui-ux:<workflow>`. Without Google Stitch tools, the Codex workflow produces the design specification and marks screen execution as pending.

---

## 🧭 What it does

Most AI design tools generate something that *looks* fine. This one decides **what goes where and why** before anything gets rendered.

Two disciplines, deliberately kept apart:

| | 🧠 UX | 💎 UI |
|---|---|---|
| **Question** | How do users think, decide, hesitate? | How does it look and move? |
| **Input** | Page type, section type, conversion intent | UX brief + design tokens |
| **Output** | Section-by-section layout brief with cognitive rationale | Premium screens via Stitch MCP |
| **Owner** | UX Agent | UI Agent |

Psychology informs structure first. Visual design executes it second. Never the other way round.

---

## 🔁 The pipeline

```mermaid
flowchart TD
    A["🎨 /branding — niche, URL, or screenshot"] --> B["🗄️ .ui-ux/tokens.json + branding.md"]
    B --> C["✏️ /design &lt;pages&gt;"]
    C --> D["📐 section plan"]
    D --> E["🧠 psychology-router — picks 2-4 of 14 skills per section"]
    E --> F["🧠 UX Agent — layout brief + rationale"]
    F --> G["📝 copy-generation — human approves"]
    G --> H["💎 UI Agent — Stitch prompt + screens"]
    H --> I["🗄️ .ui-ux/state.json"]
    I --> J["🔄 /iterate — variants or edits"]
    I --> K["🖼️ /image · 🎞️ /video"]
    I --> L["🔃 /sync · 📤 /export"]
```

---

## 📋 Commands

| Command | Does | Args |
|---|---|---|
| 🎨 `/magic-ui-ux:branding` | Generate or reverse-engineer a design system | `[niche] [--from-url <url>] [--from-screenshot <path>]` |
| ✏️ `/magic-ui-ux:design` | Design pages end-to-end through the UX → UI pipeline | `<pages> [--copy <file>]` |
| 🔄 `/magic-ui-ux:iterate` | Generate variants, or edit screens with change requests | `<page> [--variants \| --edit <changes>]` |
| 🖼️ `/magic-ui-ux:image` | Rich JSON visual specs from text, reference images, or both | `<description> [--page] [--section] [--from-image <path>]` |
| 🎞️ `/magic-ui-ux:video` | Scroll-driven video-style site specs | `<page> --sequences <json-file>` |
| 🔃 `/magic-ui-ux:sync` | Reconcile local state with the Stitch project, detect drift | `[--fix]` |
| 📤 `/magic-ui-ux:export` | Export screen data and metadata | `<page\|--all> [--site]` |

> [!TIP]
> Start with `/branding`. Every other command refuses to run blind — they read `.ui-ux/` first and will send you back if there is no design system yet.

---

## 🧠 The 14 psychology skills

The router never dumps all 14 at a section. It picks **2–4 relevant ones**, capped hard.

| # | Skill | Lens |
|:--:|---|---|
| 1 | `cognitive-load` | Manage complexity to prevent overwhelm |
| 2 | `hicks-law` | Fewer choices, faster decisions |
| 3 | `cognitive-fluency-psychology` | Make information easy to process |
| 4 | `cognitive-biases` | Leverage systematic thinking patterns |
| 5 | `halo-effect-psychology` | First impressions colour everything after |
| 6 | `loss-aversion-psychology` | Frame around what users might lose |
| 7 | `visual-cues-cta-psychology` | Direct attention to key actions |
| 8 | `trust-psychology` | Build credibility, reduce skepticism |
| 9 | `social-proof-psychology` | Peer behaviour drives action |
| 10 | `progressive-disclosure` | Reveal complexity gradually |
| 11 | `hooked-model` | Habit-forming interaction loops |
| 12 | `fogg-behavior-model` | Align motivation, ability, trigger |
| 13 | `curiosity-gap` | Information gaps that drive engagement |
| 14 | `status-quo-bias` | Defaults and inertia, used deliberately |

### 🗺️ Routing map (excerpt)

| Section | Primary skills (always) | Secondary (context-dependent) |
|---|---|---|
| hero | cognitive-load · curiosity-gap · visual-cues-cta | halo-effect · loss-aversion |
| pricing | loss-aversion · cognitive-biases · hicks-law | trust · social-proof |
| testimonials | social-proof · trust · halo-effect | cognitive-fluency |
| cta | visual-cues-cta · loss-aversion · fogg-behavior | curiosity-gap · cognitive-load |
| contact/form | fogg-behavior · cognitive-load · trust | progressive-disclosure · hicks-law |
| faq | progressive-disclosure · cognitive-fluency | trust · cognitive-load |

Full table (15 section types) plus page-type modifiers: [`section-skill-map.md`](./skills/psychology-router/references/section-skill-map.md)

**Selection rules** — primaries are non-negotiable · secondaries promote on high-conversion intent, above the fold, or explicit request · **hard cap of 4 per section** · blog/content drops to 2.

---

## 🤖 Agents

| Agent | Role |
|---|---|
| 🧠 [**UX Agent**](./agents/ux-agent.md) | Applies the routed psychology skills to produce a section-by-section layout brief with cognitive rationale for every decision |
| 💎 [**UI Agent**](./agents/ui-agent.md) | Consumes the UX brief + design tokens, crafts the Stitch prompt, generates and verifies screens |

The UX Agent always runs first. The UI Agent never invents structure.

---

## 📚 Skills

| Skill | Responsibility |
|---|---|
| 🎨 [`branding`](./skills/branding/SKILL.md) | Design systems from a niche description or a reference site, using 100 industry design rules |
| 🧭 [`psychology-router`](./skills/psychology-router/SKILL.md) | Routes each section to its 2–4 relevant psychology skills |
| 📝 [`copy-generation`](./skills/copy-generation/SKILL.md) | Psychology-aligned headlines, body, CTAs — mandatory human approval before use |
| 🗄️ [`persistence`](./skills/persistence/SKILL.md) | Manages `.ui-ux/` — tokens, state, screen references |
| ✨ [`animation`](./skills/animation/SKILL.md) | Per-page animation choreography: Framer Motion, GSAP, Swup.js, Lenis |
| 🖼️ [`image-generation`](./skills/image-generation/SKILL.md) | JSON visual specs translating photography parameters into rich image guidance |
| 🎞️ [`video-to-website`](./skills/video-to-website/SKILL.md) | Scroll-driven site specs: canvas frame rendering, ScrollTrigger pin/scrub, Lenis |

---

## 🗄️ Persistence

`.ui-ux/` is the **single source of truth**. It survives across sessions, and cross-page coherence comes entirely from reading it before generating anything.

```
.ui-ux/
├── tokens.json          # colors, typography, spacing, component patterns
├── state.json           # screens, pages, Stitch IDs, statuses
├── branding.md          # human-readable design system
├── briefs/              # {page}-ux-brief.md — one per page
├── references/          # reference screenshots and assets
└── exports/             # /export output
```

> [!IMPORTANT]
> Always read `.ui-ux/` before any design operation. Never design blind.

---

## 🧩 Design philosophy

1. **UX and UI are distinct disciplines.** Psychology informs structure. Visual design executes it. Never conflate them.
2. **Design consistency is non-negotiable.** `.ui-ux/` is the only source of truth for every operation.
3. **Human-in-the-loop keeps the designer in control.** AI proposes, human decides. Copy is always approved. Branding choices are confirmed.
4. **Reference-driven beats blank-canvas.** Reverse-engineering a great existing design produces a better baseline than generating from nothing.

---

## 🚀 Install

```bash
claude plugin marketplace add flyingwebie/skills
claude plugin install magic-ui-ux
```

Single session, no install:

```bash
claude --plugin-dir /path/to/skills/magic-ui-ux
```

### Requirements

| Need | Why |
|---|---|
| [Google Stitch MCP](https://stitch.withgoogle.com) | Screen generation, variants, edits, export |
| Claude Code | Commands, agents, hooks |

Stitch MCP tools used: `create_project` · `generate_screen_from_text` · `edit_screens` · `generate_variants` · `get_project` · `list_screens` · `get_screen` · `list_projects`

> [!NOTE]
> `/video` does **not** need Stitch. It produces scroll-driven animation specs (GSAP ScrollTrigger, canvas frame sequences, Lenis) — not visual screens.

---

## ⚡ Quick start

```bash
# 1 — establish the design system
/magic-ui-ux:branding "B2B SaaS for logistics teams"
# or reverse-engineer one you like
/magic-ui-ux:branding --from-url https://linear.app

# 2 — design pages
/magic-ui-ux:design homepage,pricing,contact

# 3 — explore alternatives
/magic-ui-ux:iterate pricing --variants

# 4 — refine
/magic-ui-ux:iterate homepage --edit "tighten the hero, move social proof above the fold"

# 5 — ship the data out
/magic-ui-ux:export --all --site
```

---

## 🗂️ Structure

```
magic-ui-ux/
├── .claude-plugin/plugin.json
├── commands/
│   └── branding.md  design.md  iterate.md
│       image.md  video.md  sync.md  export.md
├── agents/
│   ├── ux-agent.md          # psychology-based layout decisions
│   └── ui-agent.md          # Stitch screen generation from briefs
├── skills/
│   ├── branding/            # + references: industry rules, token generation,
│   │                        #   theme mapping, reference extraction, stitch prompts
│   ├── psychology-router/   # + references: section-skill-map, skill-summaries
│   ├── copy-generation/
│   ├── persistence/         # + schemas: tokens.json, state.json
│   ├── animation/
│   ├── image-generation/
│   └── video-to-website/
├── CLAUDE.md                # plugin context and rules
└── SKILL.md
```

---

Part of [**FWS Skills & Plugins**](../README.md) · built by [Flying Web Solutions](https://flyingweb.ie)

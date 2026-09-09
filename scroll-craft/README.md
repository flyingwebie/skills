# 🎬 scroll-craft

**Premium scroll-driven landing pages for Codex CLI and Claude Code**

The wheel is a scrubber · the page is a film with real text on top · every section behaves differently enough that the visitor keeps going

[![Version](https://img.shields.io/badge/version-0.3.0-3F7EE0?style=flat-square)](./.claude-plugin/plugin.json)
[![Type](https://img.shields.io/badge/type-plugin-8A4FFF?style=flat-square)](https://docs.claude.com/en/docs/claude-code/plugins)
[![Commands](https://img.shields.io/badge/commands-4-16A34A?style=flat-square)](#-commands)
[![Skills](https://img.shields.io/badge/skills-concept%20%C2%B7%20build-8A4FFF?style=flat-square)](#-the-two-skills)
[![Grammars](https://img.shields.io/badge/page%20grammars-8-EA580C?style=flat-square)](#-the-eight-page-grammars)
[![Engine](https://img.shields.io/badge/engine-scrollcraft.js-EC4899?style=flat-square)](#-the-engine)
[![Assets](https://img.shields.io/badge/assets-kie.ai%20optional-F59E0B?style=flat-square)](#-requirements)
[![Author](https://img.shields.io/badge/by-Flying%20Web%20Solutions-0EA5E9?style=flat-square)](https://flyingweb.ie)

> **Codex CLI:** invoke `$scroll-craft <concept|build|verify|doctor> [arguments]`. Claude Code keeps `/scroll-craft:<workflow>`. Without a kie.ai key the workflow still builds from the assets you supply; only generation is skipped.

---

## 🧭 What it does

Most AI-built scroll pages are one device applied to a whole page: the same diorama, the same centred copy, the same `01 / 06` counter. This plugin refuses that. It decides **what the visitor should feel, act by act**, before it decides what moves.

| | 🧠 Plan | 🎞️ Build | 🔬 Prove |
|---|---|---|---|
| **Question** | What is this page, and what should it do to somebody? | What moves, and where is the one bespoke thing? | Does it hold at every scroll position? |
| **Input** | Eight interview answers, or explicit delegation | The brief, the grammar, the assets | The build folder |
| **Output** | `BRIEF.md` with the feeling curve, the peak, the tell-someone sentence | Real HTML on the scrollcraft engine, themed by tokens | Contact sheets, dead-scroll and contrast reports, the feel-check diff |

Four rules are the spine:

1. **Variety is the product.** At least four device families, never the same one twice in a row.
2. **The world is photographic** unless the brand is genuinely illustrated. Clay diorama is banned as a default.
3. **No continuous camera chain** unless the brief is literally one journey. Vary the device and the cut disappears for free.
4. **A different world is not a different page.** Structure is chosen deliberately, and the fingerprint gate proves it.

---

## 🔁 The pipeline

```mermaid
flowchart TD
    subgraph concept ["🧠 concept"]
    A["🗣️ Step 0 — interview, or self-author under delegation"] --> B["📝 BRIEF.md — feeling curve · peak · tell-someone sentence"]
    B --> C["🧩 Grammar — one of eight, and why the other seven lost"]
    C --> D["✨ Signature move — bespoke, coded in the page"]
    D --> E["🔏 Fingerprint gate — 4 of 6 dimensions against every prior build"]
    E --> F["🎬 Score — a device per beat, curve first → CONCEPT.md"]
    end
    subgraph build ["🎬 build"]
    G["🖼️ Assets — supplied, or generated through kie.ai, every one looked at"]
    G --> H["🧱 Real HTML on scrollcraft.js + scrollcraft.css"]
    H --> I["🔬 shoot.mjs — desktop · phone · reduced motion"]
    I --> J["👁️ Read the sheets · feel check · fix · shoot again"]
    J --> K["📒 Report + FINGERPRINTS.md row"]
    end
    F --> G
```

---

## 📋 Commands

| Command | Does | Args |
|---|---|---|
| 🧠 `/scroll-craft:concept` | First half: brief, journey, grammar, feeling curve, signature move, gate, score. Writes `BRIEF.md` + `CONCEPT.md` | `<name> [--delegate] [--from <assets folder>]` |
| 🎬 `/scroll-craft:build` | Second half: assets, real HTML, harness, feel check, report, registry row. Needs the concept files | `<name> [--from <assets folder>] [--port 4500]` |
| 🔬 `/scroll-craft:verify` | Serve a build and screenshot every scroll position, three passes | `<build folder> [--port 4500] [--per-act 6]` |
| 🩺 `/scroll-craft:doctor` | Preflight: node, full ffmpeg, Playwright and Chrome, key, workspace | |

> [!TIP]
> A whole page is `concept` then `build`. `build` refuses to start without `BRIEF.md` and `CONCEPT.md`, so the page can never be built before it has a feeling curve, a grammar and a signature move.
>
> `--delegate` is for "use your judgment". The brief is written as *Self-authored under explicit creative delegation* and the interview is skipped. Without it, the eight questions are asked in one pass.

---

## 🧠 The two skills

| | 🧠 `concept` | 🎬 `build` |
|---|---|---|
| **Owns** | Steps 0 to 2 | Bootstrap and Steps 3 to 5 |
| **Does** | Interview or delegated brief, journey beats, one of eight grammars, feeling curve with one peak, bespoke signature move, fingerprint gate, score table | Assets supplied or generated, real HTML on the engine, three harness passes, feel check, report, registry row |
| **Writes** | `BRIEF.md`, `CONCEPT.md` | the page, `assets/`, `lab/`, a `FINGERPRINTS.md` row |
| **Never** | Generates or writes markup | Starts without the two concept files |

The `scroll-craft` skill is the entry point and holds what both halves read: references, engine, scripts, templates.

---

## 🧩 The eight page grammars

A grammar is what a page **is**. Two pages in the same grammar feel related whatever their palettes. Pick one, never blend two.

| # | Grammar | The scroll feels like | Forbids |
|:--:|---|---|---|
| 1 | Filmic one-shot | A film you push through | Visible sequence, hard cuts, more than one entry point |
| 2 | Chaptered editorial | Turning pages | Continuous drift, scrub hero, magnetic CTA |
| 3 | Live surface | Operating the product | Marketing chrome, kinetic headlines, fake dashboards |
| 4 | Continuous world | One space that never cuts | Section boundaries, anything scrolling over the canvas |
| 5 | Typographic poster | Words at wildly different weights | Photographic ground, scrub, cards |
| 6 | Gallery / catalog | Walking a room | The argument-shaped pin, persuasion in labels |
| 7 | Split stage | Watching a balance tip | Full-bleed before the resolve, a symmetric close |
| 8 | Rhythmic cutlist | A cut every second | Any pin, any dwell, acts over 1.4 viewport-heights |

Filmic one-shot carries a burden of proof: four early builds all drifted to it, so choosing it again means saying why the other seven did not fit. Full detail in [`uniqueness.md`](./skills/scroll-craft/references/uniqueness.md).

---

## 💓 The feeling curve

Written **before** any act exists. One line per act: the emotion, then what on screen causes it.

```
1  Recognition   their own kitchen counter at 7am, shot at eye height
2  Fatigue       the two containers, the mess, held still while copy names it
3  Delight       a wipe, and the whole frame is one cold can, condensation running
4  Trust         macro texture at a scale the eye cannot get in a shop
5  Appetite      the flavours travelling sideways, each one landing whole
6  Resolve       everything stops, one can, one line, one place to buy it
```

Two adjacent acts with the same feeling means one is filler. One act is the **peak**: it gets the asset budget, the silence before it, and the most scroll room. The ending resolves and holds. Method in [`feel.md`](./skills/scroll-craft/references/feel.md).

---

## 🎛️ The device kit

| Device | Does |
|---|---|
| `scrub` | The wheel scrubs a clip; dense-GOP encodes so seeking is instant |
| `pin` | The frame holds while cues advance on `--sc-p` |
| `pan` | Vertical scroll, lateral travel |
| `reveal` | A wipe as a change of state |
| `kinetic` | Type that assembles line by line |
| `parallax` | Cut-out planes at different rates; where the premium feel comes from |
| `count` | Real numbers only, landing on scroll |
| `flow` + `in` | Ordinary sections, done well |
| `tilt` · `magnet` · `spotlight` | Pointer devices, gated to fine pointers |
| `drift` | The ground colour moves with you |
| worldflight | One fixed stage, legs that crossfade, no seams |

The engine reads `data-sc-*` attributes off **your** markup and never generates DOM. Details in [`devices.md`](./skills/scroll-craft/references/devices.md) and [`worldflight.md`](./skills/scroll-craft/references/worldflight.md).

---

## 🔬 Verification

Not optional. A scroll page has no single state, and the failures live between the two frames you happened to look at.

```bash
cd <build> && npm i playwright-core            # once
S=skills/scroll-craft/scripts
node $S/serve.mjs --root <build> --port 4500 &
node $S/shoot.mjs --url http://localhost:4500 --out <build>/lab/shots
node $S/shoot.mjs --url http://localhost:4500 --out <build>/lab/mobile --width 390 --height 844
node $S/shoot.mjs --url http://localhost:4500 --out <build>/lab/reduced --reduced-motion
```

The harness reports **dead scroll**, **cues that never reach full opacity**, **frozen clips**, and **contrast measured on the composited page at the worst frame**. Bespoke fixed stages publish `data-sc-verify-state` so their timeline is checked too. Then the sheets are read by eye and the feel check is run cold. What a green run does not cover: a real phone.

---

## 🔏 The fingerprint gate

Every build appends a row to `<workspace>/FINGERPRINTS.md`: grammar, nav treatment, hero device, act-sequence shape, close pattern, signature move. A new build must differ from **every** existing row on at least 4 of 6. If it fails, the plan changes, never the log.

---

## 🗄️ Workspace

Builds and the registry live in one directory, resolved in this order:

1. `SCROLLCRAFT_HOME`
2. the nearest `.scrollcraft.json` walking up from the cwd: `{ "workspace": "/abs/path" }`
3. `<git root>/scrollcraft`

```bash
node skills/scroll-craft/scripts/workspace.mjs --ensure     # prints it, creates it, seeds the registry
```

```
<workspace>/
├── FINGERPRINTS.md
└── builds/<name>/
    ├── BRIEF.md
    ├── index.html
    ├── scrollcraft.js  scrollcraft.css        # copied engine, never edited
    ├── assets/
    └── lab/                                   # shots, mobile, reduced, sheet.png, report.json
```

---

## 🧱 The engine

`engine/scrollcraft.js` and `engine/scrollcraft.css` are copied into each build. The CSS is the taste floor: six colour roles, two type families, a 4px spacing scale, three elevation steps, themed browser surfaces. Theme by overriding tokens:

```css
:root {
  --sc-canvas: #0A0806;  --sc-surface: #16110E;
  --sc-ink:    #F5EBDD;  --sc-ink-soft: #A2968A;
  --sc-accent: #FF5A3D;  --sc-accent-ink: #15110F;
  --sc-font-display: "Archivo", system-ui, sans-serif;
  --sc-font-text:    "Geist", system-ui, sans-serif;
}
```

Bespoke behaviour lives in the page, driven off `--sc-p` and your own `data-sc-*`. The engine is never edited per project.

---

## 🚀 Install

### Direct, with the `skills` CLI

The fastest route for any agent that reads `SKILL.md` files: Claude Code, Codex, Cursor, Gemini CLI, and the rest. Pull the three skills straight from this repo:

```bash
npx skills add flyingwebie/skills --skill scroll-craft --skill concept --skill build
```

Add `-g` to install for every project instead of the current one, or `-a claude-code` / `-a codex` to target one agent. `npx skills list` shows what is installed and `npx skills update` pulls the latest version.

> [!NOTE]
> This installs the skills only. The `/scroll-craft:*` slash commands come with the plugin routes below; with the CLI route you invoke the skills by name (`concept`, then `build`) and the router skill `scroll-craft` points at the shared references, engine and scripts.

### Claude Code plugin

```bash
claude plugin marketplace add flyingwebie/skills
claude plugin install scroll-craft
```

Single session, no install:

```bash
claude --plugin-dir /path/to/skills/scroll-craft
```

### Codex plugin

```bash
codex plugin marketplace add flyingwebie/skills
codex plugin add scroll-craft@fws-skills
```

### Requirements

| Need | Why | Optional |
|---|---|---|
| node 18+ | every script | no |
| ffmpeg, full build with libx264 | scrub encodes, posters, contact sheets | no |
| playwright-core + Chrome | the verification harness | for verification |
| `KIE_AI_API_KEY` | generating stills and clips through kie.ai | yes, own assets need no key |

Run `/scroll-craft:doctor` and it tells you which of these are missing and what each one blocks.

---

## ⚡ Quick start

```bash
# 1 — preflight and workspace
/scroll-craft:doctor

# 2 — plan a page from the interview, then build it
/scroll-craft:concept sonder-studio
/scroll-craft:build sonder-studio

# 3 — or hand over creative direction and build from your own assets
/scroll-craft:concept mandalorian --delegate --from ./scenes/mandalorian/assets
/scroll-craft:build mandalorian --from ./scenes/mandalorian/assets

# 4 — reshoot after edits
/scroll-craft:verify scrollcraft/builds/mandalorian --port 4531
```

---

## 💡 Examples

Eight briefs that use the range. Each one names the grammar it should land on and the kind of signature move the concept should invent, so you can tell a good concept from a re-skin.

### 🥤 A canned cold brew, filmic one-shot

```bash
/scroll-craft:concept nightjar-coffee
# interview answers: "calm then a jolt", "one cold can, condensation running",
# "the site where the can opens and the whole page goes cold"
/scroll-craft:build nightjar-coffee
```

Grammar: filmic one-shot, earned by a single linear argument. Peak: the wipe to one cold can. Signature move: scroll velocity raises the frost on the can and it thaws when you stop.

### 🎬 A streaming series, continuous world from cut-out layers

```bash
/scroll-craft:concept mandalorian --delegate --from ./scenes/mandalorian/assets
/scroll-craft:build mandalorian --from ./scenes/mandalorian/assets --port 4531
```

Grammar: continuous world, built from eight alpha planes made with the `scene-layers` skill. Peak: the ship's ramp frame flies past you and the desert opens. Signature move: the pram is its own plane on a slower scroll clock that trails behind and drifts toward the cursor. Verified at 27 desktop, 19 phone and 15 reduced-motion positions.

### 🪑 A furniture maker, gallery / catalog

```bash
/scroll-craft:concept hollow-oak --from ./photos/pieces
/scroll-craft:build hollow-oak --from ./photos/pieces
```

Grammar: gallery. The nav is an index of objects that jumps. Every piece gets the same label schema: `Oak. Air-dried 18 months. Hand-oiled.` Signature move: a tape measure that unrolls along the bottom edge as you scroll and stamps each piece's real width on it.

### 📊 An observability tool, live surface

```bash
/scroll-craft:concept tracelight
/scroll-craft:build tracelight
```

Grammar: live surface. No marketing chrome, no 6rem headline. The page is the product running on clearly labelled sample data, and scroll advances its state: the log fills, one panel resolves the trace, the noise falls away. The close is a real input with a cursor in it.

### 🎟️ A music festival, rhythmic cutlist

```bash
/scroll-craft:concept lowtide-festival --from ./footage/2025
/scroll-craft:build lowtide-festival --from ./footage/2025
```

Grammar: rhythmic cutlist. Sixteen sections under 1.4 viewport-heights each, no pin, no dwell. Peak: the one held frame of the crowd, the only slow moment on the page. Signature move: a departures-board style line-up in the fixed bar that unfurls and populates across the whole scroll, so the peak lives in the chrome while the acts keep cutting.

### ⚖️ A payroll switch, split stage

```bash
/scroll-craft:concept clearpay-vs-spreadsheets
/scroll-craft:build clearpay-vs-spreadsheets
```

Grammar: split stage. Two columns held in tension the whole way, both carrying real content. The divider is the chrome and carries the argument's progress. The close is the collapse: the divider travels to one edge and the CTA lives in the winning column.

### ✍️ A studio manifesto, typographic poster

```bash
/scroll-craft:concept studio-manifesto
/scroll-craft:build studio-manifesto
```

Grammar: typographic poster. No photography, no scrub, no cards. One word at 40vw, then a paragraph at 16px, then silence. Signature move: a wordmark the pointer can pull apart, letters with different masses, settling back into perfect lockup on release.

### 🌿 A landscape design firm, chaptered editorial

```bash
/scroll-craft:concept fieldwork-gardens --from ./brand-kit
/scroll-craft:build fieldwork-gardens --from ./brand-kit
```

Grammar: chaptered editorial. Title page with no media above the fold, a folio in the margin, hard cuts between chapters. Signature move: an SVG survey drawing whose stroke is drawn by scroll, survey to plan to planting, with the dimension lines arriving last.

### Codex, same briefs

```text
$scroll-craft concept nightjar-coffee
$scroll-craft build nightjar-coffee
$scroll-craft verify scrollcraft/builds/nightjar-coffee --port 4500
```

> [!NOTE]
> Two of these on the same registry would have to differ on 4 of 6 fingerprint dimensions. That is the point: the eight above share no grammar, no nav treatment and no close pattern, so all eight can coexist in one workspace.

---

## 🗂️ Structure

```
scroll-craft/
├── .claude-plugin/plugin.json
├── .codex-plugin/plugin.json
├── commands/
│   └── concept.md  build.md  verify.md  doctor.md
├── skills/concept/SKILL.md      # Steps 0-2: brief, journey, grammar, curve, move, gate, score
├── skills/build/SKILL.md        # bootstrap + Steps 3-5: assets, page, verify, report, row
├── skills/scroll-craft/
│   ├── SKILL.md                 # entry point and router
│   ├── CHANGELOG.md             # dated findings that changed the skill
│   ├── engine/                  # scrollcraft.js, scrollcraft.css
│   ├── references/              # devices, worlds, uniqueness, feel, taste, hero-depth, assets,
│   │                            # worldflight, verify, approved-collection, template.html, method-full.md
│   ├── scripts/                 # doctor, workspace, kie, encode, serve, shoot, worldflight-assert
│   └── templates/               # FINGERPRINTS.md seed
├── CLAUDE.md
├── SKILL.md
└── README.md
```

---

## 🙏 Origin

The method, engine and references are adapted from Nate Herk's `scroll-craft` skill, public release 0.3.0. The changelog inside the skill records every build finding that shaped it. Pairs with the FWS `scene-layers` skill, which produces the cut-out layer packs a layered scroll world is built from.

---

Part of [**FWS Skills & Plugins**](../README.md) · built by [Flying Web Solutions](https://flyingweb.ie)

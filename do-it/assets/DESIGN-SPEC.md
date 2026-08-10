# Do-it visual assets — shared design spec

Every SVG in this directory follows this file. Read it before drawing anything.

## Hard technical rules

- **Self-contained SVG.** No external fonts, no `<image href>` to a remote URL, no CSS imports, no scripts. The file must render identically offline.
- **Fonts:** `font-family="ui-sans-serif, -apple-system, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif"` on every text element (or once on a parent `<g>`). Monospace where the content is code or a path: `ui-monospace, 'SF Mono', Menlo, Consolas, monospace`.
- **Text is `<text>`, never paths.** It must be selectable and re-editable.
- Set `width`, `height`, **and** `viewBox` on the root `<svg>`, plus `xmlns="http://www.w3.org/2000/svg"`.
- Opaque background: a full-bleed `<rect>` in the canvas colour as the first child. These get rasterised to PNG for publishing — a transparent background renders black on dark backgrounds.
- No text smaller than **16px** at the stated canvas size. These are read on phones.
- Never rely on colour alone to carry meaning — pair it with a label, an icon shape, or position.

## Palette

| Token | Hex | Use |
| --- | --- | --- |
| `canvas` | `#0B1220` | page background |
| `surface` | `#141D2E` | card / node fill |
| `surface-2` | `#1C2740` | nested or secondary fill |
| `border` | `#2A3category` | — see below |
| `border` | `#2A3550` | 1px node outlines |
| `ink` | `#F2F5FA` | primary text |
| `ink-muted` | `#94A3B8` | secondary text, captions |
| `blue` | `#3F7EE0` | Do-it primary — the happy path |
| `cyan` | `#0EA5E9` | verification, scripts, mechanical gates |
| `amber` | `#F59E0B` | human decisions, checkpoints, grill |
| `green` | `#22C55E` | pass / green gate |
| `red` | `#EF4444` | refuted / red gate / blocked |
| `violet` | `#A78BFA` | autonomous loop, subagents |

Dark canvas throughout. These are published on Medium, which shows both themes, and a dark card with a light border reads correctly in both.

## Style

- Rounded rectangles, `rx="10"`, 1px stroke in `border`, fill `surface`.
- Arrows: 2px stroke, one shared `<marker>` arrowhead per file, defined once in `<defs>`.
- Generous space. An empty margin of at least 40px on every edge.
- Every diagram carries a **title** (28–40px, `ink`) and a one-line **subtitle** (18–20px, `ink-muted`).
- Bottom-right corner of every asset, 14–16px, `ink-muted`: `Do-it v0.13 · flyingweb.ie`.
- No drop shadows, no gradients except a single subtle one allowed on the feature image only. No emoji.
- Label anything that is a real file or command in monospace, exactly as it appears in the repo — `scripts/verify-report.sh`, `/do-it:loop`, `.do-it/progress.md`.

## Accuracy

These illustrate a real tool. Do not invent commands, filenames, or steps. Everything you draw must appear in the brief you were given. If a brief seems to be missing something, draw only what is there.

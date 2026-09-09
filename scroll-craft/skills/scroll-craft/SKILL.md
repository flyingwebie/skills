---
name: scroll-craft
description: >
  Entry point for the scroll-craft plugin: premium scroll-driven landing pages
  in two halves, `concept` (brief, journey, page grammar, feeling curve,
  signature move, fingerprint gate, score) and `build` (assets, real HTML on
  the scrollcraft engine, screenshot verification, report, registry row).
  Use for "scrollcraft", "scroll craft", "layered hero", "premium hero",
  "cinematic hero", "scrollytelling", "scroll animation site", "Apple-style
  landing page", "3D scroll world", "interactive landing page", "make my brand
  a scroll experience", "this looks like a template", or any request for a
  website that feels like an experience rather than a document.
allowed-tools: Bash, Read, Write, Edit, Glob, Grep, AskUserQuestion
---

# scroll-craft

> **Codex CLI:** invoke `$scroll-craft <concept|build|verify|doctor> [arguments]`
> and read the matching workflow in `../../commands/`. Resolve
> `${CLAUDE_PLUGIN_ROOT}` to the installed plugin root; scripts live at
> `<plugin root>/skills/scroll-craft/scripts/`. Claude Code keeps
> `/scroll-craft:<workflow>`. Where a workflow names a Claude tool, use the
> nearest Codex capability; where it names a subagent, run the step locally.

Scroll is the only input every visitor already knows how to use. This plugin
treats it as a timeline: the wheel is a scrubber, the page is a film with real
text on top, and each section behaves differently enough that the visitor keeps
going to find out what the next one does.

The work is two skills, run in order:

| Skill | Does | Writes |
|---|---|---|
| [`concept`](../concept/SKILL.md) | Interview or delegated brief, visitor journey, one of eight page grammars, feeling curve with one peak, bespoke signature move, fingerprint gate, score table. No generation, no markup. | `BRIEF.md`, `CONCEPT.md` |
| [`build`](../build/SKILL.md) | Bootstrap, assets (supplied or generated), real HTML on the engine, the screenshot harness on desktop, phone and reduced motion, the feel check, the report, the registry row. | the page, `assets/`, `lab/`, a `FINGERPRINTS.md` row |

A request for a whole page runs `concept` then `build`. A request to plan,
rethink, or critique runs `concept` alone. A request to generate, fix, reshoot
or verify runs `build`, and `build` refuses to start without the two concept
files.

## What lives here

This folder is the shared material both skills read:

- `references/`: devices, worlds, uniqueness (the grammars and the gate),
  feel (the curve and the peak), taste (the floor), hero-depth, assets,
  worldflight, verify, approved-collection, the HTML template, and
  `method-full.md`, the original single-document method for anyone who wants
  the whole argument in one read.
- `engine/`: `scrollcraft.js` and `scrollcraft.css`. Copied into every build,
  never edited per project.
- `scripts/`: `doctor`, `workspace`, `kie`, `encode.sh`, `serve`, `shoot`,
  `worldflight-assert`.
- `templates/`: the `FINGERPRINTS.md` seed.
- `CHANGELOG.md`: dated findings that changed the method.

## The four rules that do not move

1. **Variety is the product.** At least four device families, never the same
   one twice in a row.
2. **The world is photographic** unless the brand is genuinely illustrated.
3. **No continuous camera chain** unless the brief is literally one journey.
4. **A different world is not a different page.** Structure is decided in
   `concept` and proven by the fingerprint gate.

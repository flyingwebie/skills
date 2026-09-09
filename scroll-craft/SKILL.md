---
name: scroll-craft
description: >
  Plugin index for scroll-craft: premium scroll-driven landing pages. Use when
  the user asks for a cinematic hero, a scrollytelling page, a layered or
  parallax hero, an Apple-style landing page, a 3D scroll world, or a site that
  feels like an experience rather than a document.
---

# scroll-craft

Scroll is the only input every visitor already knows. This plugin treats it as
a timeline: the wheel is a scrubber, the page is a film with real text on top,
and each section behaves differently enough that the visitor keeps going.

## Commands

| Command | Description |
|---------|-------------|
| `/scroll-craft:concept` | First half: brief, journey, page grammar, feeling curve with one peak, signature move, fingerprint gate, score. Writes `BRIEF.md` and `CONCEPT.md` |
| `/scroll-craft:build` | Second half: assets, real HTML on the engine, the screenshot harness, the feel check, the report, the registry row. Needs the two concept files |
| `/scroll-craft:verify` | Serve a build and screenshot every scroll position on desktop, phone and reduced motion, then read the sheets |
| `/scroll-craft:doctor` | Preflight: node, full ffmpeg, Playwright and Chrome, the KIE key, the resolved workspace |

## Skills

| Skill | Description |
|-------|-------------|
| `concept` | Steps 0 to 2: the brief (interviewed or delegated), the journey, the grammar and why the other seven lost, the feeling curve and the peak, the signature move, the fingerprint gate, the score table |
| `build` | Bootstrap and Steps 3 to 5: assets, the page, verification on desktop, phone and reduced motion, the feel check, the report, the fingerprint row |
| `scroll-craft` | The entry point and the shared material both halves read: references, engine, scripts, templates, changelog |

A whole page is `concept` then `build`. `build` refuses to start without
`BRIEF.md` and `CONCEPT.md`.

## What comes out

A build folder holding `BRIEF.md`, one real HTML page on the scrollcraft
engine, its assets, and a `lab/` of contact sheets. Every build appends a row
to the workspace `FINGERPRINTS.md` so the next one cannot repeat its skeleton.

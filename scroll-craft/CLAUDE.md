# scroll-craft Plugin

## What This Plugin Does

scroll-craft builds premium scroll-driven landing pages. It plans the visitor
journey, chooses a page grammar, writes a feeling curve with one engineered
peak, invents a bespoke signature move, generates or grades assets, writes real
semantic HTML on a token-driven engine, and verifies the page by screenshotting
every scroll position.

## Two skills, in order

- **concept** owns Steps 0 to 2. It interviews or self-authors the brief,
  writes the journey, picks the grammar, writes the feeling curve, invents the
  signature move, runs the fingerprint gate, and writes the score. Output:
  `BRIEF.md` and `CONCEPT.md`. It generates nothing and writes no markup.
- **build** owns bootstrap and Steps 3 to 5. It reads those two files, makes
  or grades the assets, writes the page, runs the harness, does the feel
  check, reports, and appends the registry row. It stops if the concept files
  are missing.
- **scroll-craft** is the entry point and holds the shared references,
  engine, scripts and templates.

## Non-negotiables

1. **The brief comes first.** No asset is generated before `BRIEF.md` exists.
   Interview the user, or self-author under explicit creative delegation and
   say so at the top of the file.
2. **Grammar is a decision, not a default.** Eight grammars exist. Filmic
   one-shot carries a burden of proof because four early builds all drifted to
   it. The report says why the other seven lost.
3. **Curve before devices.** The feeling curve is written before any act is
   planned. One peak, with silence before it and the most scroll room.
4. **One signature move per build.** Bespoke, coded in the page, driven off
   `--sc-p` or the page's own state. A kit parameter change does not count.
5. **The engine is never edited per project.** `engine/scrollcraft.js` and
   `engine/scrollcraft.css` are copied into the build and themed with tokens.
6. **Nothing ships unverified.** The harness runs on desktop, phone and
   reduced motion, the contact sheets are read by eye, and the report says
   what a green run does not cover: a real phone.
7. **The fingerprint gate holds.** A new build differs from every existing
   row on at least 4 of 6 dimensions. Change the plan, never the log.

## Plugin Architecture

```
scroll-craft/
  CLAUDE.md                     # this file
  SKILL.md                      # plugin index
  README.md
  .claude-plugin/plugin.json
  .codex-plugin/plugin.json
  commands/
    concept.md                  # /scroll-craft:concept
    build.md                    # /scroll-craft:build
    verify.md                   # /scroll-craft:verify
    doctor.md                   # /scroll-craft:doctor
  skills/concept/SKILL.md       # Steps 0-2: brief, journey, grammar, curve, move, gate, score
  skills/build/SKILL.md         # bootstrap + Steps 3-5: assets, page, verify, report, row
  skills/scroll-craft/
    SKILL.md                    # entry point and router
    CHANGELOG.md                # dated findings that changed the skill
    engine/                     # scrollcraft.js + scrollcraft.css (copy, never edit)
    references/                 # devices, worlds, uniqueness, feel, taste, hero-depth, assets,
                                # worldflight, verify, approved-collection, template.html,
                                # method-full.md (the original single-document method)
    scripts/                    # doctor, workspace, kie, encode, serve, shoot, worldflight-assert
    templates/                  # FINGERPRINTS.md seed
```

## Workspace

Builds and the fingerprint registry live in one directory, resolved in this
order: `SCROLLCRAFT_HOME`, the nearest `.scrollcraft.json` walking up from the
cwd, then `<git root>/scrollcraft`. Pin it per project with:

```json
{ "workspace": "/absolute/path/to/scrollcraft" }
```

Run `node skills/scroll-craft/scripts/workspace.mjs --ensure` once.

## External dependencies

| Need | Why | Optional |
|---|---|---|
| node 18+ | every script | no |
| ffmpeg, full build | scrub encodes, posters, contact sheets | no |
| playwright-core + Chrome | the verification harness | for verification |
| `KIE_AI_API_KEY` | generating imagery through kie.ai | yes, own assets need no key |

## Companion skills

- `scene-layers` produces the cut-out layer packs (sky, ridge, town, wings,
  portal, corners, icons) that a layered scroll world is built from.
- `magic-ui-ux` owns the psychology-led layout brief when the page is a
  product site rather than a cinematic one.

---
description: "Preflight for scroll-craft: node, full ffmpeg, Playwright and Chrome, the KIE key, and the resolved workspace"
allowed-tools: Bash, Read
argument-hint: ""
---

# /scroll-craft:doctor

Run the preflight and report each line plainly. Required failures block a
build; optional items only block the part of the workflow that needs them.

```bash
node ${CLAUDE_PLUGIN_ROOT}/skills/scroll-craft/scripts/doctor.mjs
node ${CLAUDE_PLUGIN_ROOT}/skills/scroll-craft/scripts/workspace.mjs
```

What each item gates:

| Item | Needed for |
|---|---|
| node 18+ | everything |
| ffmpeg, full build with libx264 and the filter set | encoding scrub clips, posters, contact sheets |
| playwright-core and Chrome | the verification harness |
| `KIE_AI_API_KEY` | generating imagery only; building from the user's own assets needs no key |
| workspace | where builds and `FINGERPRINTS.md` live; pin it with a `.scrollcraft.json` at the project root |

Say which items are missing and what they block. Do not work around a missing
item silently.

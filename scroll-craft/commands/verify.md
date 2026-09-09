---
description: "Serve a scroll-craft build and screenshot every scroll position on desktop, phone and reduced motion"
allowed-tools: Read, Bash, Glob
argument-hint: "<build folder> [--port 4500] [--per-act 6]"
---

# /scroll-craft:verify

Run the verification harness against a build and read the results. A scroll
page has no single state; every position is a different frame, and the
failures live between the two you happened to look at.

Read `${CLAUDE_PLUGIN_ROOT}/skills/scroll-craft/references/verify.md` first.

## Steps

1. Install the one dependency inside the build folder if it is missing:
   ```bash
   cd <build folder> && npm i playwright-core
   ```
2. Serve and shoot, three passes:
   ```bash
   S=${CLAUDE_PLUGIN_ROOT}/skills/scroll-craft/scripts
   node $S/serve.mjs --root <build folder> --port <port> &
   node $S/shoot.mjs --url http://localhost:<port> --out <build folder>/lab/shots --per-act <n>
   node $S/shoot.mjs --url http://localhost:<port> --out <build folder>/lab/mobile --width 390 --height 844
   node $S/shoot.mjs --url http://localhost:<port> --out <build folder>/lab/reduced --reduced-motion
   ```
   For a worldflight page also run `node $S/worldflight-assert.mjs --url http://localhost:<port>`.
3. Read what the harness reports: dead scroll, cues that never reach full
   opacity, frozen clips, contrast at the worst frame, console errors, failed
   requests.
4. **Open and actually look at each `sheet.png`.** The harness proves a clip
   advances; it cannot tell you the composition is good or the page means
   anything. Then read the full-size frames at the hero, the peak, and the
   close.
5. Run the feel check from `references/feel.md` section 6: one word per act,
   cold, then diff against the curve in `BRIEF.md`.
6. Report what was verified and what was not. Headless Chrome is not a phone;
   say so.

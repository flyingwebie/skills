---
description: "Build and verify a scroll-driven landing page from its concept: assets, real HTML on the scrollcraft engine, screenshot harness, report, registry row"
allowed-tools: Read, Write, Edit, Glob, Grep, Bash, Task
argument-hint: "<name> [--from <assets folder>] [--port 4500]"
---

# /scroll-craft:build

Run the second half of scroll-craft. The deliverable is a verified page in
`<workspace>/builds/<name>/` and a row in the fingerprint registry.

Read `${CLAUDE_PLUGIN_ROOT}/skills/build/SKILL.md` and follow it in order.
It is the authority; this command only sets the entry conditions.

## Preconditions

`BRIEF.md` and `CONCEPT.md` must exist in the build folder. If either is
missing, stop and tell the user to run `/scroll-craft:concept <name>` first.
Do not improvise a brief inside this command.

## Arguments

- `<name>`: the build folder under the workspace.
- `--from <folder>`: the user's photos, footage or brand kit. Use them before
  generating anything.
- `--port`: the port for the verification server. Default 4500.

## Order of work

1. Bootstrap: run the preflight, resolve the workspace, copy the engine.
   ```bash
   node ${CLAUDE_PLUGIN_ROOT}/skills/scroll-craft/scripts/doctor.mjs
   node ${CLAUDE_PLUGIN_ROOT}/skills/scroll-craft/scripts/workspace.mjs
   ```
2. Step 3: assets. Generate with `scripts/kie.mjs` only when a key exists and
   the concept calls for it. Look at every asset before using it.
3. Step 4: the page. Real HTML from the template, themed by tokens, the
   signature move coded in the page, the engine untouched.
4. Step 5: verify. Run `/scroll-craft:verify` on the build, read the sheets,
   run the feel check against `BRIEF.md`, fix, shoot again.
5. Report as the skill describes, then append the row to
   `<workspace>/FINGERPRINTS.md`.

## Hard stops

- No page without the signature move and the peak the concept named.
- No delivery without all three harness passes and the sheets read by eye.
- Say what a green run does not cover: a real phone.

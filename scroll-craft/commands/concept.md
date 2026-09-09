---
description: "Plan a scroll-driven landing page: brief, journey, page grammar, feeling curve with one peak, signature move, fingerprint gate, score"
allowed-tools: Read, Write, Edit, Glob, Grep, Bash, AskUserQuestion, WebFetch
argument-hint: "<name> [--delegate] [--from <assets folder>]"
---

# /scroll-craft:concept

Run the first half of scroll-craft. Nothing is generated and no markup is
written; the deliverable is `BRIEF.md` and `CONCEPT.md` in the build folder.

Read `${CLAUDE_PLUGIN_ROOT}/skills/concept/SKILL.md` and follow it in order.
It is the authority; this command only sets the entry conditions.

## Arguments

- `<name>`: the build name. Becomes `<workspace>/builds/<name>/`.
- `--delegate`: the user has handed over creative direction. Write the brief
  as `Self-authored under explicit creative delegation` and skip the
  interview. Without it, ask the eight questions in one pass.
- `--from <folder>`: assets the user already owns. Note them in the brief so
  the concept plans around real material rather than generation.

## Order of work

1. Resolve the workspace and read the registry:
   ```bash
   node ${CLAUDE_PLUGIN_ROOT}/skills/scroll-craft/scripts/workspace.mjs --ensure
   ```
2. Step 0: the brief. Interview or self-author. Write `BRIEF.md`.
3. Step 1: the journey, four to seven beats.
4. Step 2: pick the grammar and say why the other seven lost, invent the
   signature move, run the fingerprint gate against every row, write the
   feeling curve, then the score table.
5. Write `CONCEPT.md` and give the short summary the skill describes.

## Hard stops

- No interview questions the user already answered; no invented quotations.
- No grammar by default: filmic one-shot needs a stated reason.
- No plan that fails the gate. Change the plan, never the registry.

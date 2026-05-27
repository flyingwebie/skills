# Do-it Philosophy

The four mantras (borrowed from Fission-AI/OpenSpec):

> **Fluid, not rigid.**
> **Iterative, not waterfall.**
> **Easy, not complex.**
> **Brownfield-first.**

Plus the Iron Law (borrowed from obra/superpowers):

```
NO PRODUCTION CODE WITHOUT A FAILING TEST FIRST
```

And the stop signal (borrowed from snarktank/ralph):

```
<promise>COMPLETE</promise>
```

That's it. Everything else in this plugin is a tool to live by those four lines.

## What "fluid not rigid" means in Do-it

The workflow looks linear (PRD → Grill → Design → Build → Review → Iterate) but it's not. You can:

- Skip `/do-it:design` for projects with no UI.
- Skip `/do-it:grill` if you're confident in the PRD (you'll pay for it later, but you can).
- Run `/do-it:map` mid-project to refresh the codebase map.
- Run `/do-it:prd` again to update specs as understanding deepens.
- Hop between interactive (`/do-it:build`) and autonomous (`/do-it:ralph`) modes at any time.

**Gates are within iterations (TDD, review verdicts), not between them.**

## What "iterative not waterfall" means

Each `/do-it:build` produces **one change**. A change is a folder under `.do-it/changes/<YYYY-MM-DD-id>/` containing proposal, design notes, tasks, and a delta spec. When the change passes review, it's archived and its delta merges into `.do-it/specs/`.

You never edit specs directly. You propose a change, review it, archive it. The spec is always a consequence of past changes.

## What "easy not complex" means

Defaults are aggressive:

- Lite spec is the default — full spec only when you opt in.
- Plain markdown, no DSL.
- One shell script for the loop runner.
- One curated set of design skills, not 63.
- Auto-installed status line.
- Docs maintained as a side-effect of building, not a separate workflow.

## What "brownfield-first" means

`/do-it:map` is a first-class command, not a bolted-on import script. It:

- Detects existing GSD/Superpowers/Ralph state and migrates it.
- Walks the codebase with 4 parallel subagents.
- Produces a structured map (`.do-it/codebase/`) that all later commands can read.
- Doesn't require a PRD to run — you can map first, write the PRD later, with the map as context.

## The two ownership boundaries

```
.do-it/    Do-it owns this. The user reads; Do-it writes.
docs/      LLM owns this. The user reads; the LLM writes & lints. (Karpathy's LLM Wiki principle.)
```

Anything else in the project root is **the user's code** and Do-it touches it only through specified changes.

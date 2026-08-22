---
description: Adversarially challenge whatever's in front — PRD, change proposal, or design spec. Hunts gaps, contradictions, scope creep before code is written.
argument-hint: [target: prd|change-id|design] [--deep] [focus-area-optional]
allowed-tools: Read, Write, Edit, Bash, Grep, Glob, Task, WebSearch, AskUserQuestion, TodoWrite
---

# /do-it:grill — challenge it before you build it

A fix at the spec layer is cheap. The same fix after code exists is not. This command is adversarial by design.
The user invoked it for pushback, not for validation.

Follow `${CLAUDE_PLUGIN_ROOT}/skills/grill/SKILL.md`.

## Arguments

- `$1` (optional) — the target: `prd` (default), a `change-id` (`2026-05-26-add-oauth`), or `design`.
- `--deep` — run all six attacks, **fanned out as three lenses in one message**. Then one refuter runs. Before
  it may drop a finding, it must quote the artifact text that answers the finding. Without `--deep`, the first
  PRD grill takes the fast path · right-sizing and acceptance sharpness · F1 only · one context · no subagent
  (skill § Fast path).
- `$2` (optional) — a focus area inside the target (`auth`, `data model`, `MVP scope`). A named focus implies the
  full attack set, fanned out.

A Change target and a Design target always run the full fanned-out set.

The three lenses are `clarity`, `coverage`, and `shape`. Each one carries two of the six attacks. A deep grill
costs 4 agents rather than 7, and it loses no hunt.

Only a finding the refuter kept reaches you as a question. The fast path stays serial because it protects your
attention, not your tokens.

When the target artifact is missing, say which command creates it.

## Outcome

The command updates the artifact in place. A resolved question becomes content. An unresolved question becomes
a tracked Open Question, and it blocks the dependent work. The grill writes no code.

## Next

PRD → `/do-it:design` (UI) or `/do-it:build`. Change → `/do-it:build`. Design → `/do-it:build`. Or hand off with
`/do-it:ralph`.

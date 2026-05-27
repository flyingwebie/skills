---
description: Adversarially challenge whatever's in front — PRD, change proposal, or design spec. Hunts gaps, contradictions, scope creep before code is written.
argument-hint: [target: prd|change-id|design] [focus-area-optional]
allowed-tools: Read, Write, Edit, Grep, Glob, WebSearch, AskUserQuestion, TodoWrite
---

# /do-it:grill — Challenge it before you build it

The grill step exists because **specs always look fine until someone tries to build from them**. Cheap to fix at the spec layer, expensive after code is written.

Adversarial by design. The user invoked this because they want pushback, not validation.

## Process

Read the skill file at `${CLAUDE_PLUGIN_ROOT}/skills/grill/SKILL.md` and follow the protocol.

**Arguments:**
- `$1` (optional) — what to grill. Options:
  - `prd` (default) → grill `.do-it/specs/prd.md`
  - `change-id` (e.g. `2026-05-26-add-oauth`) → grill that change's proposal + design + tasks
  - `design` → grill `.do-it/design/system.md` + tokens
- `$2` (optional) — focus area within the target (e.g. `auth`, `data model`, `MVP scope`).

If no arguments, default to grilling the PRD.

## Prerequisites

The target artifact must exist. If it doesn't, tell the user which command to run first.

## Outcome

The target artifact is updated in place. Resolved questions become content; unresolved ones become tracked Open Questions that block dependent work until answered.

This step does NOT write code. It only updates spec-layer artifacts.

## Next step

After grilling:

- PRD → run `/do-it:design` (if UI) or `/do-it:build` (no UI).
- Change → run `/do-it:build` on the change.
- Design → run `/do-it:build` to apply the design system.

Or run `/do-it:ralph` to hand off to the autonomous loop.

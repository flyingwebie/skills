---
description: Adversarially challenge whatever's in front — PRD, change proposal, or design spec. Hunts gaps, contradictions, scope creep before code is written.
argument-hint: [target: prd|change-id|design] [--deep] [focus-area-optional]
allowed-tools: Read, Write, Edit, Grep, Glob, WebSearch, AskUserQuestion, TodoWrite
---

# /do-it:grill — Challenge it before you build it

Cheap to fix at the spec layer, expensive after code exists. Adversarial by design — the user invoked this for pushback, not validation.

Follow `${CLAUDE_PLUGIN_ROOT}/skills/grill/SKILL.md`.

## Arguments

- `$1` (optional) — target: `prd` (default) | `change-id` (e.g. `2026-05-26-add-oauth`) | `design`.
- `--deep` — run all six attacks. Without it, the first PRD grill runs the fast path: right-sizing + acceptance sharpness on F1 only (skill § Fast path).
- `$2` (optional) — focus area within the target (`auth`, `data model`, `MVP scope`). Naming one implies the full attack set.

Target artifact missing → say which command creates it.

## Outcome

The artifact is updated in place. Resolved questions become content; unresolved ones become tracked Open Questions blocking dependent work. No code is written.

## Next

PRD → `/do-it:design` (UI) or `/do-it:build`. Change → `/do-it:build`. Design → `/do-it:build`. Or hand off with `/do-it:ralph`.

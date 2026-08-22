---
name: status
description: >
  Read-only briefing of the current Do-it project — features, current change,
  gates, live preview, spec coverage, recent activity, suggested next move.
  Run by /do-it:status. Never writes anything.
version: 0.3.0
---

# Status — the read-only dashboard

Walks `.do-it/` and prints one briefing. **Never write anything during `/do-it:status`** — hard rule; the scripts below are read-only too. Cheapest command in the plugin; keep it that way.

## Step 1 — Read

| Source | For |
|---|---|
| `.do-it/specs/_meta.json` | name, `spec_version`, platforms, review + maintenance policy |
| `.do-it/specs/prd.md` | §7 features · §10 open questions |
| `.do-it/changes/` (excl. `archive/`) + each `tasks.md` | open work |
| `.do-it/changes/archive/` | completed work |
| `.do-it/specs/<domain>/spec.md` | coverage |
| `.do-it/preview.json` | live UI url/device — stale if its pid is dead |
| newest `*.png` under `.do-it/preview/` | last screenshot |
| `.do-it/design/audit.md`, `.do-it/loop-memo.md` | if present |

Recent activity is a fixed-cost read — never the whole file:

```bash
grep -nE '^### (Review|Gate|Iteration|Retrospective|Decision needed|Needs grill)|^- \[?[0-9]' \
  .do-it/progress.md | tail -8
```

Then run the loop counters and resolve config through the executable metadata utility:

```bash
${CLAUDE_PLUGIN_ROOT}/scripts/loop-metrics.sh
${CLAUDE_PLUGIN_ROOT}/scripts/meta-config.sh resolve spec_version
${CLAUDE_PLUGIN_ROOT}/scripts/meta-config.sh resolve knowledge_maintenance
```

Missing `spec_version` displays `legacy — run /do-it:config` even though the resolver supplies compatibility defaults. Run `wiki-check.sh` only when maintenance resolves true; otherwise print `Wiki maintenance deferred` and do not surface stale docs as product blockers.

## Step 2 — Derive

**Features.** Match each PRD §7 feature to a change folder by ID prefix (`F2` → `2026-05-26-F2-*`). In `archive/` → `✓`. In `changes/` → `→`. No folder → `⋯`. Progress = `[x]` count vs total in that change's `tasks.md`.

The **current change** is the open one with the most recent date. List its tasks with a state and a layer tag. Mark the next unchecked one. Report the UI-first gate: PASS when `tasks.md` carries `<!-- gate-passed: YYYY-MM-DD -->`, and PENDING otherwise. `${CLAUDE_PLUGIN_ROOT}/references/layer-ordering.md` holds the layer tags and the gate position.

**Coverage** per domain = delivered / declared. Declared: `### Requirement:` headings in `.do-it/specs/<domain>/spec.md`. Delivered: `## ADDED Requirements` blocks in archived deltas at `.do-it/changes/archive/*/specs/<domain>/spec.md`.

**Suggested next:**

| Condition | Suggested |
|---|---|
| No `.do-it/specs/prd.md` | `/do-it:prd` |
| Metadata missing, invalid, or legacy/drifted | `/do-it:config` |
| PRD ready, no `.do-it/design/foundation.json`, UI in scope | `/do-it:design` |
| No change folders | `/do-it:build` — bootstraps F0 foundation before PRD §7 |
| Open change, unchecked UI-first task | `/do-it:build` |
| Open change at the gate, PENDING | `/do-it:build` — it runs the gate; name the `ui_verify` driver |
| Open change past the gate, tasks left | `/do-it:build`, or `/do-it:loop` for autopilot |
| Fully checked, no `### Review —` block | `/do-it:review` |
| REVISE verdict pending iteration | `/do-it:iterate`, then `/do-it:review` again |
| Everything archived and implemented | "Project complete. Run `/do-it:prd` to add scope." |

## Step 3 — Render

Plain text, ≤80 chars wide — Claude Code renders monospace and wider tables wrap badly. Icons: `→ ⋯ ✓ 🔒`. This is the one canonical template; every `───` below renders as a full-width `─` rule.

```
── Do-it Status ───
Project       {project_name}          Platforms  {platforms}
Spec version  {spec_version | legacy — run /do-it:config}
Delivery      review {review_cadence} · knowledge {code-first|maintained}
UI            first {yes|no} · verify {ui_verify} · foundation {missing|building|ready}
───
Features                                  Status         Progress
───
{F-id}  {title}                           {✓|→|⋯}        {N}/{M} tasks

Current change: {change-id}
───
 [{x| }] {Tn} {layer-tag}  {title}        {← NEXT | 🔒 gated}

Gates & blockers
───
UI-first gate  {PASS|PENDING}   {remediation if PENDING}
Open questions {N} in PRD §10   {list any blocking the current change}
Waiting on     {change-id} waits on {dep-id}   {one line per open change whose
               proposal.md declares an unarchived depends_on, or "—"}
Live UI    {url or device from .do-it/preview.json, or "not running — /do-it:preview"}
Last shot  {newest path under .do-it/preview/} ({date})

Specs coverage (.do-it/specs/)
───
{domain}    {delivered}/{declared} requirements       {✓|→|⋯}

Recent activity
───
{one line per grep hit, oldest first}

Loop  {loop-metrics.sh output, verbatim}
Wiki  {wiki-check.sh output when maintained | maintenance deferred}

Suggested next: {command}
───
```

Sub-views `changes`, `specs`, `gates` render only the matching section of that template. `next` renders the `Suggested next:` line alone, naming the change and task it would act on.

## Anti-patterns

- ❌ Calling subagents. Cheap and direct.
- ❌ Reading all of `progress.md` instead of the tail grep above.
- ❌ Re-deriving what an artifact already states.
- ❌ A run of the tests or the build. Status reports the state. It does not check the state.

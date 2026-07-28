---
name: status
description: >
  Render a read-only briefing of the current Do-it project state — features,
  current change, gates, spec coverage, recent activity, suggested next move.
  Triggered by /do-it:status. Never writes anything.
version: 0.1.0
---

# Status — the read-only dashboard

The cheapest skill in the plugin. Walks the `.do-it/` artifacts and prints a briefing. Modeled on GSD's `--query status` mode and on the LLM Wiki principle that "read first, write second".

## Process

### Step 1: Read the world (read-only)

1. `.do-it/specs/_meta.json` — project metadata.
2. `.do-it/specs/prd.md` §7 — the features list.
3. `.do-it/changes/` directory listing (excluding `archive/`) — open changes.
4. `.do-it/changes/archive/` directory listing — completed changes.
5. For each open change: `proposal.md` + `tasks.md`.
6. `.do-it/specs/<domain>/spec.md` files — for coverage computation.
7. `.do-it/progress.md` — last 5 entries (grep `^## \[` head -5 from the bottom).
8. `.do-it/design/audit.md` if exists — design system status.
9. `.do-it/loop-memo.md` if exists — the loop's "Now" and "Open questions" sections.

**Never write anything during /do-it:status.** This is a hard rule (the scripts below are read-only too).

### Step 1b: Run the deterministic counters (scripts, not prose)

```bash
${CLAUDE_PLUGIN_ROOT}/scripts/loop-metrics.sh    # tasks/pass-rate/revise/reject/stalls/iterations
${CLAUDE_PLUGIN_ROOT}/scripts/wiki-check.sh      # wiki orphans / index gaps / unstamped pages
```

Use their output verbatim in the briefing ("Loop metrics" and "Wiki health" lines). Do not recount verdicts or wiki files by hand — the scripts are the source of these numbers.

### Step 2: Compute derived values

For each feature in PRD §7:

- Match to a change folder by ID prefix (e.g. `F2` matches `2026-05-26-F2-*`).
- If matching change is in `archive/` → status = ✓ archived.
- If matching change is in `changes/` (not archive) → status = → in flight.
- If no matching change exists yet → status = ⋯ pending.
- Progress: count `[x]` vs total tasks in the change's `tasks.md`.

For the current change (the most recently dated open one):

- List all tasks with state + layer tag + the next unchecked task highlighted.
- Identify the UI-first gate position: the first `data-*` or `wire-*` task after the last `ui-*` task.
- Determine gate state: PASS if `tasks.md` shows the gate has been crossed (a comment `<!-- gate-passed: YYYY-MM-DD -->` exists), PENDING otherwise.

For spec coverage:

- For each `.do-it/specs/<domain>/spec.md`, count `### Requirement:` headings.
- For each archived change with a delta in `.do-it/changes/archive/*/specs/<domain>/spec.md`, count `## ADDED Requirements` blocks.
- Coverage = archived_requirements / declared_requirements per domain.

For recent activity:

- Last 3 `## [YYYY-MM-DD]` entries from `.do-it/progress.md`, with their one-line title.

For suggested next command:

| Condition | Suggested |
|---|---|
| No `.do-it/specs/prd.md` | `/do-it:prd` |
| PRD exists but §1.0 metadata missing | `/do-it:grill` |
| PRD ready, no `.do-it/design/` | `/do-it:design` (if UI in scope) |
| No change folders exist | `/do-it:build` (will bootstrap from PRD §7) |
| Open change with unchecked UI-first task | `/do-it:build` |
| Open change at UI-first gate, gate PENDING | `/do-it:build` — it runs the gate itself (self-check + `ui_verify` driver). Say which driver will be used. |
| Open change past gate, more tasks left | `/do-it:build` (or `/do-it:loop` for autopilot) |
| Open change with every task checked, no `### Review —` block for it | `/do-it:review` (the feature review, before archive) |
| REVISE verdict pending iteration | `/do-it:iterate`, then `/do-it:review` again |
| Every change archived, every spec implemented | "Project complete. Run `/do-it:prd` to add scope." |

### Step 3: Render the dashboard

Use the full-briefing template (below) by default. For sub-views, render only the relevant section.

Use plain text + a couple of Unicode characters (`→ ⋯ ✓ 🔒`). No tables that exceed 80 chars wide — Claude Code renders monospace, wide tables wrap badly.

## Full briefing template

```
── Do-it Status ─────────────────────────────────────────────────
Project       {project_name}          Platforms  {platforms}
Spec version  {spec_version}          UI-first   {yes|no}
Cadence       review {review_cadence} · wiki {wiki_cadence} · ui {ui_verify}
─────────────────────────────────────────────────────────────────

Features                                  Status         Progress
─────────────────────────────────────────────────────────────────
{for each feature in PRD §7:}
{F-id}  {feature title}                    {state-icon}   {N}/{M} tasks

Current change: {change-id}
─────────────────────────────────────────────────────────────────
{for each task in tasks.md:}
 [{x or space}] {Tn} {layer-tag}   {task title}     {← NEXT or 🔒 gated if applicable}

Gates & blockers
─────────────────────────────────────────────────────────────────
{UI-first gate state}   {explanation + remediation if pending}
{open questions count} open questions in PRD §10 {list if any block current change}

Specs coverage (.do-it/specs/)
─────────────────────────────────────────────────────────────────
{for each domain:}
{domain}    {implemented}/{declared} requirements   {✓ if 100%, → if partial, ⋯ if 0%}

Recent activity (last 3 entries)
─────────────────────────────────────────────────────────────────
{date}  {one-line title from progress.md entry}

Suggested next: {command}
─────────────────────────────────────────────────────────────────
```

## Sub-view: `next`

One-liner only:

```
Next: /do-it:build → builds {change-id}/{task-id}: {task title}
```

Or if a gate blocks:

```
Next: /do-it:review → UI-first gate on {change-id} (after task {Tn})
```

## Sub-view: `changes`

```
── Changes ──────────────────────────────────────────────────────

Open
─────────────────────────────────────────────────────────────────
{change-id}    {N}/{M} tasks    started {age}
{change-id}    {N}/{M} tasks    started {age}

Archived ({count} total, showing last 5)
─────────────────────────────────────────────────────────────────
{change-id}    archived {age}    feat: {summary from git log}
```

## Sub-view: `specs`

```
── Specs Coverage ───────────────────────────────────────────────
.do-it/specs/

{domain}
─────────────────────────────────────────────────────────────────
Declared:    {N} requirements
Implemented: {M} requirements ({percent}%)
Outstanding: {list of `### Requirement:` titles not yet archived}
```

## Sub-view: `gates`

```
── Gates & Blockers ─────────────────────────────────────────────
{current change-id}

UI-first gate    {PASS|PENDING}
{if PENDING:}    Unchecked UI tasks: {Tn}, {Tn}
                 After completing, run /do-it:review.

Open questions (PRD §10)
─────────────────────────────────────────────────────────────────
{for each Q:} #{N}  {question}    blocks: {tasks or changes}

Dependency waits
─────────────────────────────────────────────────────────────────
{for each open change waiting on depends_on:} {change-id} waits on {dep-id}
```

## Anti-patterns

- ❌ Writing to disk. Status is read-only.
- ❌ Calling subagents. Cheap and direct.
- ❌ Re-deriving facts that already live in artifacts. If progress.md says it, don't recompute it.
- ❌ Pretty tables wider than 80 chars. Wraps badly in terminal renders.
- ❌ Running tests or builds as part of status. Status reports state, doesn't verify.

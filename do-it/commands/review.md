---
description: Adversarial review of a completed feature (or one task) — spec compliance and quality+security, in parallel.
argument-hint: [change-id | change-id/task-id — default: current feature]
allowed-tools: Read, Bash, Grep, Glob, Task, AskUserQuestion, TodoWrite, Edit, Write
---

# /do-it:review — review the work

Two passes, **dispatched in parallel**, as fresh subagents with no memory of how anyone built the work:

1. **Spec compliance** — does the work satisfy every acceptance criterion in scope? Do the tasks compose into
   the feature the proposal promised?
2. **Quality and security** — is the code good, and is it safe? It runs `scripts/security-check.sh` over the
   diff first. Then it judges what a script cannot · authorization · input validation · injection · secrets ·
   dependencies.

A reviewer that the builder's reasoning compromised is worthless, so neither subagent sees how the work
happened.

## What it costs

Two agents. Refutation runs inline in the loop thread at `refute_cap` findings or fewer (default 3), so the
skeptics dispatch nothing. A re-review after a REVISE costs one agent, over the blocking tasks' diff
(`review-work` Step 3d).

Every deterministic gate still runs · `security-check.sh` · typecheck · lint · tests · `build_cmd`.

## Scope

**It defaults to the whole feature.** `review_cadence` defaults to `per-feature`, so the loop calls this once
per change, right before the archive. A feature-scoped review is the norm, and it catches what a per-task review
cannot · incoherence across tasks · a later task that regressed an earlier one · duplication that appears only
across the whole change.

| Argument | It reviews |
|---|---|
| *(none)* | the current open change, at whole-feature scope |
| `<change-id>` | that change, at whole-feature scope |
| `<change-id>/<task-id>` | that one task — **the escape hatch**, open whatever the cadence. Use it on a genuinely risky task (auth, payments, a migration). Do not turn per-task review on for the whole project. |

This command works even under `review_cadence: off`. A setting controls what the loop does automatically. It
never blocks an explicit command.

## Process

Read `${CLAUDE_PLUGIN_ROOT}/skills/review-work/SKILL.md` and follow the protocol there.

## Outcome

The combined verdict:

- **PASS** — the change is clear to archive.
- **REVISE** — the issues are fixable. Run `/do-it:iterate`, which fixes only the **blocking tasks**. Then run
  the narrow re-review (`review-work` Step 3d). Two consecutive REVISE verdicts route to `/do-it:grill`.
- **REJECT** — only the **blocking tasks** reopen (unchecked) in `tasks.md`, each with its reject reason. Run
  `/do-it:grill` before you rebuild. The other tasks in the feature keep their passing state.

Documentation is not part of the product review. When knowledge maintenance is on, its archive pass owns wiki
freshness. Otherwise the wiki waits until someone asks for it.

## Next step

Tell the user: "Review {change-id}: {PASS|REVISE|REJECT} ({N} tasks, {M} files). Blocking: {tasks or none}.
Next: {archive | /do-it:iterate | /do-it:grill}."

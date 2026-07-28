---
description: Adversarial review of a completed feature (or one task) — spec compliance and quality+security, in parallel.
argument-hint: [change-id | change-id/task-id — default: current feature]
allowed-tools: Read, Bash, Grep, Glob, Task, AskUserQuestion, TodoWrite, Edit, Write
---

# /do-it:review — Review the work

Two passes, **dispatched in parallel** as fresh subagents with no memory of how the work got built:

1. **Spec compliance** — does the work satisfy every acceptance criterion in scope, and do the tasks compose into the feature the proposal promised?
2. **Quality & security** — is the code actually good, and is it safe? Runs `scripts/security-check.sh` over the diff first, then judges what a script can't: authz, input validation, injection, secrets, dependencies.

Reviewers compromised by the builder's reasoning are worthless, so neither subagent sees how the work happened.

## Scope

**Defaults to the whole feature** (v0.10). Since `review_cadence` defaults to `per-feature`, the loop calls this once per change, right before archive — so a feature-scoped review is the norm and catches what per-task review can't: incoherence across tasks, a later task regressing an earlier one, duplication that only shows up across the whole change.

| Argument | Reviews |
|---|---|
| *(none)* | the current open change, whole-feature scope |
| `<change-id>` | that change, whole-feature scope |
| `<change-id>/<task-id>` | that single task — **the escape hatch**, always available whatever the cadence. Use it on a genuinely risky task (auth, payments, a migration) instead of turning per-task review on for the whole project. |

This command works even when `review_cadence: off`. A setting controls what the loop does automatically; it never disables an explicit request.

## Process

Read the skill file at `${CLAUDE_PLUGIN_ROOT}/skills/review-work/SKILL.md` and follow the review protocol.

## Outcome

Combined verdict:

- **PASS** — the change is clear to archive.
- **REVISE** — fixable issues; run `/do-it:iterate` (which fixes only the **blocking tasks**), then re-review. Two consecutive REVISEs → `/do-it:grill`.
- **REJECT** — only the **blocking tasks** are reopened (unchecked) in `tasks.md` with their reject reason; `/do-it:grill` before rebuilding. The other tasks in the feature keep their passing state.

There is no wiki-lint stage any more. `docs/` freshness is handled by the **wiki pass** at archive, which finds *and* fixes in one dispatch instead of filing findings for a later task to read.

## Next step

Tell the user: "Review {change-id}: {PASS|REVISE|REJECT} ({N} tasks, {M} files). Blocking: {tasks or none}. Next: {archive | /do-it:iterate | /do-it:grill}."

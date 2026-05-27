---
description: Three-stage review of the latest task — spec compliance, then quality, then wiki lint.
argument-hint: [change-id/task-id-optional]
allowed-tools: Read, Bash, Grep, Glob, Task, AskUserQuestion, TodoWrite, Edit, Write
---

# /do-it:review — Review the latest work

Three passes, in order:

1. **Spec compliance** — does the work satisfy the task's acceptance criteria?
2. **Quality** — is the code/artifact actually good?
3. **Wiki lint** — is `docs/` still honest after this change?

All three run as **fresh subagents** with no memory of how the work got built. Reviewers compromised by the builder's reasoning are worthless.

## Process

Read the skill file at `${CLAUDE_PLUGIN_ROOT}/skills/review-work/SKILL.md` and follow the review protocol.

**Argument**: `$1` (optional) — `change-id/task-id` to review. If omitted, reviews the most recent task marked complete in the most recent open or just-archived change.

## Outcome

Combined verdict from Stages 1 + 2 (Stage 3 is informational):

- **PASS** — work stays accepted; continue to the next task or archive the change.
- **REVISE** — work has fixable issues; run `/do-it:iterate` to apply them.
- **REJECT** — task is reopened (unchecked) in `tasks.md`; next `/do-it:build` will redo it with the reject reason in context.

Stage 3 wiki-lint issues are recorded to `.do-it/changes/<change-id>/review.md` and addressed by the next build's Ingest step. They never block.

## Next step

Tell the user: "Review complete: {PASS|REVISE|REJECT}. Wiki lint: {clean|N issues queued}. Next: {appropriate action}."

---
description: Apply review fixes. Root-cause only — no symptom fixes.
argument-hint: "[change-id/task-id optional]"
allowed-tools: Read, Write, Edit, Bash, Grep, Glob, Task, AskUserQuestion, TodoWrite
---

# /do-it:iterate — apply the review fixes

Run this after a review returns **REVISE**. Run it also after a task's mechanical gate goes red · tests ·
typecheck · lint · the credential scan. It reads the review sidecar
`.do-it/changes/<change-id>/review-*.json`, or the failing command's real output. Then it fixes the cause.

`${CLAUDE_PLUGIN_ROOT}/skills/review-work/SKILL.md` Step 3 owns the verdict actions (PASS, REVISE, REJECT). This
command covers a REVISE and a red gate only.

Follow `${CLAUDE_PLUGIN_ROOT}/skills/iterate-fix/SKILL.md`.

**Argument**: `$1` (optional) — a `change-id/task-id`. When you omit it, take the most recent REVISE-verdict
task.

## Discipline

- No fix with no root cause · investigate · hypothesize · fix · check.
- A feature-scope REVISE names its **Blocking tasks**. Fix only those.
- When a test caught the bug, fix the code. Never soften the test.
- One root cause per commit (software).

## Outcome

- The fixes commit as `fix: [{change-id}/{task-id}] {short description}`, under
  `_meta.json.commit_convention`.
- A `### Iteration — {change-id}/{task-id}` block appends to `progress.md`.
- A blocker in a *different* task or change stops the iteration. Record it as a follow-up in that change's
  `tasks.md` and `proposal.md`.
- Report which files you touched. `review-work` Step 3d needs that to choose between the narrow re-review and
  the full one.

## Next

After a REVISE, the re-review is **narrow**: one lens over the blocking tasks' diff (`review-work` Step 3d). Say
"Run `/do-it:review {change-id}` to check the fix." When your fix reached a file outside the blocking tasks, say
so — that escalates to the full two-lens review.

After a red gate, the check is the gates running green again. Say that instead.

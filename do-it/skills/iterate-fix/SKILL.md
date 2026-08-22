---
name: iterate-fix
description: >
  Apply fixes after a REVISE verdict, or after a task's mechanical gate goes
  red. Root-cause discipline only — no symptom fixes, no test-softening.
  Triggered by /iterate, or by the Ralph loop on a red gate or a REVISE.
version: 0.6.0
---

# Iterate-Fix — the root cause only

House voice: `${CLAUDE_PLUGIN_ROOT}/references/voice.md`.

| Trigger | Issue list | Scope |
| --- | --- | --- |
| **A red gate** (build-loop Step 6, contract §5): tests, typecheck, lint, `security-check.sh`, or a `verify-report.sh` refutation | the build subagent's summary block, the real command output, and the refutation text | the one task that failed |
| **A REVISE verdict** | the highest-numbered `.do-it/changes/<change-id>/review-*.json` | only the `blocking_tasks` the reviewers named |

At `review_cadence: per-feature` nothing reviews one task, so a red gate is the only per-task signal there is.

`skills/review-work/SKILL.md` Step 3 owns the verdict actions (PASS, REVISE, REJECT). This skill handles a
REVISE and a red gate only.

```
NO FIXES WITHOUT ROOT CAUSE INVESTIGATION FIRST
```

When a test caught the bug, fix the code. Do not fix the test.

## Step 1 — The issue list

**After a review:** read the highest-numbered `.do-it/changes/<change-id>/review-*.json`. The caller passes you
its absolute **main-tree** path. Its `blocking_tasks` set the scope. Work its `findings` in this order · BLOCKER
· MAJOR · MINOR · CRITERION-FAIL. Touch only those tasks' files. To edit the rest because you are "already in
there" invalidates the review that just passed them.

A finding that carries `"refuted": true` met a skeptic and did not survive. Skip it. It sits in the file as
evidence, not as work.

Do you run in a worktree, or did nobody hand you a path? `.do-it/` does not merge across worktrees, so the
sidecar is simply not there. Do not fall back to `progress.md`. The `### Review —` block records **counts**, not
findings, and to invent an issue from a count is worse than a stop. Ask the caller for the path, or for the
inlined findings.

**After a red gate:** read the failing command's real output · test names · type errors · lint rules ·
`security-check.sh` findings · the `REFUTED:` lines from `scripts/verify-report.sh`. No review sidecar exists.
Do not invent one.

A `verify-report.sh` refutation is about the **commit**, not about the code · no test file in the diff · more
than one commit since the task's base · a sha that does not exist. Fix the commit. Write the missing test, or
squash the task's work into one commit. Never run the verifier again with a different base to make it pass.

A `[BLOCK]` security finding means a credential sits in the diff. Remove it. Move the value to the environment
or the secret store. Tell the user clearly that the credential **needs a rotation**. To delete it from the
working tree does not un-leak a value that anyone ever committed or pushed.

## Step 2 — Four phases for each issue, in order

1. **Investigate** — read the code and reproduce the fault. Run the failing test, view the UI, or quote the
   offending sentence. Find what is really wrong.
2. **Hypothesize** — state the root cause as a mechanism. "The test is flaky" is a symptom. With no hypothesis,
   investigate more. Do not fix yet.
3. **Fix** — make the smallest change that addresses that cause. When a second bug appears, stop and add it to
   the list. One at a time. Software: commit `fix: [{change-id}/{task-id}] {root cause}`, under
   `_meta.json.commit_convention`. Generic: edit the artifact, and surface a structural change beyond the listed
   issues first.
4. **Check** — run the failing test again (or read the artifact again). Then run the full suite for a
   regression. Then look at the other issues. One fix often resolves several.

When a test caught the bug, the fix goes into the production code. Refuse `.skip`. Refuse an edit to the
expectation that makes it match the code. Refuse a mock of the failing dependency. A test that asserts the
wrong thing is a separate fix, in a separate commit. Tell the user first.

## Step 3 — A different blocker appears

The real problem lives in another task or another change. Then stop the iteration. Add a follow-up task to that
change's `tasks.md`, or propose a new change folder. Note the dependency in its `proposal.md`. Append the
discovery to `progress.md`. Then tell the user: "Iteration on {change-id}/{task-id} surfaced a dependency on
{other}. Recorded in {where}. Run /do-it:build for it first."

## Step 4 — Append to `progress.md`

```markdown
### Iteration — {change-id}/{task-id}
**Issues:** {from the review or the gate}
**Root causes:** {one line each}
**Fixes:** {one line each} — {commit}
**Verified:** {what you ran}
**Discoveries:** {promoted to tasks.md, or a new change — omit when none}
```

## Step 5 — Check it again

**After a red gate:** run the failing command again, *and* the other gates (`typecheck_cmd`, `lint_cmd`,
`test_cmd`, `security-check.sh`). All green: someone may check the box, and the loop continues. Still red after
this second honest try: PAUSE with a stop report, and do not grind.

**After a REVISE:** the fix is itself unreviewed, so a review runs again. It is the **narrow** one —
`skills/review-work/SKILL.md` **Step 3d**: one lens over `{fix-base}..HEAD`, scoped to the blocking tasks.
Report which files you touched, so the loop thread can apply Step 3d's escalation rule. When your fix reached a
file outside the blocking tasks, say so. That escalates to the full two-lens review.

In the loop: run Step 3d that same turn. Two consecutive REVISE verdicts on one feature: PAUSE with a stop
report, and route to `/do-it:grill`. Interactively: tell the user to run `/do-it:review {change-id}`.

## Anti-patterns

- ❌ A fix with no stated root cause.
- ❌ A file touched outside the blocking tasks on a feature-scope REVISE. It also forces a full re-review.
- ❌ `// eslint-disable`, `# nosec`, `@ts-ignore`, or `do-it:allow-secret` used to turn a gate green.
- ❌ A claim of "fixed" with no re-run.
- ❌ `// TODO: fix this properly later`. When it is not the proper fix, keep investigating.
- ❌ A PAUSE with no stop report.

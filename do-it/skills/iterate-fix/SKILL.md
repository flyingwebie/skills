---
name: iterate-fix
description: >
  Apply fixes after a REVISE verdict, or after a task's mechanical gate goes
  red. Root-cause discipline only — no symptom fixes, no test-softening.
  Triggered by /iterate, or by the Ralph loop on a red gate or a REVISE.
version: 0.5.0
---

# Iterate-Fix — root cause only

| Trigger | Issue list | Scope |
| --- | --- | --- |
| **Gate red** (build-loop Step 6 / contract §5): tests, typecheck, lint, `security-check.sh`, or a `verify-report.sh` refutation | build subagent's summary block + the real command output + the refutation text | the one task that failed |
| **REVISE verdict** | the highest-numbered `.do-it/changes/<change-id>/review-*.json` | only the `blocking_tasks` the reviewers named |

At `review_cadence: per-feature` nothing reviews an individual task, so a red gate is the only per-task signal there is.

Verdict actions (PASS / REVISE / REJECT): `skills/review-work/SKILL.md` Step 3. This skill handles REVISE and red gates only.

```
NO FIXES WITHOUT ROOT CAUSE INVESTIGATION FIRST
```

If a test caught the bug, fix the code, not the test.

## Step 1 — Issue list

**Review:** the highest-numbered `.do-it/changes/<change-id>/review-*.json`, whose absolute **main-tree** path the caller passes you. Its `blocking_tasks` are the scope; work its `findings` BLOCKER → MAJOR → MINOR → CRITERION-FAIL. Touch only those tasks' files — editing the rest because you are "already in there" invalidates the review that just passed them.

A finding carrying `"refuted": true` was checked by a skeptic and did not survive. Skip it. It is in the file as evidence, not as work.

Running in a worktree, or handed no path? `.do-it/` does not merge across worktrees, so the sidecar will simply not be there. Do not fall back to `progress.md` — the `### Review —` block records **counts**, not findings, and inventing issues from a count is worse than stopping. Ask the caller for the path or the inlined findings.

**Red gate:** the failing command's real output — test names, type errors, lint rules, `security-check.sh` findings, or the `REFUTED:` lines from `scripts/verify-report.sh`. No review sidecar exists; do not invent one.

A `verify-report.sh` refutation is about the **commit**, not the code: no test file in the diff, more than one commit since the task's base, a sha that does not exist. Fix the commit — write the missing test, or squash/redo the task's work into one commit. Never re-run the verifier with a different base to make it pass.

A `[BLOCK]` security finding means a credential is in the diff. Remove it, move the value to the env or secret store, and tell the user clearly that the credential **must be rotated** — deleting it from the working tree does not un-leak a value that was ever committed or pushed.

## Step 2 — Per issue, four phases in order

1. **Investigate** — read the code, reproduce it (run the failing test, view the UI, quote the offending sentence), find what is actually wrong.
2. **Hypothesize** — state the root cause as a mechanism. "The test is flaky" is a symptom. No hypothesis → investigate more; do not fix yet.
3. **Fix** — smallest change addressing that cause. Second bug uncovered → stop, add to the list, one at a time. Software: commit `fix: [{change-id}/{task-id}] {root cause}` per `_meta.json.commit_convention`. Generic: edit the artifact; surface structural changes beyond the listed issues first.
4. **Verify** — re-run the failing test (or re-read the artifact), then the full suite for regressions, then the other issues; one fix often resolves several.

Test caught the bug → the fix goes in production code. Refuse `.skip`, refuse editing the expectation to match the code, refuse mocking the failing dependency. A test that asserts the wrong thing is a separate fix, separate commit, user told first.

## Step 3 — A different blocker surfaces

Real problem lives in another task or change → stop iterating; add a follow-up task to that change's `tasks.md` (or propose a new change folder), note the dependency in its `proposal.md`, append the discovery to `progress.md`, then tell the user: "Iteration on {change-id}/{task-id} surfaced a dependency on {other}. Recorded in {where}. Run /do-it:build for it first."

## Step 4 — Append to `progress.md`

```markdown
### Iteration — {change-id}/{task-id}
**Issues:** {from review or gate}
**Root causes:** {one line each}
**Fixes:** {one line each} — {commit}
**Verified:** {what you ran}
**Discoveries:** {promoted to tasks.md / new change — omit if none}
```

## Step 5 — Re-verify

**Red gate:** re-run the failing command *and* the other gates (`typecheck_cmd`, `lint_cmd`, `test_cmd`, `security-check.sh`). All green → box may be checked, loop continues. Still red after this second honest attempt → PAUSE, don't grind.

**REVISE:** the fix is itself unreviewed, so the review runs again. In the loop: re-run the feature review (contract §7) that turn; two consecutive REVISE on one feature → PAUSE for `/do-it:grill`. Interactively: tell the user to run `/do-it:review {change-id}`.

## Anti-patterns

- ❌ Fixing without a stated root cause.
- ❌ Touching files outside the blocking tasks on a feature-scope REVISE.
- ❌ `// eslint-disable`, `# nosec`, `@ts-ignore`, `do-it:allow-secret` to turn a gate green.
- ❌ Claiming "fixed" without re-running it.
- ❌ `// TODO: fix this properly later` — if it isn't the proper fix, keep investigating.

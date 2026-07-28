---
name: iterate-fix
description: >
  Apply fixes after a REVISE verdict, or after a task's mechanical gate goes
  red. Root-cause discipline only — no symptom fixes, no test-softening.
  Triggered by /iterate, or by the Ralph loop on a red gate or a REVISE.
version: 0.3.0
---

# Iterate-Fix — root cause only

Two entry points:

| Trigger | Source of the issue list | Scope |
| --- | --- | --- |
| **Mechanical gate red** (build-loop Step 6 / contract §5) — a task's tests, typecheck, lint, or `security-check.sh` failed | the build subagent's summary block and the real command output | the one task that just failed |
| **REVISE verdict** (feature review, or a per-task review) | the `### Review —` block in `.do-it/progress.md` | the **Blocking tasks** the reviewers named — not the whole feature |

The mechanical path matters more than it used to. At the default `review_cadence: per-feature` no LLM reviews an individual task, so a red gate is the *only* per-task signal there is. Fixing it properly is what makes the cheap cadence safe.

For **REJECT** verdicts, don't use this skill — the blocking tasks are already unchecked in `tasks.md` (with `<!-- last_reject_reason -->` nearby), so the next build will redo them cleanly with that context. This skill is for the "good enough but these specific things need fixing" case.

Adapted from obra/superpowers `systematic-debugging`. The discipline:

```
NO FIXES WITHOUT ROOT CAUSE INVESTIGATION FIRST
```

Symptom fixes are failure. If a test caught the bug, **fix the code, not the test**.

## Process

### Step 1: Assemble the issue list

**From a review:** find the most recent `### Review —` block in `.do-it/progress.md` (or the one for the `change-id`/`change-id/task-id` passed as argument). Take its **Blocking tasks** line as your scope, and list each Issue (BLOCKER, MAJOR, MINOR) as a checklist. Work through them in that order.

A feature-scope review produces issues tagged with the task that introduced them. **Fix only the blocking tasks' code.** Touching the other six tasks' files because you're "already in there" invalidates the review that just passed them.

**From a red gate:** the issue list is the failing command's real output — the failing test names, the type errors, the lint rules, the `security-check.sh` findings. There is no review block to read; do not invent one. `[BLOCK]` security findings mean a credential is in the diff: remove it, move it to the env/secret store, and say clearly that it needs **rotating** — deleting it from the working tree does not un-leak a value that was ever committed or pushed.

### Step 2: For each issue — investigate before fixing

Per superpowers' four phases:

#### Phase 1 — Investigate

- Read the relevant code/artifact.
- Reproduce the issue (run the failing test, read the offending paragraph, view the broken UI).
- Identify exactly what's wrong, not just what looks wrong.

If the issue is "test fails" — reproduce the failure. Read the stack trace. Read the test. Read the code under test. Know what's happening before you touch anything.

If the issue is "vague writing" — quote the offending sentence. Identify what's vague (missing subject, hedge words, unclear referent).

#### Phase 2 — Hypothesize the root cause

Write down (in your working notes, not yet in code) a hypothesis for WHY the issue exists. Examples:

- ✅ "The race condition exists because `updateUser` doesn't transactionally read+write the version field — two concurrent calls can both see version=N and both write version=N+1."
- ❌ "The test is flaky." (Not a root cause — that's the symptom.)
- ✅ "The paragraph is vague because it mixes feature description with implementation detail; the reader can't tell what they'll experience."
- ❌ "It just reads weirdly." (Not a root cause.)

If you can't hypothesize a root cause, **investigate more**. Don't fix until you can.

#### Phase 3 — Fix

Apply the **smallest change** that addresses the root cause.

Software:
- If the fix changes behavior covered by an existing test, the test should pass without modification. If it doesn't, the test was wrong — but fix the test as a *separate* change.
- If the fix uncovers a different bug, **stop** and add it to the issue list. Don't try to fix both at once.
- Commit: `fix: [{change-id}/{task-id}] {short root-cause description}` (per `_meta.json.commit_convention`).

Generic:
- Edit the artifact directly.
- If the fix requires structural changes beyond the listed issues, surface this to the user before proceeding.

#### Phase 4 — Verify

- Re-run the failing test (software) or re-read the artifact (generic).
- Confirm the issue is gone.
- Re-run the full test suite (software) to catch regressions.
- Re-check the *other* issues from the review — sometimes one fix resolves several.

### Step 3: Special handling — "test caught a bug"

If `/review` Stage 1 said "test X fails", the test caught a real bug. **The fix goes in production code, not the test.** Anti-patterns to refuse:

- ❌ "I'll add a `.skip` to the test." — refuses to fix the bug.
- ❌ "I'll change the expected value to match what the code returns." — gaslights the test.
- ❌ "I'll mock the failing dependency." — hides the bug.

If the test itself is wrong (asserts the wrong thing), that's a separate fix and a separate commit. Surface the discrepancy to the user before changing the test.

### Step 4: Special handling — discovering a different blocker

While iterating, you may discover the real problem is in a different task or change. If so:

1. **Stop iterating** the current task.
2. Record the dependency: add a follow-up task to the relevant change's `tasks.md` (or propose a new change folder if it belongs to no open change), and note the dependency in that change's `proposal.md`.
3. Append a note to `progress.md` explaining the discovery.
4. Tell the user: "Iteration on {change-id}/{task-id} surfaced a dependency on {other task/change}. Recorded in {where}. Run /do-it:build for it first."

### Step 5: Append to `progress.md`

```markdown
### Iteration — {change-id}/{task-id}
**Issues addressed:** {list from review}

**Root causes**
- Issue 1: {root cause description}
- Issue 2: ...

**Fixes**
- {short description}, commit {hash if software}
- ...

**Verification**
- {what you ran / re-read to confirm}

**New discoveries** (if any — promoted to tasks.md follow-ups or new changes)
- ...
```

### Step 6: Re-verify

**After a red gate:** re-run the failing command *and* the rest of the mechanical gates (`typecheck_cmd`, `lint_cmd`, `test_cmd`, `security-check.sh`). All green → the task's box may now be checked and the loop continues. Still red after this second honest attempt → stop and PAUSE; don't grind.

**After a REVISE:** the fix itself has not been reviewed, so the review must run again — a fix nobody reviewed is not done.

- Inside the Ralph loop: re-run the feature review (contract §8a) in the same turn. Two consecutive REVISE verdicts on one feature → PAUSE for `/do-it:grill`.
- Interactively: tell the user "Iteration complete. Run `/do-it:review {change-id}` to verify the fixes."

## Anti-patterns

- ❌ Fixing without a root-cause hypothesis. → "It works now" without understanding why is not a fix.
- ❌ Fixing files outside the blocking tasks' scope on a feature-scope REVISE. → You invalidate the parts of the review that passed.
- ❌ Adding `// eslint-disable`, `# nosec`, `@ts-ignore`, or `do-it:allow-secret` to make a gate go green. → That's a symptom fix with extra steps.
- ❌ Softening the test that caught the bug. → The test was right.
- ❌ Fixing multiple unrelated issues in one commit. → One root cause per commit (software).
- ❌ Claiming "fixed" without verifying. → Run it. Re-read it. Look at it.
- ❌ Apologizing for the original code. → The review verdict stands; just fix it.
- ❌ Adding `// TODO: fix this properly later` comments. → If it's not the proper fix, keep investigating.

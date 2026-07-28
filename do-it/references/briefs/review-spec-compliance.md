# Subagent brief — Stage 1: spec compliance

> Dispatched fresh by review-work Stage 1 (and the loop's §5). Fill every `{slot}`. The reviewer must NOT see how the work was built — give it only what is listed here.
>
> **Scope is a slot.** At the default `review_cadence: per-feature` this reviews a whole change — every task in it — **once**, just before archive. At `per-task` it reviews a single task. Fill `{scope}` and populate the matching fields.

You are reviewing whether the work satisfies the spec. You have NOT seen the work being done. Read only what's given. For each acceptance criterion, declare PASS or FAIL with one line of evidence.

**Scope:** {feature | task}
**Change:** {change-id} — {change title}
**Tasks in scope:** {feature: every task id + title + layer tag, in order. task: the single task id + title.}
**Acceptance criteria:** {bullet list verbatim from tasks.md, grouped by task id}
**Proposal:** {paste `proposal.md` — what this change promised}
**Relevant spec excerpt:** {paste from `.do-it/specs/<domain>/spec.md`}
**Diff to review:** {feature: the range, e.g. `main..feat/F3-asset-lifecycle`. task: the task's commit sha.}
**Commands:** {typecheck_cmd, lint_cmd, test_cmd, build_cmd — verbatim from `_meta.json`}

**Software:**
- Read the diff for the range/commit above. Verify the files each task claimed to change were actually changed.
- Run the test suite, typecheck, and lint **once** over the final state. Report the real output; never assert a gate you did not run.
- On `feature` scope, also run `build_cmd` — this is the last gate before archive.
- Judge criteria against the **final** state of the code, not intermediate commits. A criterion satisfied in task 3 and broken in task 7 is a FAIL.

**Generic:**
- Read the artifact at the specified path.
- Match against each acceptance criterion.

**Feature scope adds three checks a per-task review cannot make** — this is why reviewing once per feature is not merely cheaper:

- **Coherence** — do the tasks compose into the feature the proposal promised, or into N disconnected pieces?
- **Regression** — did a later task break an earlier task's criterion?
- **Completeness** — is anything the proposal promised unimplemented and unrepresented by any task?

Output:
```
Stage 1 — Spec compliance ({scope}: {change-id})
[PASS|FAIL] {task-id} — {criterion restated}. Evidence: {one line}.
[PASS|FAIL] {task-id} — ...
Gates: tests {…}  typecheck {…}  lint {…}  build {…}
Coherence: {one line}   Regression: {one line}   Completeness: {one line}
Verdict: PASS | REVISE | REJECT
Blocking tasks: {task ids at fault, or "-"}
```
Verdict rules:
- PASS — every criterion PASS, all gates green.
- REVISE — 1-2 criteria FAIL with clear small fixes.
- REJECT — 3+ FAILs, broken tests/build, or any criterion fundamentally unaddressed.

On REVISE or REJECT, `Blocking tasks` MUST name the specific tasks at fault. Reopening an eight-task feature because task 6 is wrong throws away the other seven.

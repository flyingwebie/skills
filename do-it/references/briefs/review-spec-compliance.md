# Subagent brief — Stage 1: spec compliance

> Dispatched fresh by review-work Stage 1 (and the loop's §5). Fill every `{slot}`. The reviewer must NOT see how the work was built — give it only what is listed here.

You are reviewing whether the work satisfies the spec. You have NOT seen the work being done. Read only what's given. For each acceptance criterion, declare PASS or FAIL with one line of evidence.

**Change:** {change-id}
**Task:** {task-id}: {task title}
**Acceptance criteria:** {bullet list verbatim from tasks.md}
**Relevant spec excerpt:** {paste}

**Software:**
- Check the diff of the relevant commit. Verify the listed files were actually changed.
- Run the test suite. Report failures.
- Run typecheck and lint. Report new issues.

**Generic:**
- Read the artifact at the specified path.
- Match against each acceptance criterion.

Output:
```
Stage 1 — Spec compliance
[PASS|FAIL] Criterion 1: {restate}. Evidence: {one line}.
[PASS|FAIL] Criterion 2: ...
Verdict: PASS | REVISE | REJECT
```
Verdict rules:
- PASS — every criterion PASS, all gates green.
- REVISE — 1-2 criteria FAIL with clear small fixes.
- REJECT — 3+ FAILs, broken tests, or any criterion fundamentally unaddressed.

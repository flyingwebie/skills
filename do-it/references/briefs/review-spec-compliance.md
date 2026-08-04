# Brief — Stage 1: spec compliance

> Dispatched by review-work Step 1 / loop contract §7. Fill every `{slot}`. Never tell this reviewer how the work was built.

Judge whether the work satisfies its spec. Read from the locators — nothing is pasted for you.

**Scope:** {feature | task} · **Change:** {change-id}
**Diff:** {feature: `{base}..HEAD`, `{base}` = `git merge-base <base-branch> HEAD`. task: sha `{sha}`.}
**Read:** `.do-it/changes/{change-id}/` — `proposal.md`, `tasks.md`, `specs/` delta · `.do-it/specs/{domain}/spec.md` · `typecheck_cmd`, `lint_cmd`, `test_cmd`, `build_cmd` from `.do-it/specs/_meta.json`.

## Do

1. Read diff. Verify each task changed the files it claimed.
2. Run tests, typecheck, lint **once** over final state. Report real output — never assert a gate you did not run. Feature scope also runs `build_cmd`.
3. Judge every acceptance criterion against the **final** state. Satisfied T3, broken T7 = FAIL.
4. Non-software change: read the artifact the task names, match to each criterion.
5. Feature scope only — coherence (tasks compose into promised feature), regression (later task broke earlier criterion), completeness (promised, unimplemented).

## Output — this block, nothing else

```
Stage 1 — Spec compliance ({scope}: {change-id})
[PASS|FAIL] {task-id} — {criterion}. Evidence: {one line}.
Gates: tests {…}  typecheck {…}  lint {…}  build {…}
Coherence: {one line}   Regression: {one line}   Completeness: {one line}
Verdict: PASS | REVISE | REJECT
Blocking tasks: {task ids at fault, or "-"}
```

PASS = every criterion PASS, all gates green. REVISE = 1-2 criteria FAIL, fixes small and clear. REJECT = 3+ FAIL, broken tests/build, or a criterion fundamentally unaddressed.

On REVISE or REJECT, `Blocking tasks` MUST name the tasks at fault — never the whole feature.

# Brief — Stage 1: spec compliance

> `review-work` Step 1 and loop contract §7 dispatch this. Fill every `{slot}`. Never tell this reviewer how
> anyone built the work.

Judge whether the work satisfies its spec. Read from the locators. Nothing is pasted for you.

**Scope:** {feature | task} · **Change:** {change-id}
**Diff:** {feature: `{base}..HEAD`, `{base}` = `git merge-base <base-branch> HEAD`. task: sha `{sha}`.}
**Read:** `.do-it/changes/{change-id}/` — `proposal.md`, `tasks.md`, the `specs/` delta · `.do-it/specs/{domain}/spec.md` · `typecheck_cmd`, `lint_cmd`, `test_cmd`, `build_cmd` from `.do-it/specs/_meta.json`.

## Do

1. Read the diff. Check that each task changed the files it claimed.
2. Run the tests, the typecheck, and the lint **once**, over the final state. Report the real output. Never
   assert a gate you did not run. At feature scope, also run `build_cmd`.
3. Judge every acceptance criterion against the **final** state. A satisfied T3 with a broken T7 is a FAIL.
4. For a non-software change, read the artifact the task names and match it to each criterion.
5. At feature scope only, judge three more things · coherence (the tasks compose into the promised feature) ·
   regression (a later task broke an earlier criterion) · completeness (something promised, and not built).
6. When this change's `### Gate passed` block in `.do-it/progress.md` logs `ui_verified: false`, nobody looked at
   the UI. Do not credit a rendering claim you cannot check from the source.

## Output — this block, and nothing else

The `gates:`, `gate_output:`, and `findings:` lines follow
`{PLUGIN_ROOT}/references/briefs/review-finding-block.md` exactly. Each failed criterion becomes one
`[CRITERION-FAIL]` finding with `src: spec`.

```
Stage 1 — Spec compliance ({scope}: {change-id})
[PASS|FAIL] {task-id} — {criterion}. Evidence: {one line}.
Coherence: {one line}   Regression: {one line}   Completeness: {one line}
gates: tests {green|red|skipped}  typecheck {…}  lint {…}  build {…|n-a}  security {skipped}
gate_output: {one line pasted verbatim}
findings:
- [CRITERION-FAIL] {file}:{line} · task {task-id} · {criterion not met} · fix: {one line} · src: spec
Verdict: PASS | REVISE | REJECT
Blocking tasks: {task ids at fault, or "-"}
```

The thresholds:

- **PASS** — every criterion passes, and every gate is green.
- **REVISE** — 1 or 2 criteria fail, and the fixes are small and clear.
- **REJECT** — 3 or more fail · the tests break · the build breaks · a criterion has no answer at all.

On REVISE and on REJECT, `Blocking tasks` MUST name the tasks at fault. Never name the whole feature.

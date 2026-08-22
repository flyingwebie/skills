# Review finding block — the shared record both lenses emit

> `references/briefs/review-spec-compliance.md` (Stage 1) and `references/briefs/review-quality.md` (Stage 2)
> both point here. Emit the block exactly, at the position each brief names. Nothing else about those briefs
> changes. Their `Verdict:` and `Blocking tasks:` lines keep their current wording and thresholds.

Two readers read a reviewer's findings. The thread that merges the two verdicts reads them first. `iterate-fix`
reads them second, perhaps a later turn, after a compaction, with nothing in context. That second read is why
the findings must leave the reviewer as structure and not as prose.

## The block

```
gates: tests {green|red|skipped}  typecheck {green|red|skipped}  lint {green|red|skipped}  build {green|red|skipped|n-a}  security {green|red|skipped}
gate_output: {one line, pasted verbatim from the commands you ran}
findings:
- [BLOCKER|MAJOR|MINOR|CRITERION-FAIL] {file}:{line} · task {task-id} · {claim} · fix: {one line} · src: {spec|quality|security-check}
- ...
```

Write `findings: none` when there is no row.

## Rules

**A gate word is a closed enum.** `green`, `red`, `skipped` — plus `n-a` for `build` at task scope. Never prose,
never a count, and never the tool's own wording. A free-text gate field read by a `/fail|red|error/i` pattern
matches the string `0 failures`, and it turns a green run into a REJECT. Real command output belongs in
`gate_output`, and nothing pattern-matches that field.

**`skipped` is not `green`.** A command this project does not configure is `skipped`. To write `green` for a gate
you did not run is the one failure this record exists to prevent.

**One finding per line, and every finding carries a location.** With no `file:line`, it is not a finding. That
rule already held in `review-quality.md`. It now holds for both lenses.

**`src:`** takes one of three values · `spec` (a Stage 1 criterion) · `quality` (a Stage 2 judgment) ·
`security-check` (a `[BLOCK]` from `scripts/security-check.sh`). The scanner is deterministic, with near-zero
false positives. The marker lets the merge treat its findings as fact rather than opinion, and it keeps them out
of the refutation pass.

**Never shorten security text.** Write the `claim` and the `fix` on a security finding in plain sentences, at
whatever length they need (`references/voice.md` § Never compress). Say plainly when a credential needs a
**rotation** — to remove it from the diff does not un-leak it.

**Do not credit what you cannot see.** When this change's `### Gate passed` block in `.do-it/progress.md` logs
`ui_verified: false`, no human and no driver ever looked at the UI. Judge a rendering claim from the source, or
do not judge it.

# Review finding block — the shared record both lenses emit

> Referenced by `references/briefs/review-spec-compliance.md` (Stage 1) and `references/briefs/review-quality.md` (Stage 2). Emit it verbatim, at the position each brief names. Nothing else changes about those briefs — their `Verdict:` and `Blocking tasks:` lines keep the exact wording and thresholds they already have.

A reviewer's findings are read twice: once by the thread that merges the two verdicts, and once by `iterate-fix` — possibly a later turn, after compaction, with nothing in context. That second read is why the findings have to leave the reviewer as structure rather than prose.

## The block

```
gates: tests {green|red|skipped}  typecheck {green|red|skipped}  lint {green|red|skipped}  build {green|red|skipped|n-a}  security {green|red|skipped}
gate_output: {one line, pasted verbatim from the commands you ran}
findings:
- [BLOCKER|MAJOR|MINOR|CRITERION-FAIL] {file}:{line} · task {task-id} · {claim} · fix: {one line} · src: {spec|quality|security-check}
- ...
```

`findings:` with no rows is written as `findings: none`.

## Rules

**Gate words are a closed enum.** `green`, `red`, `skipped` — and `n-a` for `build` at task scope. Never prose, never a count, never the tool's own wording. A free-text gate field read by a `/fail|red|error/i` pattern matches the string `0 failures` and turns a green run into a REJECT. Real command output belongs in `gate_output`, which nothing pattern-matches.

**`skipped` is not `green`.** A command that is not configured for this project is `skipped`. Saying `green` for a gate you did not run is the one failure this record exists to prevent.

**One finding per line, and every finding has a location.** No `file:line`, not a finding — that rule already holds in `review-quality.md` and now holds for both lenses.

**`src:`** — `spec` (Stage 1 criterion), `quality` (Stage 2 judgment), or `security-check` for a `[BLOCK]` from `scripts/security-check.sh`. The scanner is deterministic with near-zero false positives; marking its findings lets the merge treat them as fact rather than opinion, and keeps them out of the refutation pass.

**Security text is never compressed.** A `claim` or `fix` on a security finding is plain English, however long that takes (`references/voice.md` § Never compress). Say plainly when a credential must be **rotated** — removing it from the diff does not un-leak it.

**Do not credit what you cannot see.** If this change's `### Gate passed` block in `.do-it/progress.md` logs `ui_verified: false`, no human or driver ever looked at the UI. Judge rendering claims from source or not at all.

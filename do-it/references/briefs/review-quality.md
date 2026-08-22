# Brief — Stage 2: quality and security

> `review-work` Step 1 and loop contract §7 dispatch this, in parallel with Stage 1. Fill every `{slot}`,
> including `{PLUGIN_ROOT}`. A subagent cannot expand it, and an unfilled path makes the scan below do nothing
> at all.

Judge whether the work is good and safe. Stage 1 checks the spec. Do not do that again.

**Scope:** {feature | task} · **Change:** {change-id} (the task ids and layer tags are in `.do-it/changes/{change-id}/tasks.md`)
**Diff:** {feature: `{base}..{head}`, `{base}` = `git merge-base <base-branch> HEAD`. task: sha `{sha}`.}
**Also read:** `.do-it/design/` when the change touched the UI · grep `.do-it/progress.md` and `loop-memo.md` for this change's `[WARN]` lines.

## 1. Scan first — never look for a secret by eye

```bash
{PLUGIN_ROOT}/scripts/security-check.sh --range {base}..{head}
```

That script is the authority on a committed credential. Paste its summary line. Resolve **every** `[WARN]` —
its own and the build's — into an issue below, or into "safe here, because {one line}". An unaddressed warning
becomes a MAJOR finding.

## 2. Security

- Every new route, endpoint, and handler enforces authorization.
- Something validates the input at each trust boundary · a body · a query parameter · an environment value · an
  upload.
- Every query is parameterized. Never build a SQL, NoSQL, command, or template string by hand.
- Something encodes the output at each XSS sink.
- No secret and no PII sits in the source, the logs, an error message, or the client bundle.
- A dependency added here is not abandoned, not typosquat-shaped, and not over-permissioned.
- The code handles the error paths and tests them, not only the happy path.
- No N+1 query and no unbounded query sits on a path a user can reach.

## 3. Quality

Naming · function length · a test that exercises the intent and not the implementation · duplication and dead
code · accessibility for a UI (focus, alt text, keyboard, contrast against `.do-it/design/audit.md`) · the
adapter boundary (import from `hooks_dir` and never from `mock_data_dir`; `fixtures.ts` moves on `wire-swap`
and nobody deletes it).

Feature scope adds three more · inconsistency across tasks · duplication that emerged · a layering violation.

A non-software change adds these · clarity · brand voice · a citation · visual hierarchy · heading and alt-text
accessibility.

When this change's `### Gate passed` block in `.do-it/progress.md` logs `ui_verified: false`, nobody looked at
the UI. Do not credit a rendering claim you cannot check from the source.

## Output — this block, and nothing else

The `gates:`, `gate_output:`, and `findings:` lines follow
`{PLUGIN_ROOT}/references/briefs/review-finding-block.md` exactly. A `[BLOCK]` from the scanner carries
`src: security-check`. Your own judgment carries `src: quality`.

```
Stage 2 — Quality & security ({scope}: {change-id})
security-check.sh: {paste the summary line}
Warnings resolved: {N raised, M judged safe}
Strengths: {1-2 lines}
gates: tests {skipped}  typecheck {skipped}  lint {skipped}  build {n-a}  security {green|red|skipped}
gate_output: {the security-check.sh summary line, verbatim}
findings:
- [BLOCKER|MAJOR|MINOR] {file}:{line} · task {task-id} · {issue} · fix: {one line} · src: {quality|security-check}
Verdict: PASS | REVISE | REJECT
Blocking tasks: {task ids at fault, or "-"}
```

The thresholds:

- **PASS** — no BLOCKER, and 2 MAJOR or fewer.
- **REVISE** — 1 BLOCKER, or 3 or more MAJOR, and someone can fix them.
- **REJECT** — several BLOCKERs, or a design problem at the root.

**Any unmitigated security finding that a real user can reach is a BLOCKER.** The size of the diff does not
change that.

Every issue names the file, the line, and the task that introduced it. With no location, it is not an issue.

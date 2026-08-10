# Brief — Stage 2: quality & security

> Dispatched by review-work Step 1 / loop contract §7, parallel with Stage 1. Fill every `{slot}` including `{PLUGIN_ROOT}` — subagents cannot expand it, and an unfilled path makes the scan below silently do nothing.

Judge whether the work is good and safe. Stage 1 checks the spec — do not redo that.

**Scope:** {feature | task} · **Change:** {change-id} (task ids + layer tags in `.do-it/changes/{change-id}/tasks.md`)
**Diff:** {feature: `{base}..{head}`, `{base}` = `git merge-base <base-branch> HEAD`. task: sha `{sha}`.}
**Also read:** `.do-it/design/` if UI touched · grep `.do-it/progress.md` + `loop-memo.md` for this change's `[WARN]` lines.

## 1. Scan first — never eyeball for secrets

```bash
{PLUGIN_ROOT}/scripts/security-check.sh --range {base}..{head}
```

Authoritative for committed credentials. Paste its summary line. Resolve **every** `[WARN]` — its own and the build's — into an issue below or "safe here, because {one line}". Unaddressed warning = MAJOR finding.

## 2. Security

- Authorization enforced on every new route / endpoint / handler.
- Input validated at trust boundaries: bodies, query params, env, uploads.
- Queries parameterized — SQL/NoSQL/command/template never string-built.
- Output encoded at XSS sinks.
- No secrets or PII in source, logs, error messages, client bundle.
- Deps added here: not abandoned, typosquat-shaped, over-permissioned.
- Error paths handled and tested, not only happy path.
- No N+1 or unbounded queries on user-reachable paths.

## 3. Quality

Naming · function length · tests exercise intent not implementation · duplication and dead code · a11y if UI (focus, alt text, keyboard, contrast vs `.do-it/design/audit.md`) · adapter boundary (import from `hooks_dir` never `mock_data_dir`; `fixtures.ts` moved not deleted on `wire-swap`).

Feature scope adds: cross-task inconsistency, emergent duplication, layering violations.
Non-software: clarity, brand voice, citation, visual hierarchy, heading/alt-text a11y.

If this change's `### Gate passed` block in `.do-it/progress.md` logs `ui_verified: false`, nobody has looked at the UI. Do not credit any rendering claim you cannot verify from source.

## Output — this block, nothing else

The `gates:` / `gate_output:` / `findings:` lines follow `{PLUGIN_ROOT}/references/briefs/review-finding-block.md` exactly. A `[BLOCK]` from the scanner carries `src: security-check`; your own judgments carry `src: quality`.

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

PASS = no BLOCKER, ≤2 MAJOR. REVISE = 1 BLOCKER or 3+ MAJOR, fixable. REJECT = multiple BLOCKERs or a fundamental design problem.

**Any unmitigated security finding a real user could reach is a BLOCKER**, regardless of how small the diff is.

Every issue names file, line, and the task that introduced it — no location, not an issue.

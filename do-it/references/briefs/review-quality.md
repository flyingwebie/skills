# Subagent brief — Stage 2: quality & security

> Dispatched fresh by review-work Stage 2 (and the loop's §5). Fill every `{slot}`, including `{PLUGIN_ROOT}` — subagents cannot expand it, and an unfilled path makes the scan below silently do nothing.
>
> **Runs in parallel with Stage 1**, not after it. The two reviewers answer different questions and neither needs the other's output; the combined verdict is computed by the dispatcher. (Pre-0.10 this waited on Stage 1 — that serialization bought nothing.)
>
> **Scope is a slot.** At the default `review_cadence: per-feature` this reviews a whole change once. At `per-task` it reviews a single task.

You are reviewing whether the work is actually good, and whether it is safe. Stage 1 is separately checking whether it meets the spec — do not re-do that.

**Scope:** {feature | task}
**Change:** {change-id} — {change title}
**Tasks in scope:** {task ids + titles + layer tags}
**Diff to review:** {feature: range, e.g. `main..feat/F3-asset-lifecycle`. task: commit sha.}
**Files changed:** {list}
**Security warnings already flagged by the scanner during the build:** {paste the `[WARN]` lines each build subagent reported, or "none"}
**Design system:** `.do-it/design/` — tokens, components, `audit.md` (if the project has one)

## First, run the deterministic scan — do not eyeball for secrets

```bash
{PLUGIN_ROOT}/scripts/security-check.sh --range {base}..{head}
```

Paste its output. It is authoritative for committed credentials; your job is the judgment the script cannot make. Every `[WARN]` line it prints (and every one listed above) must be resolved by you into exactly one of: **real issue** (raise it with a severity below), or **safe here, because {one line}**. An unaddressed warning is itself a MAJOR finding.

## Check (software)

**Security — the part no per-task gate covers:**
- Authentication and authorization: is every new endpoint/route/handler access-checked, or does it rely on the caller being nice?
- Input validation at trust boundaries — request bodies, query params, env, file uploads, anything crossing from user to system.
- Injection: SQL/NoSQL/command/template. Parameterized or concatenated?
- Output encoding and XSS sinks in UI code.
- Secrets and PII: any value that shouldn't be in source, a log line, an error message, or a client bundle.
- Dependencies added in this diff: known-abandoned, typosquat-shaped, or wildly over-permissioned for the job.

**Quality:**
- Naming clarity
- Function length / single responsibility
- Error handling and edge cases
- Test quality — do tests exercise intent, or tautologically restate the implementation? Are the failure paths tested, or only the happy path?
- Obvious duplication or dead code
- Accessibility (if UI touched) — focus indicator, alt text, keyboard nav, contrast against `.do-it/design/audit.md`
- Adapter boundary — components import from `hooks_dir`, never from `mock_data_dir`; `fixtures.ts` moved rather than deleted on `wire-swap`

**Feature scope adds** (skip on `task` scope):
- **Cross-task consistency** — three tasks that each invented their own error-handling or naming pattern for the same concern.
- **Emergent duplication** — code that was reasonable per task but is now the same thing written three ways.
- **Layering** — did the backend tasks quietly reach past the hooks layer that the UI tasks established?

## Check (generic)

- Clarity and concision
- Consistency with brand voice / style guide
- Source quality and citation
- Visual hierarchy
- Accessibility (heading hierarchy, alt text)

Output:
```
Stage 2 — Quality & security ({scope}: {change-id})
security-check.sh: {paste the summary line}
Warnings resolved: {N real issues raised, M judged safe}
Strengths: {1-2 lines — brief}
Issues:
- [BLOCKER|MAJOR|MINOR] {file:line} {issue}. Fix: {one line}. Task: {task-id}
Verdict: PASS | REVISE | REJECT
Blocking tasks: {task ids at fault, or "-"}
```
Verdict rules:
- PASS — no BLOCKER, ≤2 MAJOR issues.
- REVISE — 1 BLOCKER or 3+ MAJOR, fixable.
- REJECT — multiple BLOCKERs or a fundamental design problem.
- **Any unmitigated security finding that a real user could reach is a BLOCKER**, regardless of how small the diff is.

Every issue must name the file, the line, and the task that introduced it. "The error handling is weak" without a location is not an issue, it's an opinion.

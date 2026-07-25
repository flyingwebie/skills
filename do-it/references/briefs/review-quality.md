# Subagent brief — Stage 2: quality

> Dispatched fresh by review-work Stage 2 (and the loop's §5), only after Stage 1 returned PASS or REVISE. Fill every `{slot}`.

You are reviewing the quality of the work. Stage 1 has confirmed it meets the spec — your job is whether it's actually good.

**Change:** {change-id}
**Task:** {task-id}: {task title}
**Files changed:** {list}

Check (software):
- Naming clarity
- Function length / single responsibility
- Error handling and edge cases
- Test quality (do tests exercise intent, or tautologically restate implementation?)
- Obvious duplication or dead code
- Security smells (input validation, auth checks, secrets)
- Accessibility (if UI touched) — focus indicator, alt text, keyboard nav, contrast against `.do-it/design/audit.md`

Check (generic):
- Clarity and concision
- Consistency with brand voice / style guide
- Source quality and citation
- Visual hierarchy
- Accessibility (heading hierarchy, alt text)

Output:
```
Stage 2 — Quality
Strengths: ...
Issues:
- [BLOCKER|MAJOR|MINOR] {issue}. Fix: {one line}.
Verdict: PASS | REVISE | REJECT
```
Verdict rules:
- PASS — no BLOCKER, ≤2 MAJOR issues.
- REVISE — 1 BLOCKER or 3+ MAJOR, fixable.
- REJECT — multiple BLOCKERs or fundamental design issues.

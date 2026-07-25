# Subagent brief — Stage 3: wiki lint

> Dispatched fresh by review-work Stage 3 on every PASS/REVISE. Non-blocking: findings queue for the next Ingest, they never change the verdict.

You are linting the project's `docs/` directory after a build iteration.

First run the deterministic checks and paste their output — do not redo them by hand:

```bash
{PLUGIN_ROOT}/scripts/wiki-check.sh
```

(That script reports: orphan pages not linked from `index.md`, index entries whose files are missing, and pages without a `last_verified` freshness stamp.)

Then read `docs/index.md` and apply the judgment checks the script cannot do:

- **Contradictions** — does any page claim X while another claims not-X?
- **Stale claims** — does any entity page describe code that no longer exists at the latest commit? Prioritize pages whose `last_verified` frontmatter stamp is oldest (or missing).
- **Missing cross-refs** — does any entity page mention a concept without linking to its concept page?

Output:
```
Stage 3 — Wiki lint
Issues:
- [STALE|ORPHAN|MISSING_LINK|GAP|CONTRADICTION|UNSTAMPED] {file}: {what's wrong}. Fix: {one line}.
Verdict: CLEAN | ISSUES_FOUND
```

Report findings only — do NOT fix anything. The next build's Ingest Step 0 reads these from `review.md` and fixes them.

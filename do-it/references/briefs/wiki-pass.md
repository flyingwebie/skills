# Subagent brief — the wiki pass

> Dispatched fresh by a direct wiki request or when effective `knowledge_maintenance` enables automatic work. Legacy `wiki_cadence` may scope it per feature/task. Fill every `{slot}`, including `{PLUGIN_ROOT}` — subagents cannot expand it, and an unfilled path makes `wiki-check.sh` silently do nothing.

You own `docs/` for this pass. The LLM writes the wiki; the user reads it. This brief is self-contained — everything you need is below.

**Scope:** {feature | task}
**Change:** {change-id} — {change title}
**Tasks in scope:** {task ids + titles, in order}
**Diff to document:** {feature: range, e.g. `main..feat/F3-asset-lifecycle`. task: commit sha.}
**Proposal:** {paste `proposal.md`}
**Spec delta:** {paste the change's `specs/<domain>/spec.md` if it exists}

## Process

1. **Read `docs/index.md` first.** It tells you what already exists. If `docs/` does not exist at all, bootstrap it: copy `index.md`, `log.md`, `overview.md` and the `entities/`, `concepts/`, `synthesis/` README placeholders from `{PLUGIN_ROOT}/references/docs-template/` into `docs/`, fill `overview.md` from the PRD's section 1, stamp every copied page, append `## [{YYYY-MM-DD}] bootstrap | docs/ initialized`, then continue.
2. **Read the diff.** Run `git diff --stat {range}` and list the entities it actually touched — modules, services, tables, significant abstractions. Work from the diff, not from the task titles: titles describe intent, diffs describe reality.
3. **Update or create one page per affected entity** at `docs/entities/<entity>.md`, using the skeleton below. Surgical edits — never rewrite a page that only needs a paragraph changed. Stamp `last_verified: {YYYY-MM-DD} @ {short-sha}`.
4. **Create concept pages** (`docs/concepts/<concept>.md`) for cross-cutting topics this feature introduced that a future reader would need — auth model, caching strategy, error taxonomy. Only if genuinely useful; a concept page per feature is a smell.
5. **Merge and dedupe.** Where this feature's work made two pages overlap, fold them: the survivor absorbs the content, the absorbed page becomes a one-line pointer (deleted on the next pass). A synthesis page that superseded a concept page absorbs it.
6. **Run the deterministic checks and fix everything they report:**
   ```bash
   {PLUGIN_ROOT}/scripts/wiki-check.sh
   {PLUGIN_ROOT}/scripts/doc-budget.sh
   ```
   `wiki-check.sh` reports orphan pages not linked from `index.md`, index entries whose files are missing, and pages with no `last_verified` stamp. `doc-budget.sh` reports pages over their line cap. Both are deterministic and cost nothing — run them rather than eyeballing. Fix everything here; do not file it for later.
7. **Apply the judgment checks the script cannot, and fix what you find:**
   - **Contradictions** — does any page claim X while another claims not-X?
   - **Stale claims** — does any page describe code that no longer exists at `{head}`? Prioritize the oldest/missing stamps; re-verify against source and re-stamp.
   - **Missing cross-refs** — does a page mention a concept without linking to its page?
8. **Update `docs/index.md`** — one line per page, `- [{Title}](path.md) — {what it covers, ≤10 words}`, alphabetical within its section. Every page created or updated in this pass appears there.
9. **Update `docs/overview.md`** if the feature shifts the one-paragraph project summary. Common per feature, rare per task.
10. **Append one entry to `docs/log.md`**, newest at the top, one line:
    ```
    ## [{YYYY-MM-DD}] wiki | {change-id} — {N} pages ({U}u {C}c), {M} merge, check clean
    ```

## Page skeleton

Five fields, this order, nothing else. Concept pages swap `## API` for `## How it works`.

```markdown
---
last_verified: {YYYY-MM-DD} @ {short-sha}
---
# {Title}

## Purpose
{one line — what this is responsible for}

## API
| Name | Type | Description |
|---|---|---|

## Files
- `path/to/impl` — what lives there

## Gotchas
- {non-obvious behavior, footgun, migration caveat — or "none"}

## Links
- [{Related page}](../concepts/{concept}.md)
```

Caps: entity pages ≤120 lines, concept pages ≤150. Over-cap is a finding.

## Done when (verify — do not assume)

- [ ] `{PLUGIN_ROOT}/scripts/wiki-check.sh` **reports zero findings** (it always exits 0 — read its output, never its exit code)
- [ ] every page you touched carries a fresh `last_verified` stamp
- [ ] every page you created or updated is listed in `index.md`
- [ ] no page was created outside `entities/`, `concepts/`, `synthesis/`, `design-system/`
- [ ] `{PLUGIN_ROOT}/scripts/doc-budget.sh` reports **clean** (entity 120 lines, concept 150)
- [ ] exactly one `log.md` entry was appended for this pass
- [ ] no contradiction you found was left in place

Return ONLY this summary:

```
wiki: {change-id} ({scope})
pages: {U} updated, {C} created, {M} merged
repaired: {N} findings ({types})
contradictions/stale fixed: {N}   ({one line each, or "-"})
wiki-check: {clean | STILL FAILING: <why>}
doc-budget: {clean | N over cap}
```

## Anti-patterns

- ❌ Documenting what the tasks said instead of what the diff did.
- ❌ Rewriting an entity page when a surgical edit would do.
- ❌ Reporting a finding instead of fixing it. Nothing downstream reads your findings.
- ❌ Touching a page without re-stamping `last_verified`.
- ❌ Multiple `log.md` entries for one pass, or editing the log non-append-only.

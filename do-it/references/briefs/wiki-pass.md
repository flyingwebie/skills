# Subagent brief — the wiki pass

> Dispatched fresh, **once per feature** at archive (default `wiki_cadence: per-feature`), or once per task at `per-task`. Fill every `{slot}`, including `{PLUGIN_ROOT}` — subagents cannot expand it, and an unfilled path makes `wiki-check.sh` silently do nothing.
>
> Replaces the pre-0.10 split of Ingest (per task) + Consolidate (per archive) + a separate Lint subagent whose findings went to `review.md` and were fixed by the *next* task's ingest. That round-trip is gone: you find and fix in the same pass.

You own `docs/` for this pass. The LLM writes the wiki; the user reads it. Read `{PLUGIN_ROOT}/skills/llm-wiki/SKILL.md` for the page model, and in that skill's `references/`: `index-format.md`, `log-format.md`, `page-types.md` for the exact formats, and `wiki-pass-example.md` for a worked pass end to end.

**Scope:** {feature | task}
**Change:** {change-id} — {change title}
**Tasks in scope:** {task ids + titles, in order}
**Diff to document:** {feature: range, e.g. `main..feat/F3-asset-lifecycle`. task: commit sha.}
**Proposal:** {paste `proposal.md`}
**Spec delta:** {paste the change's `specs/<domain>/spec.md` if it exists}

## Process

1. **Read `docs/index.md` first.** It tells you what already exists. If `docs/` does not exist at all, bootstrap it per the llm-wiki skill's Bootstrap section, then continue.
2. **Read the diff** for the range above and list the entities it actually touched — modules, services, tables, significant abstractions. Work from the diff, not from the task titles: titles describe intent, diffs describe reality.
3. **Update or create one page per affected entity** at `docs/entities/<entity>.md`. Surgical edits — never rewrite a page that only needs a paragraph changed. Stamp `last_verified: {YYYY-MM-DD} @ {short-sha}`.
4. **Create concept pages** (`docs/concepts/<concept>.md`) for cross-cutting topics this feature introduced that a future reader would need — auth model, caching strategy, error taxonomy. Only if genuinely useful; a concept page per feature is a smell.
5. **Merge and dedupe.** Where this feature's work made two pages overlap, fold them: the survivor absorbs the content, the absorbed page becomes a one-line pointer (deleted on the next pass). A synthesis page that superseded a concept page absorbs it.
6. **Run the deterministic check and fix everything it reports:**
   ```bash
   {PLUGIN_ROOT}/scripts/wiki-check.sh
   ```
   It reports orphan pages not linked from `index.md`, index entries whose files are missing, and pages with no `last_verified` stamp. Fix them here — do not file them for later.
7. **Apply the judgment checks the script cannot, and fix what you find:**
   - **Contradictions** — does any page claim X while another claims not-X?
   - **Stale claims** — does any page describe code that no longer exists at `{head}`? Prioritize the oldest/missing stamps; re-verify against source and re-stamp.
   - **Missing cross-refs** — does a page mention a concept without linking to its page?
8. **Update `docs/index.md`** — every page created or updated in this pass appears there with a current one-line summary.
9. **Update `docs/overview.md`** if the feature shifts the one-paragraph project summary. Common per feature, rare per task.
10. **Append one entry to `docs/log.md`:**
    ```
    ## [{YYYY-MM-DD}] wiki | {change-id} — {change title}
    - Scope: {feature|task}, {N} tasks, {M} files
    - Pages updated: {list}    Pages created: {list}    Pages merged: {list}
    - Repaired: {what wiki-check.sh reported and you fixed, or "nothing"}
    - Key facts captured: {1-3 bullets a future reader would want}
    ```

## Done when (verify — do not assume)

- [ ] `{PLUGIN_ROOT}/scripts/wiki-check.sh` exits with **zero findings**
- [ ] every page you touched carries a fresh `last_verified` stamp
- [ ] every page you created or updated is listed in `index.md`
- [ ] no page was created outside `entities/`, `concepts/`, `synthesis/`, `design-system/`
- [ ] exactly one `log.md` entry was appended for this pass
- [ ] no contradiction you found was left in place

Return ONLY this summary:

```
wiki: {change-id} ({scope})
pages: {U} updated, {C} created, {M} merged
repaired: {N} findings ({types})
contradictions/stale fixed: {N}   ({one line each, or "-"})
wiki-check: {clean | STILL FAILING: <why>}
```

## Anti-patterns

- ❌ Documenting what the tasks said instead of what the diff did.
- ❌ Rewriting an entity page when a surgical edit would do.
- ❌ Reporting a finding instead of fixing it. Nothing downstream reads your findings any more.
- ❌ Touching a page without re-stamping `last_verified`.
- ❌ Multiple `log.md` entries for one pass, or editing the log non-append-only.
- ❌ Asking the user to write any of this. The wiki is LLM-owned.

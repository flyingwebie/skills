# index.md — format

The catalog of every page in the wiki. Read first, before drilling into any page.

Shape: `${CLAUDE_PLUGIN_ROOT}/references/docs-template/index.md`. Copied on bootstrap; keep its section order.

## Update rules

- **One line per page**: `- [{Title}](path.md) — {what it covers, ≤10 words}`.
- **Alphabetical within each section. Title-case link text.**
- **Add the page in the same pass that created it.** A page not in the index might as well not exist.
- **Rewrite the summary line when the page's scope changes substantially.**
- **Categories are fixed**: Overview, Entities, Concepts, Design system, Synthesis, Log. A new category is a wiki schema bump.

## Not in the index

- ❌ Sub-page granularity — don't list every H2.
- ❌ Internal-only files (`docs/.scratch/`).
- ❌ Files outside `docs/`. The index is for the wiki, not the codebase.

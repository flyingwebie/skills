# log.md — format

Chronological append-only log of every wiki operation. Each entry uses the prefix `## [YYYY-MM-DD] <op> | <title>` so grep is cheap:

```bash
grep "^## \[" docs/log.md | tail -10        # last 10 entries
grep "^## \[2026-05-26\]" docs/log.md       # today's entries
grep "^## \[.*\] lint" docs/log.md          # all lint passes
```

## Operations (the `<op>` field)

- `bootstrap` — first run, docs/ initialized
- `ingest` — after a successful build
- `lint` — wiki linter run (usually during review)
- `query` — a query that resulted in a wiki update or synthesis page
- `design` — `/do-it:design` updated design system pages
- `map` — `/do-it:map` updated brownfield pages
- `migration` — converted from another tool's layout

## Entry templates

### bootstrap

```markdown
## [2026-05-26] bootstrap | docs/ initialized

Created from `${CLAUDE_PLUGIN_ROOT}/references/docs-template/`:
- index.md, log.md, overview.md
- entities/ (empty), concepts/ (empty)

PRD-derived overview: {one-line summary}.
```

### ingest

```markdown
## [2026-05-26] ingest | 2026-05-26-add-oauth/T2: Configure Google provider

**Files changed**: src/auth.ts, src/auth.test.ts (commit a3f8c92)

**Entity pages updated**:
- entities/auth-service.md — added Google provider section

**Concept pages created**:
- concepts/oauth-flow.md — initial draft

**Key facts**
- Auth.js v5 OAuth handles redirect dance; we configure clientId/clientSecret only
- Env vars GOOGLE_CLIENT_ID, GOOGLE_CLIENT_SECRET
```

### lint

```markdown
## [2026-05-26] lint | Stage 3 of /do-it:review

**Issues found**: 2
- STALE: entities/auth-service.md mentions removed function `validateLegacyToken` — fix on next ingest
- MISSING_LINK: entities/auth-service.md → concepts/oauth-flow.md (new page not yet linked)

**Issues queued** to `.do-it/changes/2026-05-26-add-oauth/review.md`.
```

### query

```markdown
## [2026-05-27] query | "How does session refresh work?"

**Read**: entities/auth-service.md, concepts/authentication.md
**Synthesis**: concepts/session-refresh.md (new page)

The user asked. The answer required combining the auth service code with the session model. Filed back as a concept page so the next query is cheaper.
```

### design

```markdown
## [2026-05-26] design | Design system created

- 3 personas; "Mobile Sam" is primary
- Color: blue-leaning brand, neutral cool gray; dark mode supported
- Typography: 1.2 modular scale; Inter (sans), JetBrains Mono (mono)
- 7 components specified
- WCAG AA verified
- Mirrored to docs/design-system/
```

### map

```markdown
## [2026-05-25] map | Brownfield codebase mapped (full mode)

7 files written to .do-it/codebase/:
- STACK.md (42 lines), INTEGRATIONS.md (28 lines), ARCHITECTURE.md (84 lines),
  STRUCTURE.md (51 lines), CONVENTIONS.md (37 lines), TESTING.md (24 lines),
  CONCERNS.md (19 lines)

Migrated from: GSD (.planning/codebase/ → backed up to .do-it/migration-backup/)
```

### migration

```markdown
## [2026-05-25] migration | Ralph Loop v0.1 → Do-it v0.2

- 12 stories migrated from plan.json
- 7 with passes:true → archived changes
- 5 with passes:false → open changes
- Old plan.json backed up to .do-it/migration-backup/plan.json.bak
```

## Rules

- **Append only.** Never edit history. If something was wrong, write a correction entry, not a rewrite.
- **One entry per operation.** Don't batch ingests across multiple tasks.
- **ISO date.** YYYY-MM-DD. No times needed — order within a day is implicit by file position.
- **Title is human-readable.** Not a slug.
- **Newest entries at the top.** New entries go right under the header.

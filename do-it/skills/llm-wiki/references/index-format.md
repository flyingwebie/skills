# index.md — format

The catalog of every page in the wiki. Read first, before drilling into any page.

## Structure

```markdown
# Index

> Catalog of every page in this wiki. Read this first.

## Overview
- [Project Overview](overview.md) — {one-line summary}

## Entities
> One page per module, service, table, or significant abstraction.
- [Auth Service](entities/auth-service.md) — handles login, session, OAuth providers
- [User Model](entities/user.md) — the user entity, schema, key relations
- [Billing](entities/billing.md) — Stripe integration, subscription lifecycle
- {alphabetical, one line each}

## Concepts
> Cross-cutting topics.
- [Authentication flow](concepts/authentication.md) — how a session is created and validated
- [Error handling](concepts/error-handling.md) — Result type, boundaries, logging
- [Routing convention](concepts/routing.md) — file-based routes, dynamic segments
- {alphabetical, one line each}

## Design system
> Populated by /do-it:design.
- [Overview](design-system/overview.md)
- [Personas](design-system/personas.md)
- [Colors](design-system/colors.md)
- [Typography](design-system/typography.md)
- [Spacing](design-system/spacing.md)
- [Components](design-system/components.md)

## Synthesis
> Created when a query benefits from cross-page reasoning.
- {none initially; added on demand}

## Log
- [Chronological log](log.md) — append-only history of ingests, lints, queries.
```

## Update rules

- **One line per page.** "{Title}" — {what it covers in 10 words or fewer}.
- **Alphabetical within each section.**
- **Title-case for the link text.**
- **Always add new pages here on the same ingest that created them.** A page not in the index might as well not exist.
- **Update the summary line if the page's scope changed substantially.**
- **Categories are fixed**: Overview, Entities, Concepts, Design system, Synthesis, Log. Don't invent new categories without bumping the wiki schema.

## What does NOT go in the index

- ❌ Sub-page granularity (don't list every H2 of every page).
- ❌ Internal-only files (e.g., draft notes in `docs/.scratch/`).
- ❌ Files outside `docs/` (the index is for the wiki, not the codebase).

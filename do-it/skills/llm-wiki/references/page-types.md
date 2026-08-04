# Page Types

Four types in `docs/`. Stay close to the template. Caps: entity ≤120 lines, concept ≤150.

## Overview — `docs/overview.md`

Singular. One paragraph + links.

```markdown
# {Project Name} — Overview

{One paragraph: what this project does, who it's for, what's interesting about it.}

## What this project does
{From PRD §1.1 + §1.2}

## Who it's for
{From PRD §1.3. Link `entities/personas.md` if it exists.}

## Where to start reading
- [Architecture](concepts/architecture.md) — the high-level shape
- [Data model](concepts/data-model.md)
- [Design system](design-system/overview.md)
```

## Entity — `docs/entities/<name>.md`

One per significant module, service, table, abstraction. Five sections, this order.

```markdown
---
last_verified: {YYYY-MM-DD} @ {short-sha}
---
# {Entity Name}

## Purpose
{One line: what it is responsible for, and what it is NOT.}

## API
{Methods, endpoints, fields, props, columns other parts of the system use.}

| Name | Type | Description |
|---|---|---|

## Files
- `path/to/main` — primary implementation
- `path/to/tests` — test suite

## Gotchas
- {Non-obvious behavior, migration, performance footgun, security caveat — or "none".}

## Links
- [{Concept}](../concepts/{concept}.md) — how this entity uses it
- [{Entity}](./{entity}.md) — depends on / used by
```

## Concept — `docs/concepts/<name>.md`

One per cross-cutting topic. Concepts are about *how things work*; entities about *what things are*.

```markdown
---
last_verified: {YYYY-MM-DD} @ {short-sha}
---
# {Concept Name}

> One-line description.

## What it is
{Plain English, 1-3 paragraphs.}

## How it works in this project
{Concrete to this codebase. Step-by-step if it's a flow. Mermaid if a diagram earns it.}

## Where it shows up
- [{Entity}](../entities/{entity}.md) — how this entity uses the concept
```

## Synthesis — `docs/synthesis/<topic>.md`

Created on demand, when a Query had to combine pages and the result is worth preserving.

```markdown
---
last_verified: {YYYY-MM-DD} @ {short-sha}
---
# {Synthesis Topic}

> Filed {date} from a query: "{the original question}".

## Answer
{Synthesized answer. Cite the source pages liberally.}

## Source pages
- [{Page}](../entities/page.md) — what was drawn from it

## Stayed unanswered
{Anything unresolved; flag for the next pass.}
```

## Naming

- **Filename**: kebab-case, lowercase, singular unless intrinsically plural. `user-service.md`, `permissions.md`.
- **Title**: title-case, human-readable. "User Service".
- **No suffix noise**: `auth.md` not `auth-page.md`; `oauth-flow.md` not `oauth-flow-concept.md`.

## Not in a page

- ❌ Code blocks over 30 lines. Link the source file.
- ❌ Conversational tone. The wiki is a reference, not a tutorial.
- ❌ "TODO: write later" stubs. Write it or don't create the page.
- ❌ External docs duplicated. Link, don't copy.
- ❌ Fabricated examples. Paste from the actual codebase.

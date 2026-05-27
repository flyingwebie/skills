# Page Types

Four primary types in `docs/`. Each has a template. Stay close to the template for consistency.

## Overview — `docs/overview.md`

Singular file. One paragraph + links.

```markdown
# {Project Name} — Overview

{One paragraph: what this project does, who it's for, what's interesting about it.}

## What this project does
{From PRD §1.1 + §1.2}

## Who it's for
{From PRD §1.3. Link: `entities/personas.md` if it exists.}

## Where to start reading
- [Architecture](concepts/architecture.md) — the high-level shape
- [Data model](concepts/data-model.md)
- [Design system](design-system/overview.md)
```

## Entity — `docs/entities/<name>.md`

One per significant module, service, table, abstraction. Singular, kebab-case filename.

```markdown
# {Entity Name}

> One-line description.

## Purpose
{Why this entity exists. What it's responsible for. What it is NOT responsible for.}

## Interface

### Public API
{The methods, endpoints, fields, props that other parts of the system use.}

| Name | Type | Description |
|---|---|---|
| ... | ... | ... |

### Events / signals (if applicable)
{Emitted events; observable state changes.}

## Schema / data model (if applicable)
{Fields, types, relations. Mermaid ER diagram if useful.}

## Behavior

{Key behaviors in prose or as bullet points. Link to relevant spec scenarios in `.do-it/specs/`.}

## Dependencies
- {Other entities this depends on; one-line why}

## Used by
- {Entities that depend on this; one-line how}

## Files
- `path/to/main` — primary implementation
- `path/to/tests` — test suite
- {relevant files}

## Gotchas
- {Anything non-obvious. Migrations, performance footguns, security caveats.}

## Related concepts
- [{Concept}](../concepts/{concept}.md)
```

## Concept — `docs/concepts/<name>.md`

One per cross-cutting topic. Concepts are about *how things work*; entities are about *what things are*.

```markdown
# {Concept Name}

> One-line description.

## What it is
{Plain-English explanation, 1-3 paragraphs.}

## How it works in this project

{Concrete description specific to this codebase. Step-by-step if it's a flow.}

```mermaid
sequenceDiagram
    User->>App: action
    App->>API: ...
```

## Where it shows up
- [{Entity}](../entities/{entity}.md) — how this entity uses the concept
- [{Entity}](../entities/{entity}.md) — ...

## Trade-offs
{Why this approach was chosen; what was rejected.}

## Open questions
{If any; otherwise omit.}

## References
{External docs, RFCs, papers — if this concept came from somewhere specific.}
```

## Synthesis — `docs/synthesis/<topic>.md`

Created on demand. When a query required combining multiple pages and the synthesis itself is useful for future readers, file it as a page.

```markdown
# {Synthesis Topic}

> One-line description. Linked from index.md.

> Filed on {date} from a query: "{the original question}".

## Question
{Restate the question.}

## Answer

{Synthesized answer drawing on multiple pages. Cite the source pages liberally.}

## Source pages
- [{Page 1}](../entities/page-1.md) — what was drawn from it
- [{Page 2}](../concepts/page-2.md) — ...

## Stayed unanswered
{Anything the synthesis couldn't fully resolve; flag for future ingest.}
```

## Naming conventions

- **Filename**: kebab-case, lowercase, descriptive. `user-service.md`, not `User_Service.md` or `userservice.md`.
- **Title (`# heading`)**: title-case, human-readable. "User Service", not "user-service".
- **Avoid suffix/prefix noise**: `auth.md` not `auth-page.md`, `oauth-flow.md` not `oauth-flow-concept.md`.
- **Plural vs singular**: prefer singular unless the entity is intrinsically a collection. `user.md` (the entity), `permissions.md` (intrinsically plural).

## What does NOT go in a page

- ❌ Code blocks longer than 30 lines. Link to the source file instead.
- ❌ Conversational tone. The wiki is a reference, not a tutorial.
- ❌ "TODO: write this later" stubs. Either write it or don't create the page.
- ❌ External documentation duplicated. Link, don't copy.
- ❌ Marketing/positioning. Save for README.

## Maintenance rules

- **Surgical edits, not rewrites.** When code changes, update the affected section of the entity page, not the whole page.
- **Link liberally.** Every entity mentions its concepts; every concept lists entities that use it.
- **Diagrams in Mermaid.** Renders in GitHub and most LLM viewers.
- **Examples close to code.** When you include an example, paste from the actual codebase (not a fabricated snippet).

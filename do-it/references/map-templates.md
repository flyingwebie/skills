# Map output templates

> Read by mapper subagents only. The `map-codebase` orchestrator passes this path and never reads the file itself — that is the context-hygiene contract.

Every file opens with this frontmatter. The values come from your dispatch prompt; do not invent them.

~~~yaml
---
last_mapped_commit: <sha>
last_mapped_at: <ISO timestamp>
scope: full | paths:<comma-list>
focus: tech | arch | quality | concerns
---
~~~

Rules for all seven:

- Headings verbatim — downstream commands parse them. Do not add, rename, or reorder.
- Body lines are terse: `{thing} — {fact}`. No prose paragraphs except where a template asks for one.
- A section with nothing in it gets `- none`. Never delete the heading.
- Cite paths, versions, and commands exactly. Everything else can be compressed.

## STACK.md — focus: tech

~~~markdown
# Stack

## Languages
- {language} {version} — {used for}

## Frameworks
- {framework} {version} — {used for}

## Package managers
- {npm | pnpm | uv | poetry | cargo | go} — lockfile at {path}

## Key dependencies
| Package | Version | Used for |
|---|---|---|

## Runtime versions
- {node | python | rust | go} {version} — pinned in {file}

## Build tooling
- {vite | webpack | turbopack | …} — config at {path}
~~~

## INTEGRATIONS.md — focus: tech

~~~markdown
# Integrations

## External APIs
- {name} ({base URL or service}) — {purpose}; auth {method}

## Databases
- {Postgres | MySQL | SQLite | Mongo | …} — schema {path}; migrations {path}

## Message queues / pub-sub
- {name} — {purpose}

## Third-party SDKs
- {Stripe | Sentry | Auth0 | …} — {purpose}; env vars {names}

## Webhooks
- IN: {path} — from {service}
- OUT: {service} — fired by {component}
~~~

## ARCHITECTURE.md — focus: arch

~~~markdown
# Architecture

## Components
- {component} — {responsibility}; at {path}

## Data flow
{One paragraph: how a request travels through the system.}

## Diagram
```mermaid
graph TD
    A[Client] --> B[Edge / CDN]
    B --> C[App Router]
    C --> D[API Routes]
    D --> E[Service Layer]
    E --> F[(Database)]
```

## Request lifecycle
1. {step}
2. {step}

## Cross-cutting
- Auth: {how}
- Caching: {strategy}
- Error handling: {convention}
~~~

## STRUCTURE.md — focus: arch

~~~markdown
# Structure

## Top-level layout
```
src/
├── …
└── …
```

## Where things live
| What | Path |
|---|---|
| Routes | … |
| Components | … |
| Hooks | … |
| Server logic | … |
| Tests | … |
| Migrations | … |

## Naming patterns
- Files: {kebab-case | PascalCase | camelCase} — e.g. {example}
- Folders: {pattern}
- Components: {pattern}
- Tests: {pattern}
~~~

## CONVENTIONS.md — focus: quality

~~~markdown
# Conventions

## Code style
- Formatter: {prettier | rustfmt | black | …}
- Linter: {eslint | ruff | …}
- Style guide: {Airbnb | StandardJS | custom at {path}}

## Naming
- Variables {camelCase} · Functions {…} · Types/Classes {PascalCase} · Constants {SCREAMING_SNAKE}

## Imports & exports
- {ordering rules}; barrel files {yes | no}

## Commits
- Style: {conventional | gitmoji | freeform}
- Recent subjects: {3-5 real lines from git log}

## Branching
- Main: {main | master}; feature branches {pattern}; PR workflow {…}

## Comments & docs
- JSDoc / docstrings: {yes | no | where required}
~~~

## TESTING.md — focus: quality

~~~markdown
# Testing

## Framework
- {Vitest | Jest | pytest | go test | …}

## Layout
- Tests live: {co-located | tests/ | __tests__/}
- File pattern: `*.test.ts` | `*.spec.ts` | `test_*.py` | …

## Test types in use
- Unit {…} · Integration {…} · E2E {Playwright | Cypress | none}

## Fixtures
- {location, pattern, factories}

## Coverage
- Tool {…}; target {if specified}; current {if known}

## CI gates
- {tests | typecheck | lint | build}
- Pipeline at {.github/workflows/… | .gitlab-ci.yml | …}
~~~

## CONCERNS.md — focus: concerns

Observations, not a roadmap. Say where, what, and why it matters.

~~~markdown
# Concerns

## Tech debt
- {location} — {what's wrong}; {why it matters}; {rough effort}

## Suspicious patterns
- {pattern} — {where}; {why it looks off}

## Security smells
- {smell} — {where}; {severity guess}

## Hot spots
- {files with frequent churn or many TODOs}

## Missing or outdated
- {tests, docs, lockfile, deprecated deps}

## Inconsistencies
- {two ways of doing one thing, e.g. mixed routing patterns}
~~~

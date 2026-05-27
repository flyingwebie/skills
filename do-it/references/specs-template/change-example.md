# Change Folder Template

This is the canonical structure for `.do-it/changes/<YYYY-MM-DD-change-id>/`. `/do-it:build` creates this on the first iteration of a new change and updates it each iteration.

```
.do-it/changes/2026-05-26-add-oauth/
├── proposal.md              REQUIRED — why & scope
├── design.md                OPTIONAL — only if "full spec" applies
├── tasks.md                 REQUIRED — TDD checklist; updated as tasks complete
└── specs/                   REQUIRED on archive — delta to merge into .do-it/specs/
    └── <domain>/
        └── spec.md
```

## proposal.md — required

```markdown
# {Change title — imperative, e.g. "Add OAuth providers"}

## Why
{One paragraph: what problem this solves, who benefits, what triggered the request.}

## Scope
- {Bullet list of what's in}
- {…}

## Out of scope
- {Bullet list of what's explicitly NOT in this change}
- {Defer to a future change with rationale}

## Acceptance
- {Testable conditions — copied into tasks.md as test seeds}
- {…}

## Risk / Reversibility
{One line each:}
- Risk: {what could go wrong}
- Reversibility: {trivial / requires migration rollback / one-way door}
```

## design.md — optional (full spec only)

Only include for changes where the implementation approach itself needs to be reviewed: cross-team work, public API/contract changes, migrations, security-relevant code.

```markdown
# Design: {Change title}

## Approach
{Short technical description. Diagrams welcome.}

## Files touched
- `path/to/file` — what changes
- …

## Data model changes
{Schema diffs, migration outline, backfill needed.}

## Dependencies
{New packages, env vars, external services.}

## Rejected alternatives
- {Alternative}: {why rejected — one line}
- …

## Rollout
{Feature flag? Phased? Migration window? Specific stages.}
```

## tasks.md — required, mutated each iteration

```markdown
# Tasks: {Change title}

Each task is a vertical slice. Each maps to one failing test (software) or one acceptance criterion (generic). Each is **one commit** when complete.

- [ ] T1: {imperative — "Add X to Y"}. Acceptance: {one testable line}.
- [ ] T2: …
- [ ] T3: …

## Notes for the loop
{Anything the next iteration needs to know — discovered constraints, decisions, gotchas.}
```

As each task completes, `/do-it:build` checks its box and appends a brief outcome.

## specs/<domain>/spec.md — required on archive

The delta. See `openspec-model.md` for the three section semantics (ADDED / MODIFIED / REMOVED).

```markdown
# {Domain Name} (delta)

## ADDED Requirements
### Requirement: {New capability}
…

## MODIFIED Requirements
### Requirement: {Existing capability that changes}
…

## REMOVED Requirements
(usually empty)
```

When `/do-it:review` returns PASS and `/do-it:build` (or the loop) archives the change, this delta is applied to `.do-it/specs/<domain>/spec.md` and the change folder is moved to `.do-it/changes/archive/`.

## What does NOT go in a change folder

- ❌ Code (lives in the repo's regular source tree)
- ❌ Tests (lives next to the code)
- ❌ Long-form discussion / chat (lives in `.do-it/progress.md` if it survives the iteration, or git commit messages)
- ❌ Personal notes (the change folder is reviewed; keep it crisp)

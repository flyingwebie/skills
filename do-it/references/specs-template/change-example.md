# Change Folder Template

Canonical structure for `.do-it/changes/<YYYY-MM-DD-change-id>/`. `/do-it:build` creates it on a change's first iteration and updates it each iteration after.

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

Only when the implementation approach itself needs review: cross-team work, public API/contract changes, migrations, security-relevant code.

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

Each task is a vertical slice: one failing test (software) or one acceptance criterion (generic), and **one commit**.

- [ ] T1 ui-types      {imperative — "Add X to Y"}. Acceptance: {one testable line}.
- [ ] T2 ui-fixtures   fixtures.ts with 12 sample games
- [ ] T3 ui-component  <BoardGameList>
- [ ] T4 ui-component  <BoardGameCard>   <!-- par -->

## Notes for the loop
{≤5 lines: discovered constraints, gotchas, state the next iteration needs.}
```

`<!-- par -->` marks a task the loop MAY build in parallel with the unchecked task above it. Declared by whoever wrote the task list, never inferred — see `${CLAUDE_PLUGIN_ROOT}/references/parallel-loop.md`.

`## Notes for the loop` is scratch space, with a cap of **5 lines**. Anything durable goes to `AGENTS.md` instead · a convention · a repo fact · a decision that outlives this change. Its admission threshold applies (`${CLAUDE_PLUGIN_ROOT}/skills/retrospect/references/agents-md-template.md`).

As each task completes, `/do-it:build` checks the box and appends an outcome fragment of **≤6 words**. Fragments only, no sentences:

```markdown
- [x] T4 ui-component — 3f, a1b2c3d, 12 tests
```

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

`/do-it:review` returns PASS. Then `/do-it:build` (or the loop) archives the change. It merges this delta into `.do-it/specs/<domain>/spec.md`, and it moves the change folder to `.do-it/changes/archive/`.

## What does NOT go in a change folder

- ❌ Code (lives in the repo's regular source tree)
- ❌ Tests (lives next to the code)
- ❌ Long-form discussion / chat (lives in `.do-it/progress.md` if it survives the iteration, or git commit messages)
- ❌ Personal notes (the change folder is reviewed; keep it crisp)

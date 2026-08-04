# Layer Ordering — the UI-first gate

How a feature becomes a sequence of tasks, and why each task carries a layer tag.

Per-layer build recipes: `references/layer-recipes.md`. Gate procedure: `references/ui-verification.md`.

## The layer tags

| Tag | What gets built | Side |
| --- | --- | --- |
| `ui-shell` | Runnable app + `/__preview` gallery route. Once per project, before everything. | pre-UI |
| `ui-types` | Entity contract + hook signature | UI |
| `ui-fixtures` | Hardcoded sample data conforming to the contract | UI |
| `ui-component` | A real component consuming the hook | UI |
| `ui-wire` | Routing, navigation, layout glue (still on fixtures) | UI |
| `data-schema` | Migration, schema definitions | backend |
| `wire-api` | Endpoint, query function, server route | backend |
| `wire-swap` | Flip the hook from fixtures to the real api | backend |
| `logic` | Business logic that is neither UI nor data | backend |

## The gate

```
[ ] T1 ui-types       Define BoardGame, getBoardGames signature
[ ] T2 ui-fixtures    fixtures.ts with 12 sample games
[ ] T3 ui-component   <BoardGameList>
[ ] T4 ui-component   <BoardGameCard>
[ ] T5 ui-wire        Add /games route
─── UI-first review gate ───
[ ] T6 data-schema    board_games table migration
[ ] T7 wire-api       GET /api/board-games endpoint
[ ] T8 wire-swap      hook fixtures → api
```

**Rule:** while `frontend_first: true` and any `ui-*` task in this change is unchecked, no `data-*` / `wire-*` / `logic` task may start. The only way past is passing the gate.

Passing writes a marker below the gate line, which unlocks the remaining tags:

```markdown
─── UI-first review gate ───
<!-- gate-passed: 2026-05-28 -->
```

Only the gate procedure or a `/do-it:review` PASS writes it.

**Scope** — `_meta.json.gate_strictness` (default `per-feature`):

| Setting | "gate passed" must be true of |
| --- | --- |
| `strict` | **Every** change's UI tasks, before *any* backend task starts anywhere. Also forbids cross-change parallel bands. |
| `per-feature` | The task's own change. Different changes may sit at different stages. |
| `soft` | As `per-feature`, except a backend task may start early when the change's `proposal.md` declares a `depends_on` naming it as a prerequisite for another change. Record the reason. |

## Parallel eligibility — the `<!-- par -->` marker

Sibling tasks at the same layer are *sometimes* independent, and guessing wrong corrupts a build. The example above proves why: T3 and T4 look like siblings, but `<BoardGameList>` renders `<BoardGameCard>`.

So independence is **declared, never inferred**. When bootstrap authors a task knowing it has no dependency on the preceding unchecked task, it marks it:

```markdown
[ ] T3 ui-component  <BoardGameList>
[ ] T4 ui-component  <BoardGameCard>   <!-- par -->
```

A band is a maximal run of consecutive unchecked tasks where every task after the first carries the marker. No marker → serial. Full rules: `references/parallel-loop.md`.

## Why per-feature, not project-wide

Strict project-wide ordering ("no backend until ALL UI is approved") was rejected:

1. Slow visual feedback — every screen designed before any working app.
2. Worse for unknowns — some features only become clear once earlier ones ship.
3. The autonomous loop would build all UI then sit waiting for one big review.

Per-feature means F1 ships end-to-end, the designer sees a finished slice, and later features benefit from real lessons.

## How the build-loop picks work

```
1. Read _meta.json (frontend_first, platforms, gate_strictness, subagent_concurrency)
2. No runnable app? → the F0-shell change first (references/first-paint.md)
3. Earliest open change → tasks.md → first unchecked task, plus any <!-- par --> run
4. ui-*                         → build it
   data-*/wire-*/logic, gate uncrossed → run the gate now; green → marker, continue
   data-*/wire-*/logic, gate crossed   → build it
5. Verify the mechanical gates, check the box, screenshot if it was a UI task
6. Last task checked → feature review (2 subagents, parallel) → PASS → archive,
   wiki pass + retrospective, bootstrap the next feature
```

## Declaring layers in the PRD

PRD §7 tags each **feature** with a layer mix hint:

```markdown
### F2: Board game listing
- **Priority**: Must Have
- **Layers**: ui-types, ui-fixtures, ui-component×2, ui-wire, data-schema, wire-api, wire-swap
- **Acceptance**: browse by category · filter by condition · open a game's detail
```

Bootstrap reads the hint and produces `tasks.md`, one task per layer item. No hint → the build-loop computes a default from the feature description.

**F1 is special:** the thinnest slice that renders one screen from fixture data — ideally no backend layers at all. Auth, onboarding and settings belong in F2+.

## Anti-patterns

- ❌ Tagging every task `ui-component`. The tag is the contract.
- ❌ Hand-adding `<!-- gate-passed -->` without passing the gate.
- ❌ Adding `<!-- par -->` to tasks you did not author, or to guess independence.
- ❌ Mixing `ui-*` and `data-*` in arbitrary order — the order encodes the gate position.
- ❌ Putting `wire-swap` before `wire-api`. There is nothing to swap to yet.

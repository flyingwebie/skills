# Layer Ordering — the UI-first gate

How Do-it's build-loop turns a feature into a sequence of tasks, and why each task has a layer tag.

## The layer tags

Every task in a `tasks.md` is tagged with one of:

| Tag             | What gets built                                         | Gate side |
| --------------- | ------------------------------------------------------- | --------- |
| `ui-types`      | TypeScript types + hook signatures for this feature      | UI side   |
| `ui-fixtures`   | Hardcoded sample data conforming to the types            | UI side   |
| `ui-component`  | A React/RN/SwiftUI/Compose component using the hook      | UI side   |
| `ui-wire`       | Routing, navigation, layout glue (still uses fixtures)   | UI side   |
| `data-schema`   | DB migration, schema definitions                         | Backend side |
| `wire-api`      | API endpoint, query function, server route               | Backend side |
| `wire-swap`     | Flip the hook from fixtures to the real api              | Backend side |
| `logic`         | Business logic that's neither UI nor data layer          | Backend side |

## The gate

Between the UI side and the Backend side, there's a **UI-first gate** per feature.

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

**Build-loop rule:** while `frontend_first: true` in `_meta.json` AND any `ui-*` task in this change is unchecked, the loop refuses to start any `data-*`, `wire-*`, or `logic` task. There is no way past it except by passing the gate.

**Passing the gate (v0.10)** is mechanical + visual, not a review dispatch — see `ui-verification.md`. The loop runs it itself: a self-check (build, tests, types, lint, credential scan, adapter boundary all green) followed by **driving the real UI** with the `ui_verify` driver — argent for mobile, Playwright MCP for web. Green → the marker is written and the loop continues into the backend tasks in the same turn. `review_mode: manual` pauses for a human to look first, and `/do-it:review` on a PASS can also write the marker when someone runs it at a gate by hand.

Once crossed, `tasks.md` gets an HTML comment marking it:

```markdown
[ ] T5 ui-wire        Add /games route
─── UI-first review gate ───
<!-- gate-passed: 2026-05-28 -->
[ ] T6 data-schema    ...
```

The build-loop checks for this comment. If present, all task types are unlocked.

## Why ordering is per-feature, not project-wide

Strict project-wide ("no backend code until ALL UI is approved") was a tempting earlier idea. We rejected it because:

1. **Slow visual feedback for the user.** You'd have to design every screen before seeing any working app.
2. **Worse for unknowns.** Some features only become clear once you've shipped earlier ones.
3. **Can't run autonomous loops productively.** The loop would build all UI then sit waiting for one big review.

Per-feature gating is better because:

- After feature 1 ships end-to-end (UI + backend + wire), the designer has seen a finished slice.
- Subsequent features benefit from real lessons.
- The autonomous Ralph loop can run F1's UI, pass the F1 gate on real UI evidence, finish F1's backend, review the whole feature once, archive it, and start F2 — continuously, with no human checkpoint unless something actually fails or `review_mode: manual` is set.

## How the build-loop picks a task

```
1. Read .do-it/specs/_meta.json (need: frontend_first, platforms)
2. Find the earliest open change in .do-it/changes/ (excluding archive/)
3. If no open change exists: bootstrap from PRD §7 (create one folder per Must Have feature)
4. Read the change's tasks.md
5. If a task ID was passed as argument, use it (subject to gate rule)
6. Otherwise: find the first unchecked task in order
   a. If it's ui-*: build it
   b. If it's data-*/wire-*/logic AND the gate isn't crossed: run the gate now
      (self-check + ui_verify driver). Green → write the marker, continue. Red → iterate-fix, retry once, then PAUSE.
   c. If it's data-*/wire-*/logic AND the gate IS crossed: build it
7. After building: verify the mechanical gates, check the task box, continue.
8. When the last task is checked: feature review (2 subagents, parallel) → on PASS,
   archive + wiki pass + retrospective.
```

## How to declare layer tags in the PRD

PRD §7 doesn't pre-tag every task — it pre-tags every **feature** with a layer mix hint:

```markdown
### F2: Board game listing
- **Priority**: Must Have
- **Layers**: ui-types, ui-fixtures, ui-component×2, ui-wire, data-schema, wire-api, wire-swap
- **What**: Browse all games available for swap
- **Acceptance**:
  - Browse by category
  - Filter by condition
  - Click a game to see details
- **Notes**: covers the index + card + filter UI
```

When `/do-it:build` bootstraps the change folder for F2, it reads the Layers hint and produces `tasks.md` with one task per layer item (numbering and titling them as it goes).

If the PRD §7 lists no Layers hint, `/do-it:design` and the build-loop compute a reasonable default from the feature description.

## How autonomous mode (Ralph) handles gates

The Ralph loop respects gates cleanly, and since v0.10 it **runs them itself**:

- Next task is `ui-*` → build it, loop continues.
- Next task is past an uncrossed gate → run the gate in this turn: self-check, then drive the real UI per `ui_verify`. Green → write the marker, keep going into the backend tasks. Red → `iterate-fix` on the responsible `ui-*` task, re-verify once, then PAUSE.
- `review_mode: manual` → PAUSE at the gate even when everything is green, so a human sees the screens. Resume with `/do-it:ralph`.

This means: **a single autonomous run can ship feature 1 from UI through archive without stopping** — gate passed on real evidence, backend built, one feature review, archive, then straight into F2. It stops when something fails, when a checkpoint fires, or when you asked it to (`manual`).

## Anti-patterns

- ❌ Tagging every task `ui-component`. The layer tag has meaning — use the right one.
- ❌ Editing `tasks.md` to remove a layer tag because it's "in the way". The tag is the contract.
- ❌ Manually adding `<!-- gate-passed -->` without passing the gate. Defeats the safety property.
- ❌ Passing the gate on a green self-check when the UI was never actually looked at *and* a driver was available. The self-check proves it compiles; only the driver proves it renders.
- ❌ Mixing `ui-*` and `data-*` tasks in arbitrary order within `tasks.md`. The order encodes the gate position.
- ❌ Putting `wire-swap` before `wire-api`. There's nothing to swap to yet.

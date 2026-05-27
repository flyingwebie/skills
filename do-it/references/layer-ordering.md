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

**Build-loop rule:** while `frontend_first: true` in `_meta.json` AND any `ui-*` task in this change is unchecked, the loop refuses to start any `data-*`, `wire-*`, or `logic` task. The gate is invisible — there's no way around it without running `/do-it:review` and getting PASS.

After PASS, the gate is "crossed". `tasks.md` gets an HTML comment marking it:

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
- The autonomous Ralph loop can run F1 fully (stopping at the F1 gate for review), get PASS, finish F1, then start F2 — all in one continuous run with one human checkpoint per feature.

## How the build-loop picks a task

```
1. Read .do-it/specs/_meta.json (need: frontend_first, platforms)
2. Find the earliest open change in .do-it/changes/ (excluding archive/)
3. If no open change exists: bootstrap from PRD §7 (create one folder per Must Have feature)
4. Read the change's tasks.md
5. If a task ID was passed as argument, use it (subject to gate rule)
6. Otherwise: find the first unchecked task in order
   a. If it's ui-*: build it
   b. If it's data-*/wire-*/logic AND the gate isn't crossed: STOP, ask for /do-it:review
   c. If it's data-*/wire-*/logic AND the gate IS crossed: build it
7. After building: check task. If all tasks checked → archive change.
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

The Ralph loop respects gates cleanly:

- If the next task is `ui-*`: build it, loop continues.
- If the next task is past a gate that hasn't been crossed: emit a non-stop-token message asking the user to run `/do-it:review`, then exit. The loop runner doesn't retry — exiting at a gate is the correct behavior.

After the user runs `/do-it:review` and gets PASS, they relaunch the loop. It picks up where it left off.

This means: **a single autonomous run can ship feature 1 from UI through archive, stopping only at the F1 review gate.** When you come back, click PASS, and relaunch, it ships the backend half of F1 and starts F2 — stopping again at the F2 gate. Etc.

## Anti-patterns

- ❌ Tagging every task `ui-component`. The layer tag has meaning — use the right one.
- ❌ Editing `tasks.md` to remove a layer tag because it's "in the way". The tag is the contract.
- ❌ Manually adding `<!-- gate-passed -->` without running `/do-it:review`. Defeats the safety property.
- ❌ Mixing `ui-*` and `data-*` tasks in arbitrary order within `tasks.md`. The order encodes the gate position.
- ❌ Putting `wire-swap` before `wire-api`. There's nothing to swap to yet.

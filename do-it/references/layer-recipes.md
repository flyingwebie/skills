# Layer recipes — what each task layer builds

The per-layer build procedure. Read by the **build subagent**; the loop thread does not need it.

Layer tags and the UI-first gate: `references/layer-ordering.md`. Preview + scaffold: `references/first-paint.md`.

## Iron Law (software projects)

```
NO PRODUCTION CODE WITHOUT A FAILING TEST FIRST
```

Code written before its test gets **deleted** — not kept as reference, not adapted, not commented out. Delete it, write the test, write the code again.

## The recipes

| Layer | Build | Iron-Law test |
| --- | --- | --- |
| `ui-shell` | Scaffold or check the runnable app frame and the `/__preview` gallery. Follow `first-paint.md`. A brownfield repo reuses its existing shell. | Smoke: app boots, shell and gallery render |
| `ui-foundation` | Consume `.do-it/design/foundation.json`. Wire the tokens and the theme. Reuse or build one coherent set of shared primitives that F1 needs · layout · action · form · navigation · feedback. Register each variant and state in the gallery. It needs no domain hook. | Render, interaction and accessibility tests for the declared states |
| `ui-types` | This entity's contract at `<mock_data_dir>/contracts/<entity>.ts` + one export line in `contracts/index.ts`. Entity type, hook result type, hook signature type. | Type-level test, or the typecheck itself |
| `ui-fixtures` | `<mock_data_dir>/fixtures.ts` — 10-20 realistic items. Export a hook conforming to the contract. | Fixture satisfies the contract |
| `ui-component` | The real, shipping component, consuming the hook from `hooks_dir`. Append it to the `/__preview` gallery. | Renders fixture data |
| `ui-wire` | Routing / navigation / layout glue. Still on fixtures. | Route renders |
| `data-schema` | Migration + schema definitions. | Schema shape |
| `wire-api` | Endpoint / query function / server route. **Never mock the database here.** | Response shape |
| `wire-swap` | Point `hooks/useX.ts` at `data/api.ts`. **Move** `fixtures.ts` to `src/test/fixtures/` — never delete it. | E2E: screen hits the real endpoint |
| `logic` | Business logic that is neither UI nor data. | Behavior |

Fixture hook shape:

```typescript
export const useBoardGames: UseBoardGames = () => ({
  games: SAMPLE_GAMES,
  isLoading: false,
  error: null,
});
```

## Rules that bind every layer

- Domain components import from `hooks_dir`, never `mock_data_dir`; foundation primitives stay data-agnostic.
- `ui-foundation` uses tokens — no competing hardcoded design system — and reuses brownfield primitives before adding gaps.
- One commit per task, message per `commit_convention`.
- `ui-types` touches only **its own** entity file plus one barrel line — never another feature's contract.
- After `ui-foundation`, `ui-component` or `ui-wire`: screenshot from the **already-warm** preview and report the path. Never boot a preview yourself; if none is live, report `screenshot: -`.

## Generic (non-software) projects

No Iron Law, no layers. Instead:

```
NO ARTIFACT SECTION WITHOUT EXPLICIT ACCEPTANCE CRITERIA FIRST
```

Restate the task's acceptance criteria at the top of your work. Build the section. Walk each criterion explicitly before checking the task. If a criterion cannot be satisfied, stop and report — do not guess.

# Model tiers — which node runs on which model

Not every node needs the best model. A graph makes that visible in a way a single agent never does: some nodes are bounded and mechanical, some carry the judgment. The rule this file follows is narrower than "tier everything" — **shipped defaults may only move cost down, and only where a script catches the failure.**

Three agent definitions, shipped in `agents/`. They are deliberately thin: build discipline lives in `references/briefs/build-task.md` and `references/layer-recipes.md`, and a second copy of it here would rot.

| Agent type | Model | Role |
| --- | --- | --- |
| `do-it:builder` | `inherit` | The default. Session model, today's behaviour, today's bill. |
| `do-it:builder-cheap` | `haiku` | Layers whose correctness is proved by a command, not by reading. |
| `do-it:builder-deep` | `opus` | **Opt-in only.** Never a shipped default. |

Plugin agents are namespaced `<plugin>:<agent>`. If a host resolves the bare name instead, `builder` / `builder-cheap` / `builder-deep` are the same three definitions — and if it resolves neither, dispatch with no `subagent_type` at all. An unresolvable tier must degrade to the session default, never fail the task.

## Default assignment

| Layer tag | Agent type |
| --- | --- |
| `ui-types` | `do-it:builder-cheap` |
| `ui-fixtures` | `do-it:builder-cheap` |
| everything else | `do-it:builder` |

Two layers, and both for the same reason: they are verified **mechanically**. `ui-types` is checked by the typecheck itself and `ui-fixtures` by "fixture satisfies the contract" (`references/layer-recipes.md`), and since v0.13 `scripts/verify-report.sh` also asserts the commit contains a test file. A cheap tier is the one most likely to rationalize its way past the Iron Law — which is exactly why it is admitted only where a script, not a reader, would catch it.

`data-schema`, `wire-api`, `wire-swap`, `ui-component`, `ui-wire`, `ui-shell`, `ui-foundation` and `logic` stay on `inherit`. A plugin update must not silently change what a user's migrations cost or how carefully their API layer is written.

## Overriding

`_meta.json.model_tiers` overrides per layer:

```json
"model_tiers": {
  "ui-component": { "model": "inherit" },
  "data-schema":  { "model": "opus", "effort": "high" }
}
```

Resolution order for a task: `model_tiers[<layer>]` → the default table above → `do-it-builder`. It is a **table lookup**. Never spawn an agent to decide a tier, and never let the dispatcher reason about which model "feels right" for a task.

`model_tiers: {}` — the shipped default — means *leave everything alone*.

## Three things this file will not let you assume

**`effort` has no Task-path equivalent.** An agent definition's frontmatter carries `model:`; there is no `effort:` key. Effort is an `agent()` option that exists only on the Workflow path. So no default tier here is justified by effort, and any tier whose entire value came from effort is either expressed as a model choice or dropped.

**A pinned model is a preference, not a guarantee.** The harness may ignore it. A user on a single-model plan must still be able to run the whole loop, so an unavailable tier falls back to the session model — it never fails a task.

**`model_tiers` and `review_cadence` are not two halves of a speed knob.** Turning the builders down and the review off at the same time is how a project ends up with neither care nor checking. Tune one, keep the other.

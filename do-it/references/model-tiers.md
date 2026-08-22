# Model tiers — which node runs on which model

Not every node needs the best model. A graph shows that in a way a single agent never does. Some nodes are bounded and mechanical. Some carry the judgment. This file follows a narrower rule than "tier everything" · **a shipped default may only move cost down** · **only where a script catches the failure.**

Three agent definitions, shipped in `agents/`. They are deliberately thin: build discipline lives in `references/briefs/build-task.md` and `references/layer-recipes.md`, and a second copy of it here would rot.

| Agent type | Model | Role |
| --- | --- | --- |
| `do-it:builder` | `inherit` | The default. Session model, today's behaviour, today's bill. |
| `do-it:builder-cheap` | `haiku` | Layers whose correctness is proved by a command, not by reading. |
| `do-it:builder-deep` | `opus` | **Opt-in only.** Never a shipped default. |

A plugin agent carries the namespace `<plugin>:<agent>`. When a host resolves the bare name instead, `builder`, `builder-cheap`, and `builder-deep` are the same three definitions. When it resolves neither form, dispatch with no `subagent_type`. A tier nothing can resolve must degrade to the session default. It must never fail the task.

## Default assignment

| Layer tag | Agent type |
| --- | --- |
| `ui-types` | `do-it:builder-cheap` |
| `ui-fixtures` | `do-it:builder-cheap` |
| everything else | `do-it:builder` |

Two layers, and both for the same reason: a script checks them **mechanically**. The typecheck itself checks `ui-types`. "The fixture satisfies the contract" checks `ui-fixtures` (`references/layer-recipes.md`). Since v0.13 `scripts/verify-report.sh` also asserts that the commit holds a test file. A cheap tier is the one most likely to rationalize its way past the Iron Law. That is exactly why we admit it only where a script, and not a reader, catches the failure.

These layers stay on `inherit` · `data-schema` · `wire-api` · `wire-swap` · `ui-component` · `ui-wire` · `ui-shell` · `ui-foundation` · `logic`. A plugin update must never quietly change what a user's migration costs, or how carefully a model writes their API layer.

## Overriding

`_meta.json.model_tiers` overrides per layer:

```json
"model_tiers": {
  "ui-component": { "model": "inherit" },
  "data-schema":  { "model": "opus", "effort": "high" }
}
```

The resolution order for a task · `model_tiers[<layer>]` · the default table above · `do-it-builder`. It is a **table lookup**. Never spawn an agent to decide a tier. Never let the dispatcher reason about which model "feels right".

`model_tiers: {}` — the shipped default — means *leave everything alone*.

## Three things this file will not let you assume

**`effort` has no Task-path equivalent.** An agent definition's frontmatter carries `model:`, and there is no `effort:` key. Effort is an `agent()` option, and it exists on the Workflow path only. No default tier here rests on effort. A tier whose whole value came from effort becomes a model choice, or it goes.

**A pinned model is a preference, not a guarantee.** The harness may ignore it. A user on a single-model plan must still run the whole loop. An unavailable tier falls back to the session model. It never fails a task.

**`model_tiers` and `review_cadence` are not two halves of a speed knob.** To turn the builders down and the review off together leaves a project with neither care nor checking. Tune one. Keep the other.

# Grill finding record

The line format every grill lens emits. The refuter and the command thread read the same line.

```
- [{lens}] {locator} · {claim} · bites: {why it matters, one line} · {blocker|major|minor} · ask: {the question to put to the human}
```

## The three lenses — a closed enum

`clarity` · `coverage` · `shape`

`skills/grill/SKILL.md` § Step 2 defines them. Each lens carries two of the six original attacks:

| Lens | It carries | It hunts |
| --- | --- | --- |
| `clarity` | ambiguity, contradiction | The text does not say one thing. |
| `coverage` | edge cases, acceptance sharpness | The text does not say enough to test. |
| `shape` | scope creep, right-sizing | The work is the wrong size. |

Do not invent a fourth. A grill target is a few thousand words of spec. More lenses over the same text inflate
the cost, not the coverage.

A finding still names one attack in its `claim`. The lens groups the attacks; it does not blur them.

## Fields

| Field | Rule |
| --- | --- |
| `lens` | one of the three above |
| `locator` | where in the artifact — `§4.2`, a heading, or a line number. Nobody can refute or answer a finding with no locator, so a finding with no locator is not a finding. |
| `claim` | what is wrong, stated flatly. Not "it might be worth clarifying". |
| `bites:` | what goes wrong downstream when it ships unresolved. A finding that names no consequence is a preference. |
| severity | `blocker` (nobody can write a task against this) · `major` (someone writes the task wrong) · `minor` (someone writes the task vaguely) |
| `ask:` | the exact question for the human, sharp enough to answer in one sentence. This reaches `AskUserQuestion`. |

There is deliberately **no** `invalidates` field. A lens runs alone. It has not seen the other lenses' findings,
and it cannot name them. No lens could fill the field, and a sort built on it would order nothing.

## What you never shorten

`ask:` reaches a human cold. Write a security question, a privacy question, or a destructive-action question in
plain sentences. Give it whatever length it needs (`references/voice.md` § Never compress).

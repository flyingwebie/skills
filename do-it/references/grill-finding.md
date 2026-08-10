# Grill finding record

The line format every grill lens emits, and the refuter and the command thread read.

```
- [{lens}] {locator} · {claim} · bites: {why it matters, one line} · {blocker|major|minor} · ask: {the question to put to the human}
```

## The six lenses — a closed enum

`ambiguity` · `contradiction` · `edge-cases` · `scope-creep` · `right-sizing` · `acceptance-sharpness`

Exactly the six attacks in `skills/grill/SKILL.md`. Do not invent a seventh. A grill target is a few thousand words of spec; more lenses over the same text is coverage inflation, not coverage.

## Fields

| Field | Rule |
| --- | --- |
| `lens` | one of the six above |
| `locator` | where in the artifact — `§4.2`, a heading, or a line number. A finding with no locator cannot be refuted or answered, so it is not a finding. |
| `claim` | what is wrong, stated flatly. Not "it might be worth clarifying". |
| `bites:` | what actually goes wrong downstream if it ships unresolved. A finding that cannot name a consequence is a preference. |
| severity | `blocker` (a task cannot be written against this) · `major` (a task will be written wrong) · `minor` (a task will be written vaguely) |
| `ask:` | the exact question for the human, already sharp enough to answer in one sentence. This is what reaches `AskUserQuestion`. |

There is deliberately **no** `invalidates` field. A lens running in isolation has not seen the other lenses' findings and cannot name them; the field would be unproducible by construction, and a sort built on it would silently order nothing.

## What is never compressed

`ask:` reaches a human cold. Security, privacy, and destructive-action questions are written in plain English at whatever length they need (`references/voice.md` § Never compress).

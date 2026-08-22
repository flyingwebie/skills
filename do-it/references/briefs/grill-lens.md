# Subagent brief — one grill lens

> `grill` Step 2 dispatches this on `--deep`, on a named focus, or on a Change or Design target. Three of these
> go out in ONE message, one for each lens. Fill every `{slot}`, including `{PLUGIN_ROOT}`.

Attack the artifact from one lens. You are one of three. The other two run right now on the other two lenses.
Do not cover for them — a finding outside your lens is noise, and the refuter pays for it.

**Lens:** `{lens}`
**Target:** `{target-path}` ({PRD | Change | Design})
**Also read:** {supporting paths — specs, _meta.json, codebase map}
**Record format:** `{PLUGIN_ROOT}/references/grill-finding.md`

## Your lens

{the one row for this lens from the attack table, exactly, with its per-target column}

Your lens carries **two attacks**. Run both before you return. The merge from six lenses to three saves agents,
not coverage. A lens that files under one half and forgets the other half breaks that trade.

## READ-ONLY

**You write nothing.** Not the artifact, not `.do-it/**`, and not a scratch file. No edit, no commit, no
dispatch. The command thread is the only writer. It is the one thing between three concurrent agents and a
corrupt spec.

## How to attack

To agree here is to fail. "This section looks comprehensive" is not a finding, and neither is a suggestion.
State flatly what is wrong, and state what breaks downstream because of it:

> "§4 says OAuth; `_meta.json` lists no auth provider. Which one wins?"

not

> "It might be worth clarifying the authentication approach if that's okay."

Every finding needs a locator, a consequence, and a question sharp enough to answer in one sentence. When you
cannot write the question, you have not found the problem yet.

Read the **whole** artifact before you file anything. The most common wasted finding is one whose answer sits
three sections further down.

## Return ONLY this block

```
lens: {lens}
findings:
- [{lens}] {locator} · {claim} · bites: {one line} · {blocker|major|minor} · ask: {question}
```

Write `findings: none` when the artifact survives your lens. That is a real result. Report it. Do not invent
something to justify the dispatch.

Nothing above the block, and nothing below it (`{PLUGIN_ROOT}/references/voice.md`).

---
name: grill
description: >
  Adversarially challenge a spec-layer artifact — PRD, change proposal, or
  design system — before code exists. Hunts gaps, contradictions, ambiguity,
  scope creep. Triggered by /do-it:grill or "challenge the PRD", "poke holes".
version: 0.5.0
---

# Grill — adversarial spec review

It catches a gap while the fix is still cheap. It works at the spec layer only. It never writes code.

House voice: `${CLAUDE_PLUGIN_ROOT}/references/voice.md`.

## <HARD-GATE>

Do not skip to other work. Do not summarize the artifact. Do not say "looks good" before you run the attacks.
To agree here is to fail.

## Fast path — the pre-pixel grill

The **first** grill on a PRD runs **two attacks only**, and it scopes them to **F1** alone:

- right-sizing (the `shape` lens)
- acceptance sharpness (the `coverage` lens)

F1 is all that stands between the user and a running screen. A grill of F7 spends blocking round-trips on a spec
that changes as soon as pixels exist. The other four attacks, and the features F2 and later, wait for
`/do-it:grill --deep`, after F1 archives.

All three lenses run at once in four cases · a Change target · a Design target · `--deep` · a named focus area.

## Step 1 — Read, in full

| Target | Read | Update |
|---|---|---|
| **PRD** | `.do-it/specs/prd.md`, `_meta.json`; also `progress.md` and `.do-it/codebase/` when they exist | prd.md, §10 Open Questions |
| **Change** | `.do-it/changes/<id>/{proposal,design,tasks}.md`, `.do-it/specs/`, `docs/index.md` | those three |
| **Design** | `.do-it/design/{personas.md,tokens.json,components.md,audit.md}`, the PRD | system.md, tokens.json, audit.md |

## Step 2 — Attacks

Three lenses carry six attacks. Each lens runs both of its attacks.

| Lens | Attacks | It hunts |
| --- | --- | --- |
| `clarity` | ambiguity, contradiction | The text does not say one thing. |
| `coverage` | edge cases, acceptance sharpness | The text does not say enough to test. |
| `shape` | scope creep, right-sizing | The work is the wrong size. |

**Serial, or fanned out?**

| Path | How |
| --- | --- |
| The first grill on a PRD (the fast path above) | **One context, no subagent.** Two attacks, on F1. |
| `--deep`, a named focus area, or a Change or Design target | **Fan out.** Three lenses in one message, then one refuter. |

The fast path stays serial on purpose. It rations **your attention**, not tokens. Six attacks over a whole PRD
produce more questions to answer. That is the cost the fast path exists to avoid before the first pixel.

### Fanning out

1. Dispatch three `Task` calls **in ONE message**, one for each lens, with
   `${CLAUDE_PLUGIN_ROOT}/references/briefs/grill-lens.md` and every slot filled. The lenses are `clarity`,
   `coverage`, and `shape`, and nothing else.
2. Await all three. Flatten their findings with plain code, and no agent.
3. **Then** dispatch one refuter. It needs the findings, so it cannot ride in the same message. Give it every
   finding and the artifact. For each finding it must either **quote the text that already answers it** → `DROP`,
   or state that no such text exists → `KEEP`. The quote is mandatory. Without one the answer is `KEEP`.

   One false positive dominates a spec grill: a finding whose answer sits in a section that lens did not read.
   Only a required quote kills it.
4. **Only a kept finding reaches `AskUserQuestion`.** That is what protects the interrupt budget.

Every subagent here is read-only. **The command thread is the only writer of the target artifact.**

### `clarity` — ambiguity and contradiction

**Ambiguity.** Hunt a word with no measurable target: fast, modern, intuitive, scalable, real-time. Turn each one
into a number, plus how we know we hit it. "Fast" becomes "load under 1.5s on 4G".

**Contradiction.** Cross-reference the sections. The user picks which side wins.

Per target:

- **PRD** · §4 stack against a §3 feature · §6 MVP against a §2.2 Could Have · the §7 dependency order · an
  acceptance criterion against a Won't Have.
- **Change** · proposal.md against tasks.md · design.md against a criterion · the delta against an unknown domain.
- **Design** · a persona clash · an undeclared token · a contrast FAIL · "minimalist" or "bold" with no token and
  no rejected alternative.

### `coverage` — edge cases and acceptance sharpness

**Edge cases.** For each capability, hunt these · empty input · huge input · malformed input · an auth failure ·
a network failure · a partial save · the loading state · the error state · the empty state · a migration of
existing data.

**Acceptance sharpness.** Each criterion becomes `/do-it:review`'s checklist, word for word. "Works correctly",
"has tests", and "looks good" are not criteria. Rewrite anything that is not clearly pass or fail.

Per target:

- **Software** · a race · idempotency · pagination at scale · observability.
- **Generic** · citations · brand assets · the source language.
- **Design** · minimum against maximum content · RTL · dark mode · "feels modern" becomes "3 or more of the 2026
  trend list: variable fonts, soft shadows, micro-animations".

### `shape` — scope creep and right-sizing

**Scope creep.** Move everything you surface to an explicit Out of Scope section.

**Right-sizing.** A PRD §7.1 story, or a Change `tasks.md` item, is one vertical slice, one context window, and
one commit. Too big: split it. Too small: fold it in. "X and Y": make two. Ask three questions of each item. Can
someone write the failing test in 5 minutes? Does it deliver value alone? Are its dependencies explicit?

Per target:

- **PRD** · which Must Haves survive as Should Haves · the smallest thing that proves the hypothesis.
- **Change** · scope beyond the ask · a task that is really its own change.
- **Design** · an unused token · a persona that `personas.md` does not hold.

### How to ask

Ask adversarially, with no hedging. Write "proposal says OAuth, `_meta.json` lists no auth provider; which one
wins?" Do not write "small clarification if that's okay". The user asked for pushback.

Batch with `AskUserQuestion`: up to 4 per call, and ideally one call for the whole run. Never batch across a
dependency. When answer A rewrites question B, ask A first.

## Step 3 — Update the artifact in place

**The command thread is the only writer of the target artifact. A lens and a refuter are read-only.**

A resolved answer lands in the target file. The artifact is the source of truth. An unresolved answer ("let me
think") goes to one of three places · a PRD §10 row · `Blocked by:` in proposal.md · `TO-VERIFY` in audit.md.
The loop refuses any task that depends on an unresolved question.

## Step 4 — Sanity check (the fast path checks F1 only)

Another file owns the artifact structure: a PRD uses
`skills/prd-generator/references/prd-template.md`, a Change uses `references/openspec-model.md`, and a Design
uses `skills/design/references/design-rules.md`. The grill checks only these points:

- §1.0 sets `project_type`.
- Every Must Have and every task carries an acceptance criterion.
- §7.1 holds at least one story.
- A full spec has a `design.md`.
- An Open Question blocks a specific story, not the whole project.

**A Design target:** run the gate. Do not read the audit's own conclusion.

```bash
"${CLAUDE_PLUGIN_ROOT}/scripts/design-check.sh" .do-it/design/tokens.json .do-it/design/foundation.json
```

Its findings are grill findings: contrast, spacing, keys, budgets, computed. When `audit.md` claims PASS and this
script exits 1, that gap is the most important finding of the run.

## Step 5 — Report

```
Grill {fast|deep} on {target}.
{N} clarity, {M} coverage, {K} shape. Refuter dropped {D}.
Open Questions: {Q}. Updated: {paths}.
Next: {/do-it:design | /do-it:build | /do-it:ralph}
```

## Anti-patterns

- ❌ Six attacks over a whole PRD before the first pixel exists.
- ❌ Fan-out on the default first-PRD fast path.
- ❌ A lens that runs one of its two attacks. The merge saves agents, not coverage.
- ❌ A lens that writes to the artifact, or to anything at all.
- ❌ A question put to the human that the refuter dropped.
- ❌ A fourth lens. Three, closed (`references/grill-finding.md`).
- ❌ Three lenses split back into six dispatches.
- ❌ One question per message, when `AskUserQuestion` takes four.
- ❌ "The PRD looks comprehensive", with no attack run.
- ❌ A finding recorded anywhere but the artifact.
- ❌ Any touch of the code.

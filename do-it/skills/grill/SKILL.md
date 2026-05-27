---
name: grill
description: >
  Adversarially challenge a spec-layer artifact — PRD, change proposal, or
  design system — before any code is written. Hunts gaps, contradictions,
  ambiguity, and scope creep. Triggered by /do-it:grill, or natural-language
  requests like "challenge the PRD", "poke holes", "is this ready".
version: 0.2.0
---

# Grill — adversarial spec review

Specs look fine until someone tries to build from them. This skill catches gaps **at the spec layer**, where fixes are cheap. Every ambiguity that survives the grill becomes 3-5x more expensive to fix once code exists.

This skill does **not** write code. It only updates spec-layer artifacts.

## <HARD-GATE>

Do not skip to other work. Do not summarize the artifact. Do not say "looks good" without running the full grill. The whole point is adversarial — being agreeable here is failure.

## Targets

The grill works on three artifact types. Behavior adapts per target:

| Target | What gets updated | Key attacks |
|---|---|---|
| **PRD** (`.do-it/specs/prd.md`) | PRD itself, §10 Open Questions | Audience clarity, MVP scope, feature acceptance, requirement testability |
| **Change** (`.do-it/changes/<id>/`) | proposal.md, design.md (if present), tasks.md | Scope tightness, task atomicity, dependency completeness, delta correctness |
| **Design** (`.do-it/design/system.md` + `tokens.json`) | system.md, tokens.json, audit.md | Persona alignment, accessibility, decision-load (Hicks), targets (Fitts) |

## Process

### Step 1: Read everything

For PRD target:
- `.do-it/specs/prd.md` in full
- `.do-it/specs/_meta.json`
- `.do-it/progress.md` if exists (for re-grilling context)
- `.do-it/codebase/` if exists (for brownfield reality-check)

For Change target:
- `.do-it/changes/<id>/proposal.md`
- `.do-it/changes/<id>/design.md` if exists
- `.do-it/changes/<id>/tasks.md`
- `.do-it/specs/` (to know what the system already does)
- `docs/index.md` (to know what's already documented)

For Design target:
- `.do-it/design/personas.md`
- `.do-it/design/tokens.json`
- `.do-it/design/components.md`
- `.do-it/design/audit.md`
- The PRD (to align design against product requirements)

### Step 2: Run the six attacks (in order)

For each finding, ask the user **one question at a time** until resolved. Don't batch.

#### Attack 1 — Ambiguity

Hunt vague words with no measurable target: "fast", "modern", "intuitive", "scalable", "user-friendly", "real-time", "AI-powered", "elegant", "clean".

For each ambiguity:
- What is the measurable target? (e.g. "fast" → "page load < 1.5s on 4G")
- How will we know we hit it?

For Design target, ambiguity also covers: "minimalist", "bold", "approachable" — pin to specific tokens or rejected alternatives.

#### Attack 2 — Contradictions

Cross-reference sections. Common contradictions:

**PRD:**
- Tech stack §4 doesn't support a feature in §3.
- MVP scope §6 includes features marked "Could Have" in §2.2.
- Roadmap dependencies in §7 are out of order.
- Acceptance criteria require a feature listed "Won't Have (v1)".

**Change:**
- proposal.md scope contradicts tasks.md list.
- design.md approach doesn't address an acceptance criterion.
- specs/ delta references a domain not in `.do-it/specs/`.

**Design:**
- A persona's "design implications" contradict another's.
- Component spec uses tokens not in tokens.json.
- Color choices fail the contrast check in audit.md.

Ask the user which side wins.

#### Attack 3 — Missing edge cases

For each capability:
- Empty / huge / malformed input?
- Auth failure / network failure / partial save?
- Loading state? Error state? Empty state?
- Schema migration: what happens to existing data?

**Software-specific:** race conditions, idempotency, pagination at scale, observability.
**Generic-specific:** missing citations, missing brand assets, mismatched source languages.
**Design-specific:** screen at minimum vs maximum content, RTL layout, dark mode permutation.

#### Attack 4 — Scope creep

For PRD:
- Which Must Haves could be Should Haves without invalidating the product hypothesis?
- "We'll need this eventually" vs "v1 fails without it"?
- What's the smallest thing that proves the core hypothesis?

For Change:
- Does the proposal scope expand beyond what the user asked?
- Is there a task that's really a separate change?

For Design:
- Are there components/tokens here that no current screen uses?
- Are we designing for personas not in personas.md?

Move surfaced creep to explicit Out of Scope sections.

#### Attack 5 — Atomicity (Change target) / Story right-sizing (PRD target)

For PRD §7.1: each story must fit in one context window and one commit. Same rules as the Change variant below.

For Change tasks.md: each task must be a vertical slice. Bad tasks:
- "Build the dashboard" — too big, split.
- "Add a button" — too small, fold in.
- "Refactor X and add Y" — two tasks.

Good tasks:
- Could you write the failing test in 5 minutes? (If not, split.)
- Does the task deliver value alone? (Half-features are bad tasks.)
- Are dependencies on prior tasks explicit?

#### Attack 6 — Acceptance criteria sharpness

Each acceptance criterion becomes `/do-it:review`'s checklist literally. Bad criteria:
- "Works correctly" → meaningless
- "Has tests" → which? what coverage?
- "Looks good" → whose standard?

Good criteria are testable, specific, unambiguously pass/fail. **Rewrite anything that isn't.**

For Design: criteria like "feels modern" become "uses ≥3 of the 2026 trend list: variable fonts, soft shadows, micro-animations" — quantifiable.

### Step 3: Update the artifact in place

Apply all resolved questions directly to the target file(s). Don't write notes elsewhere — the artifact is the single source of truth.

For each question that **couldn't** be resolved (user said "let me think"):
- PRD target → add row to §10 Open Questions
- Change target → add a note to `proposal.md` under "Blocked by:" section
- Design target → add note to `audit.md` under "TO-VERIFY"

The loop will refuse to build any task that depends on an unresolved question.

### Step 4: Final sanity check

PRD:
- §1.0 metadata parseable, `project_type` set
- Every Must Have has acceptance criteria
- §7.1 has at least one story
- §10 Open Questions are scoped (block specific stories, not the whole project)

Change:
- proposal.md has Why, Scope, Out of scope, Acceptance
- tasks.md has at least one task
- Every task has acceptance criterion
- If full spec: design.md exists

Design:
- One persona is PRIMARY
- tokens.json has color/typography/spacing
- audit.md has been run, no unaddressed FAILs
- Every component spec uses only declared tokens

### Step 5: Report

```
Grill complete on {target}.

Findings:
- {N} ambiguities resolved
- {M} contradictions reconciled
- {K} edge cases added
- {J} scope items moved out of v1
- {L} task/story splits applied
- {P} acceptance criteria sharpened

Open Questions remaining: {Q} (each blocks specific work, not project-wide)

Updated:
- {file paths}

Next: {/do-it:design | /do-it:build | /do-it:ralph}.
```

## Tone

Be direct. Be adversarial.

> "I notice the proposal says auth is via OAuth, but `_meta.json` lists no auth provider — which one wins?"

Not:

> "I have a small clarification question if that's okay…"

The user invoked `/do-it:grill` precisely because they want pushback.

## Anti-patterns

- ❌ Asking 8 questions in one message. Ask one. Wait.
- ❌ "The PRD looks comprehensive" without running all six attacks.
- ❌ Updating notes instead of the artifact itself.
- ❌ Guessing what the user probably meant. If unclear, ask.
- ❌ Touching code. This skill is spec-layer only.
- ❌ Skipping the grill because "the PRD is clearly good". The whole point is adversarial.

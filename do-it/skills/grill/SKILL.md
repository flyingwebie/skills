---
name: grill
description: >
  Adversarially challenge a spec-layer artifact — PRD, change proposal, or
  design system — before code exists. Hunts gaps, contradictions, ambiguity,
  scope creep. Triggered by /do-it:grill or "challenge the PRD", "poke holes".
version: 0.3.0
---

# Grill — adversarial spec review

Catches gaps where fixes are cheap. Spec-layer only — never writes code.

## <HARD-GATE>

Do not skip to other work. Do not summarize the artifact. Do not say "looks good" without running the attacks. Being agreeable here is failure.

## Fast path — pre-pixel grill

The **first** grill on a PRD runs **attacks 5-6 only**, scoped to **F1** alone. F1 is all that stands between the user and a running screen; grilling F7 spends blocking round-trips on a spec that changes once pixels exist. Attacks 1-4 and features F2+ defer to `/do-it:grill --deep`, after F1 archives.

All six run immediately for a Change or Design target, on `--deep`, or when the user names a focus area.

## Step 1 — Read, in full

| Target | Read | Update |
|---|---|---|
| **PRD** | `.do-it/specs/prd.md`, `_meta.json`; `progress.md` + `.do-it/codebase/` if present | prd.md, §10 Open Questions |
| **Change** | `.do-it/changes/<id>/{proposal,design,tasks}.md`, `.do-it/specs/`, `docs/index.md` | those three |
| **Design** | `.do-it/design/{personas.md,tokens.json,components.md,audit.md}`, the PRD | system.md, tokens.json, audit.md |

## Step 2 — Attacks

| # | Attack | Hunt | Per-target |
|---|---|---|---|
| 1 | Ambiguity | Words with no measurable target: fast, modern, intuitive, scalable, real-time. Each → a number + how we know we hit it ("fast" → "load < 1.5s on 4G"). | Design: minimalist/bold → a token or a rejected alternative. |
| 2 | Contradictions | Cross-reference sections; the user picks which side wins. | PRD: §4 stack vs §3 feature; §6 MVP vs a §2.2 Could Have; §7 dep order; acceptance vs a Won't Have. Change: proposal vs tasks.md; design.md vs a criterion; delta vs unknown domain. Design: persona clash; undeclared token; contrast FAIL. |
| 3 | Edge cases | Per capability: empty/huge/malformed input, auth or network failure, partial save, loading/error/empty states, existing-data migration. | Software: races, idempotency, pagination at scale, observability. Generic: citations, brand assets, source language. Design: min vs max content, RTL, dark mode. |
| 4 | Scope creep | Everything surfaced moves to an explicit Out of Scope section. | PRD: which Must Haves survive as Should Haves; smallest thing proving the hypothesis. Change: scope beyond the ask; a task that is its own change. Design: unused tokens; personas not in personas.md. |
| 5 | Right-sizing | PRD §7.1 stories / Change tasks.md: one vertical slice, one context window, one commit. Too big → split; too small → fold in; "X and Y" → two. Failing test writable in 5 min? Delivers value alone? Deps explicit? | Same both. |
| 6 | Acceptance sharpness | Each criterion becomes `/do-it:review`'s checklist literally. "Works correctly" / "has tests" / "looks good" are not criteria. Rewrite anything not unambiguously pass/fail. | Design: "feels modern" → "≥3 of the 2026 trend list: variable fonts, soft shadows, micro-animations". |

Ask adversarially, no hedging — "proposal says OAuth, `_meta.json` lists no auth provider; which wins?", not "small clarification if that's okay". Pushback is what was asked for.

Batch with `AskUserQuestion`: up to 4 per call, ideally one call for the whole run. Never batch across a dependency — if answer A rewrites question B, ask A first.

## Step 3 — Update the artifact in place

Resolved answers land in the target file; the artifact is the source of truth. Unresolved ("let me think") → PRD: §10 row; Change: `Blocked by:` in proposal.md; Design: `TO-VERIFY` in audit.md. The loop refuses any task depending on an unresolved question.

## Step 4 — Sanity check (fast path: F1 only)

Artifact structure is owned elsewhere: PRD `skills/prd-generator/references/prd-template.md`, Change `references/openspec-model.md`, Design `skills/design/references/design-rules.md`. The grill verifies only — `project_type` set in §1.0; every Must Have and every task carries an acceptance criterion; ≥1 story in §7.1; full spec → design.md exists; audit.md has no unaddressed FAILs; Open Questions block specific stories, not the project.

## Step 5 — Report

```
Grill {fast|deep} on {target}.
{N} ambiguity, {M} contradiction, {K} edge case, {J} scope, {L} split, {P} criteria.
Open Questions: {Q}. Updated: {paths}.
Next: {/do-it:design | /do-it:build | /do-it:ralph}
```

## Anti-patterns

- ❌ Six attacks over a whole PRD before the first pixel exists.
- ❌ One question per message when `AskUserQuestion` takes four.
- ❌ "The PRD looks comprehensive" without running the attacks.
- ❌ Recording findings anywhere but the artifact.
- ❌ Touching code.

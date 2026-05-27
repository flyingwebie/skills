# Persona Reference (Behavioral)

Behavioral personas (Cooper, *About Face*). **NOT demographic.** "25-34 urban professional" tells you nothing about how to design — what users *do* is what matters.

## Output: `.do-it/design/personas.md`

```markdown
# Personas

## 1. {Persona Name} *(PRIMARY)*

> "{One-sentence quote in their voice — captures their attitude}"

**Behavioral pattern**
What they actually do, frequency, context. *(Not who they are.)*

**Goals (3 tiers)**
- **Life goal**: {underlying motivation that brought them here}
- **Experience goal**: {how they want to feel using the product}
- **End goal**: {concrete outcome they want from this session}

**Behaviors**
- {Observed behavior 1}
- {Observed behavior 2}
- {Observed behavior 3}

**Frustrations**
- {What they hate about current alternatives}
- …

**Day-in-the-life scenario**
{Paragraph: a realistic 5-10 minute slice of using this product. What context they're in, what triggered them to use it, what they do step-by-step, how they feel.}

**Design implications**
- {Concrete design decision this persona forces} — e.g. "Mobile-first because they use this on the train."
- {Another} — e.g. "One-thumb operation; no targets in the top-right."
- {Another} — e.g. "Tolerates loading states <2s; bails at 3s+."

---

## 2. {Persona Name} *(SECONDARY)*

(same structure, lower priority)

---

## Anti-personas *(optional)*

> "What we are explicitly NOT designing for."

Helps the team say no to feature creep. E.g., "Power users with custom workflows — they should use the API, not the UI."
```

## Rules

- **2–4 personas total.** More than 4 means you haven't differentiated.
- **Exactly one is PRIMARY.** When primary and secondary conflict, primary wins.
- Each persona must have **at least 3 design implications**. If you can't list them, the persona isn't useful.
- Personas come from the PRD's audience section + any user research the user provided. If neither exists, ask the user before inventing.

## Pull from these signals in the PRD

- §1.3 Target Audience
- §2.1 User Personas (if already drafted)
- §2.2 User Stories (the actions reveal behaviors)
- §3 Features Breakdown (what they're trying to accomplish)

If the PRD has no audience section, **stop and ask the user** before fabricating personas. Made-up personas worse than no personas.

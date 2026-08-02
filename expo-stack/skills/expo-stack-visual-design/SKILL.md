---
name: expo-stack-visual-design
description: The visual-composition half of quality — contrast, hierarchy, alignment, proximity, repetition, balance, white space, unity — and the screenshot-critique loop that makes them usable by an agent. Use when designing or revising the look of a screen, when a layout is technically correct but reads as generic or AI-generated, or when asked to make something look better rather than behave better.
---

# Visual design

`expo-stack-premium-ui` covers how an app **behaves**: press feedback, motion, haptics, keyboard, loading states. This skill covers how it **looks**. They are independent failures — a screen can pass every premium-UI check and still look like a template with content poured into it.

The gap between vibe-coded apps and professional ones is visible at a glance and hard to name. It has a name: these eight principles. They are the vocabulary for the iteration, not a style.

## The eight

Every composition people call harmonious satisfies all of them. Every one that feels off is failing at least one, and naming which is the whole job.

**Contrast** — differences in size, weight, colour or shape make elements distinguishable and create a focal point. Without it everything competes equally and nothing wins. *Failure: three elements all styled as "important".*

**Hierarchy** — the eye moves through content in the order the product wants. Headline before body, primary action distinct from secondary. *Failure: wordmark, tagline, section label and card title all at similar visual weight.*

**Alignment** — shared edges and axes make elements feel deliberate. Strong alignment is invisible; its absence reads as sloppy immediately. *Failure: mixed horizontal padding down a screen.*

**Proximity** — space groups related things and separates unrelated ones. It replaces borders and boxes. *Failure: label crammed against the field above it rather than the one it belongs to.*

**Repetition** — reused colours, type, radii and spacing make a system. *Failure: a sans wordmark, a different body weight, blue icons, an orange accent and one black-and-white photo — several decisions made independently.*

**Balance** — visual weight distributed with intent. Symmetrical reads stable and formal; asymmetrical reads dynamic. Either works; unresolved does not. *Failure: a dense card stack owning the bottom two-thirds while the hero is truncated. The eye sinks.*

**White space** — negative space is active, not leftover. It is what decides whether a screen reads premium, calm or cluttered, and it is the single most common upgrade. *Failure: every pixel working.*

**Unity** — everything belongs. Not a separate technique; it is what you get when the other seven agree.

## In this stack, concretely

The principles are abstract on purpose. Here is where each one is actually enforced:

| Principle | Where it lives |
|---|---|
| Contrast | **One** accent colour, used for the primary action and almost nothing else. Platform colours for system surfaces, brand tokens for brand surfaces (`expo-stack-premium-ui`). Text contrast is measured, not eyeballed: 4.5:1 body, 3:1 large. |
| Hierarchy | A type scale with ~3 usable tiers per screen. If a fourth is needed, the screen is doing too much. |
| Alignment | One horizontal padding token for the screen container; children inherit it rather than setting their own. |
| Proximity | `gap` on the container, not margins on children — one place to change, and groups stay groups when items are added or removed. |
| Repetition | Tokens in `global.css` / `theme.ts`. A raw hex or a one-off `borderRadius` in a screen file is the system leaking. |
| Balance | Composition, not config. This is the one you can only judge from a screenshot. |
| White space | The spacing scale, used generously. When a screen feels cheap and nothing is obviously wrong, this is usually it. |
| Unity | Emergent. Audit it last. |

## The critique loop

An agent has no eyes. It cannot tell whether a layout is balanced by reading the JSX, and a `visual-design.md` full of adjectives changes nothing on its own. What works is closing the loop with an actual image:

1. **Build** the screen.
2. **Run it** — argent: `list-devices` → `boot-device` → `launch-app`, then `describe` and `gesture-tap` to reach the screen. Never derive tap coordinates from a screenshot.
3. **Screenshot** it.
4. **Critique against the eight, by name.** One line each: which principle, what specifically fails, what to change. "Hierarchy: the section label and the card titles are the same size — drop the labels a tier" beats "make it look nicer".
5. **Revise and re-screenshot.** Compare deliberately; `argent-screenshot-diff` makes before/after concrete.

Step 4 is the one people skip, and it is the only step that adds information. Two or three passes is usually the whole distance between "generated" and "considered".

Where a real reference helps more than a critique, Mobbin MCP (`search_screens` / `search_flows`) grounds the composition in shipped products — see `expo-stack-premium-ui`.

## Beware utilitarian output

An agent optimises for features present and correct, which produces sterile, catalogue-like screens: every requirement satisfied, nothing enticing. Treat agent output as a **base to expand on**, not a finish.

The tell is a flow that works but tells the user nothing extra at the moment they are deciding — a checkout with no recap of what is being bought, a confirmation that confirms nothing specific, a list with no sense of what matters in it. Feature-complete and flat.

Adding nuance is where the eight principles pay: give the important thing contrast and space, push the secondary thing down a tier, and remove whatever was there only because it was easy to render.

## Audit findings

Report visual findings the way `/expo-stack:polish` reports behavioural ones — location, principle, fix:

```
src/screens/home/index.tsx — Repetition: three border radii (8/12/999) on one screen → pick one for cards
src/screens/home/index.tsx — White space: hero and section label share the same gap as the cards → double the section gap
src/screens/paywall/index.tsx — Contrast: three CTAs styled identically → one accent-filled, two text
```

Rank by what a user notices first. White space and hierarchy nearly always outrank alignment nits.

## Do not

- Claim a visual judgement from reading code. Screenshot first or say you have not.
- Add a second accent colour to solve a hierarchy problem. Fix the hierarchy.
- Fill white space because it looks empty. That is the feature.
- Treat this as a substitute for `expo-stack-premium-ui`. A beautiful screen with a flat button still feels cheap on touch.

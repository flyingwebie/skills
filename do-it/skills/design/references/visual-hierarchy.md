# Visual Hierarchy

The lens you apply to every screen. Not an artifact — a constraint on every later decision.

## The squint test

> Blur your eyes. Look at the screen.
>
> - Can you still tell what the page is about?
> - Can you still identify the **one** primary action?
> - Does anything compete with the primary action for attention?

If the answer is "no" anywhere, hierarchy is wrong. Re-rank size / weight / color / position until it's right.

## Tools for creating hierarchy (in order of strength)

1. **Position** — top-left first, then F-pattern (Western reading).
2. **Size** — bigger = more important. Modular scale, not arbitrary sizes.
3. **Weight / contrast** — bold/dark > thin/light.
4. **Color** — brand color, accent color, semantic colors (sparingly).
5. **Whitespace** — separation by absence is louder than separation by line.
6. **Motion** — last resort. Use only to draw attention to changes.

Do NOT use color alone for hierarchy. Color-blind users + grayscale prints break it.

## One primary action per view

This is **the** rule. From which all others follow.

- A view = a screen, a modal, a card, a section.
- Primary action = the single thing this view is trying to get the user to do.
- All other actions are secondary, tertiary, or destructive — visually subordinate.
- Two primary actions = no primary action.

Examples:
- Login screen → primary is "Sign in". Secondary is "Forgot password". Tertiary is "Sign up".
- Pricing page → primary is "Choose this plan" on the recommended tier. Other tiers are secondary.
- Settings page with 3 sections → each section has its own primary save action, but only one section can be edited at a time.

## Common region (Gestalt)

Group related items by enclosing them in a shared visual container (card, panel, divider). Unrelated items are NOT in the same container, even if adjacent.

## Proximity (Gestalt)

Close together = related. Far apart = unrelated. Whitespace > borders > divider lines.

## Anti-patterns

- ❌ Three colored buttons with equal weight on a checkout page. Pick one primary.
- ❌ A nav bar where every item is highlighted "to make them all clickable". Highlight nothing or one thing.
- ❌ Using red AND big AND bold AND animated for a notification. Pick the lightest tool that works.
- ❌ A "cleaner" design that removed the primary CTA's color emphasis. Cleaner ≠ better; clearer = better.

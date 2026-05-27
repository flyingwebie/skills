# Hicks's Law

> **Time to make a decision grows logarithmically with the number of choices.**

More options = slower decisions = abandoned tasks.

## What this means for design

- **Cut visible choices** wherever you can — fewer = faster.
- **Group related choices** so the user picks a category first, then the option.
- **Default to the most likely choice** — saves the decision entirely.
- **Hide rarely-used options** behind progressive disclosure (a "More options" link, a settings panel).

## Where to apply

| Context | Hicks budget |
|---|---|
| Primary nav | 5-7 top-level items, max 9 |
| Dropdown menus | 7±2 items, then split into sections |
| Form fields per screen | 5-7; split long forms into steps |
| Pricing tiers | 3 (Goldilocks effect — bad/good/best) |
| CTA buttons in a single view | 1 primary, 1-2 secondary |
| Filter options | 5-8 initially visible; rest behind "Show all" |
| Color picker swatches | ≤16 default; full picker on demand |

## Decision-load reduction tactics

1. **Sensible defaults** — the option most users want is pre-selected.
2. **Recommended badges** — "Most popular" pre-decides for the user.
3. **Smart filters** — auto-filter by user context (location, history).
4. **Progressive disclosure** — show 3 options; "Show 12 more" if needed.
5. **Wizards / steps** — 1 question at a time beats 10 at once.
6. **Search** — let users specify what they want instead of choosing from a list.

## When NOT to apply

- **Expert tools** — power users WANT options. Pro modes, advanced settings, admin panels are exceptions.
- **Comparison tasks** — users need to see options side by side; reducing options breaks the task.
- **Catalogs / browsing** — the whole point is to see what's available.

In these cases, organize aggressively (filters, search, sort) but don't artificially limit.

## Anti-patterns

- ❌ A nav bar with 12 items because "users want to find everything fast". They won't. Group.
- ❌ A signup form with 14 fields. Cut to email + password; ask the rest later.
- ❌ A dashboard with 8 equally-sized cards. Pick the top 3, push the rest to a "More" view.
- ❌ A 5-tier pricing table. Go to 3.
- ❌ Showing every advanced setting on the main settings page. Hide behind tabs or a "Show advanced" toggle.

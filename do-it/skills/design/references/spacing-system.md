# Spacing System

Rhythm + grid. A small set of values, used consistently, beats arbitrary pixel decisions every time.

## Base unit

**4px.** All spacing tokens are multiples of 4. Half-values (2px) only for fine details like icon offsets.

## Scale

| Token | rem | px | Use |
|---|---|---|---|
| `0` | 0 | 0 | Reset |
| `1` | 0.25 | 4 | Hairline padding, icon offsets |
| `2` | 0.5 | 8 | Inline padding, tight groups |
| `3` | 0.75 | 12 | Compact stack gaps |
| `4` | 1 | 16 | Default stack gap, comfortable padding |
| `6` | 1.5 | 24 | Section gaps within a card |
| `8` | 2 | 32 | Card padding, section dividers |
| `12` | 3 | 48 | Page section breaks |
| `16` | 4 | 64 | Major page sections |
| `24` | 6 | 96 | Hero / landing breaks |

Don't introduce values between these. If you "need 10px", it's probably 8 or 12.

## Radii

| Token | Use |
|---|---|
| `none` (0) | Cards in dense data UI |
| `sm` (4px) | Inputs, small buttons |
| `md` (8px) | Buttons, cards |
| `lg` (16px) | Large cards, panels |
| `full` (9999px) | Pills, avatars |

Pick a consistent radius for your product and stick to it. Mixing 6px + 8px + 12px radii looks careless.

## Layout grid

- **12 columns** for the main content area. Flexible widths, fixed gutters.
- **Gutter** = `spacing.6` (24px) at desktop, `spacing.4` (16px) at mobile.
- **Margin** = `spacing.8`+ at desktop, `spacing.4` at mobile.
- Max content width: 1280px for general products, 720px for reading-focused.

## Stack rhythm

When stacking elements vertically:

- **Tight** (related items in a card): `spacing.2` between
- **Default** (paragraphs, form fields): `spacing.4` between
- **Loose** (sections within a page): `spacing.8` between
- **Section breaks** (major shifts in content): `spacing.12`+ between

## Anti-patterns

- ❌ Arbitrary pixel values (`margin: 13px`). Stick to the scale.
- ❌ Different gap on every section. The user reads inconsistency as chaos.
- ❌ Padding inside a container + margin on the children. Pick one strategy.
- ❌ Tiny gaps (`spacing.1` between cards) — they don't feel separated.
- ❌ Huge gaps (`spacing.16` between paragraphs) — they break flow.

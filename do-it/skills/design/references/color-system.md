# Color System

Build a systematic palette with semantic mapping and accessibility built in.

## Layers (build in this order)

### 1. Brand palette — 1-3 hues

The hues that carry the brand. Each hue gets a 9-step scale (50, 100, 200, …, 900). Use [Tailwind's HSL approach](https://www.smashingmagazine.com/2021/07/hsl-colors-css/) or [Radix Colors](https://www.radix-ui.com/colors) as a starting template.

**Choose the 500 step first** — that's the brand color. Build lighter and darker from there.

### 2. Neutral scale — 1 hue (cool gray, warm gray, or true gray)

11 steps from 0 (white) to 1000 (black). The workhorse of the interface — borders, text, surfaces.

### 3. Semantic colors — 4 minimum

| Role | Foreground | Background |
|---|---|---|
| Success | green-700 | green-50 |
| Warning | yellow-800 | yellow-50 |
| Danger | red-700 | red-50 |
| Info | blue-700 | blue-50 |

Pick the actual hues from accessibility-tested palettes. The fg/bg pair MUST be ≥4.5:1.

### 4. Surface tokens

- `background` — page background
- `card` — elevated surface (cards, modals)
- `subtle` — neutral container (sidebar, gray sections)

### 5. Text tokens

- `primary` — body text (4.5:1 against background)
- `secondary` — supporting text (4.5:1)
- `muted` — disabled/placeholder text (3:1 minimum — never below)
- `inverse` — text on dark surfaces

### 6. Border tokens

- `default` — standard borders
- `muted` — barely visible separators
- `focus` — keyboard focus indicator (must be 3:1 against adjacent colors)

## Accessibility — mandatory

- **Body text**: 4.5:1 contrast (WCAG AA). Aim for 7:1 (AAA) where possible.
- **Large text** (18pt+ or 14pt bold): 3:1 minimum.
- **UI components** (buttons, inputs, icons): 3:1 minimum.
- **Don't rely on color alone** — pair color cues with icons, text, or position.
- **Color-blindness check**: simulate deuteranopia and protanopia. Critical info still readable?

Run every fg/bg pair through a contrast checker before committing to tokens.json.

## Dark mode

**Required, defined at design time.** Every token gets a dark variant.

Strategy:
- Don't invert — re-pick. Dark mode isn't `255 - light`.
- Reduce saturation slightly for dark mode brand hues (true-color brand hues vibrate on dark backgrounds).
- Background isn't pure black — usually `neutral-900` or `neutral-950`. Pure black causes halation.
- Increase contrast of focus indicators — keyboard nav must remain crisp.

## Best practices

- **3-5 brand color stops** are enough for most products. More = decision load.
- **Semantic tokens, not literal tokens, in components.** Components reference `color.text.primary`, not `color.neutral.900`. This lets dark mode swap without touching components.
- **Brand color should appear sparingly.** If it's everywhere, nothing stands out. Reserve for primary actions and brand moments.
- **Stress-test before finalizing**: write a button in every state (default/hover/active/focus/disabled), put it on every surface, verify contrast everywhere.

## Anti-patterns

- ❌ Picking colors by feel without contrast checking.
- ❌ Two brand colors that fight (e.g., bright cyan + bright magenta with no neutral grounding).
- ❌ Using gray text below 3:1 because "it looks more elegant". It's unreadable.
- ❌ Skipping dark mode tokens "for now". Define them at design time.
- ❌ Using semantic color tokens for non-semantic things (e.g., using `success.bg` for a generic info banner).

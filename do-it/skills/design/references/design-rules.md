# Design Rules

Every rule that changes design output: personas, hierarchy, decision load, reach, color, typography, spacing. Read once at the start of `/do-it:design`. WCAG checklist lives in `accessibility-audit.md`.

## Budgets

| Thing | Budget |
| --- | --- |
| Personas | 2-4, exactly 1 PRIMARY, ≥3 design implications each |
| Primary nav | 5-7 items (max 9) |
| Dropdown / menu | 7±2, then split into sections |
| Form fields per screen | 5-7; longer forms become steps |
| Pricing tiers | 3 |
| Primary CTA | 1 per view — screen, modal, card, or section |
| Brand hues | 1-3, each a 9-step scale (50-900) |
| Type tiers per screen | 3 |
| Font weights loaded | 3 (400 / 500 or 600 / 700) |
| Font families | 1 sans + 1 mono |
| Touch target | 44x44 min (24x24 acceptable desktop-only) |
| Line measure | 45-75ch, set as `max-width: 65ch`, never px |
| Body line height | 1.5 |
| Spacing base unit | 4px; every token is a multiple |
| Contrast | 4.5:1 body text; 3:1 large text and UI components (WCAG AA) |

Exceeding a budget requires a written justification in `system.md`.

## Personas — behavioral, not demographic

Cooper, *About Face*. Demographics ("25-34 urban professional") do not tell you how to design; behavior does.

For each persona · a name · a one-line quote in their voice · a behavioral pattern (what, how often, what context) · 3-tier goals (life, experience, end) · behaviors · frustrations · a day-in-the-life paragraph · **design implications**, the concrete decisions the persona forces ("mobile-first, they use this on the train"; "one-thumb, no top-right targets").

Source: PRD §1.3 audience, §2.1 personas, §2.2 stories, §3 features. **No audience section: stop and ask the user.** PRIMARY wins any conflict with a SECONDARY.

## Visual hierarchy

**Squint test.** Blur your eyes: subject still clear, one primary action still identifiable, nothing competing with it. Any "no" means re-rank until it is "yes".

Tools, strongest first: **position** (top-left, then F-pattern) > **size** (modular scale, never arbitrary) > **weight/contrast** > **color** > **whitespace** > **motion** (last resort). Use the lightest tool that works. Never color alone — grayscale and color blindness break it.

**One primary action per view.** Everything else is secondary, tertiary, or destructive, and it looks subordinate. Two primaries mean no primary. Gestalt · a related item shares a container · an unrelated item never does, even when it sits next to it · close means related · prefer whitespace to a border, and a border to a divider line.

## Decision load — Hicks

Decision time grows with the log of the visible choices. The budgets sit above. The tactics, best first · a sensible default, which removes the decision · a "recommended" badge · a context filter · progressive disclosure ("Show 12 more") · wizard steps · a search in place of a list.

Do NOT artificially limit expert/admin tools, side-by-side comparisons, or catalogs. Organize those with filter, sort, search instead.

## Reach — Fitts

Time to a target is distance divided by size. Biggest button = most-used action; put the next likely action near the last click anchor. Edges and corners cannot be overshot — use them for anything that must be infallibly reachable. On mobile, bottom-center and bottom-corners take primary actions; top corners are low-frequency only. Destructive actions get distance — never "Save" beside "Discard" at equal size. Padding enlarges the effective target without changing the visual: a 24px icon with 10px padding is 44x44.

## Color

`SKILL.md` holds the key shapes. Build the layers in order · **brand** (1-3 hues; pick the 500 step first, then lighter and darker) · **neutral** (one hue, 11 steps, white to black) · **semantic** (each fg/bg pair at 4.5:1 or more) · **surface** · **text** (`muted` at 3:1 or more, never lower) · **border** (`focus` at 3:1 or more against its neighbors).

Components reference **semantic** tokens (`color.text.primary`), never literal ones (`color.neutral.900`) — that is what lets dark mode swap without touching components. Brand color appears sparingly: primary actions and brand moments only.

Before you write `tokens.json`, do three things. Contrast-check every fg/bg pair. Simulate deuteranopia and protanopia. Put a button in every state on every surface (default, hover, active, focus, disabled).

**Dark mode is defined at design time.** Re-pick, never invert. Desaturate brand hues slightly. Background is `neutral-900`/`950`, never pure black (halation). Raise focus-indicator contrast.

## Typography

Pick **one** modular ratio, document why: 1.125 dense/dashboards, 1.2 general, 1.25 marketing, 1.333 editorial. Line height 1.1-1.2 headings, 1.5 body, 1.7+ long-form; base `body` = 1rem.

Use a system font by default (`system-ui, -apple-system, …`). Use a custom font only when it serves the brand and you pay its performance cost (subset, preload, swap). For mono: `ui-monospace, SFMono-Regular, Menlo, Consolas, monospace`.

No h5/h6 — five heading levels means re-architect the page. No letter-spacing on body, no all-caps body (~20% slower to read), no justified text without hyphenation.

## Spacing

The scale in rem: 0, 0.25, 0.5, 0.75, 1, 1.5, 2, 3, 4, 6, which give the tokens `0 1 2 3 4 6 8 12 16 24`. Nothing sits between them. "I need 10px" means 8 or 12. The radii · `none` 0 (a dense data UI) · `sm` 4px (an input) · `md` 8px (a button, a card) · `lg` 16px (a panel) · `full` 9999px (a pill, an avatar). Pick one product radius and hold it.

Layout: 12 columns; gutter 24px desktop / 16px mobile; margin 32px+ / 16px; max content width 1280px, or 720px reading-focused.

The stack rhythm · 8px inside a group · 16px between paragraphs and form fields · 32px between page sections · 48px or more at a major content shift. Put padding on the container, or a margin on the children. Never both.

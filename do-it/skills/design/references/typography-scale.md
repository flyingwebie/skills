# Typography Scale

A modular scale + small set of weights = readable, consistent text.

## The scale (pick one ratio)

| Ratio | Name | Use when |
|---|---|---|
| 1.125 | Major second | Information-dense interfaces, dashboards |
| 1.2 | Minor third | General-purpose, most products |
| 1.25 | Major third | Marketing sites, landing pages |
| 1.333 | Perfect fourth | Editorial / content-heavy |

Pick **one** ratio and document why. Don't mix.

## Sizes (from base = 1rem = 16px)

| Token | Use | Approx size (ratio 1.2) |
|---|---|---|
| `display` | Hero / landing | ~3rem |
| `h1` | Page title | ~2.25rem |
| `h2` | Major section | ~1.75rem |
| `h3` | Sub-section | ~1.5rem |
| `h4` | Card / list title | ~1.25rem |
| `body-lg` | Lead paragraph | ~1.125rem |
| `body` | Default text | 1rem |
| `small` | Secondary info | ~0.875rem |
| `caption` | Meta / labels | ~0.75rem |

## Line height

- Tight (1.1–1.2) — Headings only.
- Comfortable (1.4–1.6) — Body text. **Default to 1.5.**
- Spacious (1.7+) — Long-form reading.

## Readable measure

**45–75 characters per line.** Above 75, eyes lose the next line on return. Below 45, broken flow.

Enforce with `max-width: 65ch` on text containers, NOT a fixed pixel width.

## Weights

Three weights is usually enough:
- 400 (regular) — body
- 500 / 600 (medium / semibold) — emphasis, UI labels
- 700 (bold) — headings, strong emphasis

Avoid loading more than 3 weights — perf cost + decision load.

## Font choices

- **System fonts** are fast and good (`system-ui`, `-apple-system`, `Segoe UI`, etc.). Default to these.
- **Custom font** — only if it serves the brand AND you can afford the perf cost (subset, preload, swap).
- **Mono font** for code: `ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, "Liberation Mono", "Courier New", monospace`.

## Tokens

```json
{
  "typography": {
    "family": {
      "sans": "system-ui, -apple-system, ...",
      "serif": "ui-serif, Georgia, ...",
      "mono": "ui-monospace, ..."
    },
    "scale": {
      "display": { "size": "3rem",    "lineHeight": "1.1",  "weight": 700 },
      "h1":      { "size": "2.25rem", "lineHeight": "1.15", "weight": 700 },
      "h2":      { "size": "1.75rem", "lineHeight": "1.2",  "weight": 600 },
      "h3":      { "size": "1.5rem",  "lineHeight": "1.25", "weight": 600 },
      "h4":      { "size": "1.25rem", "lineHeight": "1.3",  "weight": 600 },
      "body-lg": { "size": "1.125rem","lineHeight": "1.5",  "weight": 400 },
      "body":    { "size": "1rem",    "lineHeight": "1.5",  "weight": 400 },
      "small":   { "size": "0.875rem","lineHeight": "1.4",  "weight": 400 },
      "caption": { "size": "0.75rem", "lineHeight": "1.3",  "weight": 500 }
    },
    "weight": { "regular": 400, "medium": 500, "semibold": 600, "bold": 700 }
  }
}
```

## Anti-patterns

- ❌ Using h5/h6. If you need 5 levels of heading, the page is too complex — re-architect.
- ❌ Tracking/letter-spacing on body text. Reserved for headings or small caps.
- ❌ Justified text without hyphenation — leaves rivers in flow.
- ❌ All-caps body text. Reduces readability ~20%. OK for short labels only.
- ❌ Multiple font families in one interface. One sans + one mono is plenty.
